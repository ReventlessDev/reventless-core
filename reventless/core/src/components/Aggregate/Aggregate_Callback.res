module type Ops = {
  module Spec: Reventless.Aggregate.Spec
  module EventLog: EventLog.T with module Spec.Id = Spec.Id and type Spec.event = Spec.event
  let eventLog: EventLog.operations
}

module type T = {
  module Spec: Reventless.Aggregate.Spec
  let handleCommands: CommandTopic.commandsHandler<Message.command'<Spec.Id.t, Spec.command>>

  /** Flushes this aggregate's in-process replay cache. The cache is a pure read
      optimization (the OCC append fences staleness), so this is only needed for
      test isolation — production code never has to call it. */
  let resetCache: unit => unit
}

module Make = (
  Spec: Reventless.Aggregate.Spec,
  Decision: Decision.T with module Spec := Spec,
  Ops: Ops with module Spec = Spec,
): (T with module Spec = Spec) => {
  module Spec = Spec

  let comp = `Aggregate(${Spec.name})`

  let eventJson = (event': Message.event'<Spec.Id.t, Spec.event>): JSON.t =>
    event'.event->Message.encode(Spec.eventSchema)

  let eventDetail = (event': Message.event'<Spec.Id.t, Spec.event>): string => {
    let json = event'->eventJson
    let name = json->Message.variantNameOfJson->LogFormat.bold
    let id = event'.id->Spec.Id.toString
    `${name}(${id}${LogFormat.variantFields(json)})`
  }

  // Collects the incoming command stream into groups keyed by aggregate ID.
  // Returns Effect.t<array<(Id.t, array<topicItem>)>>.
  let groupTopicItemsByIdStream = stream =>
    stream
    ->Stream.runFold(Dict.make(), (
      dict,
      item: CommandTopic.topicItem<Message.command'<Spec.Id.t, Spec.command>>,
    ) => {
      let id = item.command.id->Spec.Id.toString
      let existing = dict->Dict.get(id)->Option.getOr([])
      dict->Dict.set(id, Array.concat(existing, [item]))
      dict
    })
    ->Effect.map(dict =>
      dict->Dict.toArray->Array.map(((id, items)) => (id->Spec.Id.makeFromString, items))
    )

  // Derive meta for an event emitted from a command:
  //   - fresh msgId + time
  //   - correlationId, user, traceparent, headers inherited from the command
  //   - causationId = the command's msgId (the *direct* parent of this event)
  //   - time: the command's `sentAt` where it has one, see `Message.eventMetaOf`
  let updateMeta = (command': Message.command'<'id, Spec.command>) =>
    Message.eventMetaOf(
      ~parent=command'.meta,
      ~sentAt=Message.sentAtOf(~commandSchema=Spec.commandSchema, command'.command),
    )

  // The events whose `@owner` field names who owns this aggregate. Empty for an
  // aggregate that marks none, and then nothing is enforced.
  let ownerFieldsByEventType = Reventless.Owner.fieldNamesByVariant(
    Spec.eventSchema->S.castToUnknown,
  )
  let actsOnOwned = ownerFieldsByEventType->Dict.keysToArray->Array.length > 0
  // An aggregate whose id is its owner (`Id.Owned`) needs no recorded event, so
  // it keeps its snapshots.
  let ownedById = Reventless.Owner.isOwnedById(Spec.Id.schema)

  let recordEventOwners = (owners, event: Spec.event) =>
    if actsOnOwned {
      let (eventType, data) = event->Message.encode(Spec.eventSchema)->Message.splitMessage
      switch ownerFieldsByEventType->Dict.get(eventType) {
      | Some(fields) => owners->Reventless.OwnerScope.recordOwners(~fields, data)
      | None => owners
      }
    } else {
      owners
    }

  // Per-command outcome carried through the fold, paired with the originating reference and meta.
  type cmdOutcome =
    | CmdOk(array<Spec.event>)
    | CmdRejected({errorCode: string, errorDetail: string})
    | CmdRefused(CommandTopic_Helpers.ownershipRefusal)
    // A command the stream already holds events for: delivered again, accepted
    // again, nothing new.
    | CmdRepeated

  // What the fold carries from command to command: the state decided on, the
  // distinct owners the stream records, and the `msgId`s of the commands that
  // caused its events — the second only for a batch that can be asked about a
  // repeat, the third only when a batch holds a command with a stable id.
  type fold = {
    state: Decision.state,
    owners: array<string>,
    causes: array<string>,
    outcomes: array<(string, cmdOutcome, Message.meta, option<string>)>,
  }

  // Folds a single command into the running accumulator. A domain rejection from
  // Decision.decide is recorded as `CmdRejected` (no state change, surviving
  // commands in the batch continue); a successful decide records `CmdOk(events)`
  // and advances state via `Decision.evolve`.
  //
  // `~seq` is the replayed sequence number the batch decides from, carried in so
  // the line below can name the state rather than serialise it.
  let processCommand = (~seq: int) =>
    (acc: fold, topicItem: CommandTopic.topicItem<Message.command'<Spec.Id.t, Spec.command>>) => {
      let {state, owners, causes, outcomes} = acc
      let {reference, command: command'} = topicItem
      let meta = command'->updateMeta
      let id = command'.id->Spec.Id.toString
      let ids = EffectLogger.idsOf(command'.meta, ~entityId=id, ~entityType=Spec.name)
      // Identity, not content: the folded state grows with the entity's whole
      // history, so serialising it here makes the line's size a function of how
      // long the system has been in use. The state at decision time is a
      // debugger's subject, not a log's.
      let cmdVariant =
        command'.command->Message.encode(Spec.commandSchema)->Message.variantNameOfJson
      let cmdName = cmdVariant->LogFormat.bold
      EffectLogger.logDebug(
        ~comp,
        ~ids,
        `deciding: id=${id} seq=${seq->Int.toString} cmd=${cmdName}`,
      )->Effect.runSync
      // Before `decide`, first: a command with a stable id that the stream already
      // holds events for was delivered a second time. Accepted, nothing new — the
      // decision has run once and must not count the fact twice.
      let repeated =
        Message.hasStableMsgId(command'.meta) && causes->Array.includes(command'.meta.msgId)
      // Before `decide`, second: an owner-marked aggregate refuses a caller who
      // does not own the stream.
      let refusal =
        repeated || !(actsOnOwned || ownedById)
          ? None
          : Reventless.OwnerScope.decideActing(
              ~claim=command'.meta.callerClaim,
              ~recordedOwners=Some(owners->Reventless.Owner.streamOwners(~ownedById, ~id)),
            )->CommandTopic_Helpers.ownershipRefusal(~component=Spec.name, ~command=cmdVariant)
      switch refusal {
      | _ if repeated =>
        EffectLogger.logInfo(
          ~comp,
          ~ids,
          `repeat dropped: ${cmdName}(${id}) msgId=${command'.meta.msgId} already caused events`,
        )->Effect.runSync
        {
          ...acc,
          outcomes: Array.concat(
            outcomes,
            [(reference, CmdRepeated, meta, command'.meta.causationId)],
          ),
        }
      | Some(refused) =>
        let line = `refused: ${refused.rejected.errorDetail} id=${id}`

        (
          refused.isDefect
            ? EffectLogger.logError(~comp, line)
            : EffectLogger.logWarn(~comp, ~ids, line)
        )->Effect.runSync
        {
          ...acc,
          outcomes: Array.concat(
            outcomes,
            [(reference, CmdRefused(refused), meta, command'.meta.causationId)],
          ),
        }
      | None =>
        switch Decision.decide(state, command'.command) {
        | Ok(generatedEvents) =>
          let newState = generatedEvents->Array.reduce(state, Decision.evolve)
          {
            state: newState,
            owners: generatedEvents->Array.reduce(owners, recordEventOwners),
            causes: generatedEvents->Array.length == 0
              ? causes
              : causes->Array.concat([command'.meta.msgId]),
            outcomes: Array.concat(
              outcomes,
              [(reference, CmdOk(generatedEvents), meta, command'.meta.causationId)],
            ),
          }
        | Error(error) =>
          let errorJson = error->Message.encode(Spec.errorSchema)
          let errorCode = errorJson->Message.variantNameOfJson
          // Strip the TAG so detail carries only the rejection payload (empty for unit errors).
          let (_, payloadDict) = errorJson->Message.splitMessage
          let errorDetail =
            payloadDict->Dict.toArray->Array.length == 0
              ? ""
              : payloadDict->JSON.Encode.object->JSON.stringify
          EffectLogger.logError(
            ~comp,
            ~ids,
            `decide rejected: ${errorCode} ${errorDetail} id=${id}`,
          )->Effect.runSync
          {
            ...acc,
            outcomes: Array.concat(
              outcomes,
              [(reference, CmdRejected({errorCode, errorDetail}), meta, command'.meta.causationId)],
            ),
          }
        }
      }
    }

  let maxConflictRetries = 3

  // In-process replay cache (per warm Lambda instance, per aggregate — the
  // functor instance owns the cache, so the event log is implicit and the key
  // is just the aggregate id). Holds the `(state, sequenceNr, owners)` the
  // previous command batch for that id left behind.
  //
  // On a hit, `replayProcessAppend` skips the event-log replay entirely and
  // decides on the cached state; after a successful append it stores the
  // already-folded post-append state (aggregates have no consumed-vs-produced
  // event split, so `evolve` over the appended events IS the replay result).
  // Correctness rests on the append's optimistic-concurrency check: a stale
  // cached state only changes the *decision*, and a stale sequenceNr conflicts
  // at append time → the conflict branch invalidates the entry and the retry
  // replays cold. Mirrors the StateChangeSlice decision-model cache, including
  // the fixed capacity (a per-aggregate knob is a future refinement — see
  // docs/plans/done/aggregate-snapshotting.md).
  let replayCacheCapacity = 100
  // Decoded state holds personal values in the clear: it is served for minutes at
  // most, so an erased person's leaves a warm container within a named bound.
  let replayCache: Lru.t<string, (Decision.state, int, array<string>)> = Lru.make(
    ~capacity=replayCacheCapacity,
    ~ttlMs=Lru.decodedStateTtlMs(),
  )

  let resetCache = () => replayCache->Lru.clear

  // Persisted-snapshot configuration (docs/plans/done/aggregate-snapshotting.md).
  // `None` (the default) keeps full replay; `Some({interval, stateSchema})`
  // seeds cold replays from the latest persisted snapshot and writes a fresh
  // one every `interval` events. Snapshots are a read optimization only — the
  // OCC append remains the sole consistency primitive, so a missing, drifted,
  // or corrupt snapshot degrades silently to full replay.
  //
  // Off for an owner-marked aggregate: a snapshot holds the state alone, so a
  // replay seeded from one would never see the event that recorded the owner,
  // and the ownership check would pass every caller.
  let snapshotConfig = actsOnOwned ? None : Decision.snapshot
  if actsOnOwned && Decision.snapshot->Option.isSome {
    EffectLogger.logWarn(
      ~comp,
      "snapshots disabled: this aggregate records an @owner, which a snapshot does not carry",
    )->Effect.runSync
  }

  // Structural hash of the state schema, computed once. Stored on every written
  // snapshot and compared on read: a snapshot whose hash differs from the
  // current schema (a state-shape change since it was written) is ignored and
  // overwritten at the next boundary, so a redeploy that changes `type state`
  // can't decode stale bytes into the wrong shape. NOTE: this catches *shape*
  // drift only — a semantics-only `evolve` change with an unchanged state type
  // is invisible (see the plan's open question; for alpha, wipe snapshots on
  // such changes, consistent with the alpha-wipe-over-migration convention).
  // A corrected upcast (its versions file's `corrected` raised) sets the snapshots built
  // through the wrong one aside too: the number is part of the hash once it is raised.
  let corrected =
    Reventless.EventVersions.current()
    ->Reventless.EventVersions.ofPlugin(~slicesLog="", ~aggregates=[Spec.name])
    ->Array.filter(l => l.source == Aggregate(Spec.name))
    ->Array.reduce(0, (sum, l) => sum + l.corrected)
  let stateSchemaHash = switch snapshotConfig {
  | Some({stateSchema}) =>
    HashObj.hashDict(
      ~dict=Dict.fromArray(
        [("state", SchemaWalker.describeSchema(stateSchema->Obj.magic))]->Array.concat(
          corrected > 0 ? [("corrected", corrected->Int.toString)] : [],
        ),
      ),
      ~options={algorithm: SHA256},
    )
  | None => ""
  }

  // State ⇄ JSON via the configured stateSchema. Both swallow sury failures to
  // `None` — an unserializable state just skips the snapshot write, and an
  // undecodable snapshot falls back to full replay; neither can fail a command.
  let encodeState = (state: Decision.state): option<JSON.t> =>
    switch snapshotConfig {
    | Some({stateSchema}) =>
      switch Reventless.Semantic.readingRecorded(() =>
        state->Reventless.Util_Sury.toJson(stateSchema)
      ) {
      | json => Some(json)
      | exception _ => None
      }
    | None => None
    }

  let decodeState = (json: JSON.t): option<Decision.state> =>
    switch snapshotConfig {
    | Some({stateSchema}) =>
      switch Reventless.Semantic.readingRecorded(() =>
        json->Reventless.Util_Sury.fromJson(stateSchema)
      ) {
      | state => Some(state)
      | exception _ => None
      }
    | None => None
    }

  // Cold read (in-process cache miss): when snapshots are enabled, seed from the
  // latest persisted snapshot (hash-gated) and replay only the events after it;
  // otherwise replay full history from seq 0. Returns `(state, sequenceNr, owners)`
  // where sequenceNr is the total event count (the OCC condition for the next append).
  // The entity a line is about, and its flow when every command of the batch shares one.
  let entityIds = (idStr): EffectLogger.ids => {entityId: idStr, entityType: Spec.name}
  let batchIds = (
    idStr,
    items: array<CommandTopic.topicItem<Message.command'<Spec.Id.t, Spec.command>>>,
  ): EffectLogger.ids => {
    let flows = items->Array.map(i => i.command.meta.correlationId)
    let one = switch flows[0] {
    | Some(f) => flows->Array.every(x => x == f) ? Some(f) : None
    | None => None
    }
    {
      entityId: idStr,
      entityType: Spec.name,
      correlationId: ?one,
      msgId: ?(items->Array.length == 1 ? items[0]->Option.map(i => i.command.meta.msgId) : None),
    }
  }

  let coldReadState = id => {
    let idStr = id->Spec.Id.toString
    let seedEffect = switch snapshotConfig {
    | None => Effect.succeed((Decision.initialState, 0))
    | Some(_) =>
      Effect.promise(() => Ops.eventLog.latestSnapshot(id))->Effect.map(snapResult =>
        switch snapResult {
        | Ok(Some(snap)) if snap.EventLog.schemaHash == stateSchemaHash =>
          switch decodeState(snap.state) {
          | Some(state) => (state, snap.seqNr)
          | None =>
            EffectLogger.logWarn(
              ~comp,
              ~ids=entityIds(idStr),
              `snapshot ignored (undecodable): id=${idStr}, seq=${snap.seqNr->Int.toString} — full replay`,
            )->Effect.runSync
            (Decision.initialState, 0)
          }
        | Ok(Some(snap)) =>
          EffectLogger.logWarn(
            ~comp,
            ~ids=entityIds(idStr),
            `snapshot ignored (schema drift): id=${idStr}, seq=${snap.EventLog.seqNr->Int.toString} — full replay`,
          )->Effect.runSync
          (Decision.initialState, 0)
        | Ok(None) => (Decision.initialState, 0)
        | Error(msg) =>
          EffectLogger.logWarn(
            ~comp,
            ~ids=entityIds(idStr),
            `snapshot read failed (ignored): id=${idStr}: ${msg} — full replay`,
          )->Effect.runSync
          (Decision.initialState, 0)
        }
      )
    }
    seedEffect->Effect.flatMap(((seedState, seedSeq)) =>
      Ops.eventLog.replayStream(id, ~fromSeq=seedSeq)
      ->Stream.runFold((seedState, seedSeq, []), ((st, n, owners), ev) => (
        Decision.evolve(st, ev),
        n + 1,
        owners->recordEventOwners(ev),
      ))
      ->Effect.tap(((_, n, _)) => {
        let detail =
          seedSeq > 0
            ? `(snapshot@${seedSeq->Int.toString}, ${(n - seedSeq)->Int.toString} delta event(s))`
            : `${n->Int.toString} event(s)`
        EffectLogger.logInfo(~comp, ~ids=entityIds(idStr), `replay: id=${idStr}, ${detail}`)
      })
    )
  }

  // The read for a batch holding a command with a stable id: the whole stream, as
  // envelopes, so the `causationId`s say which commands already produced events.
  // Neither the in-process cache nor a snapshot carries those, so this read skips
  // both — a command an Extension derived pays a full replay for the guarantee
  // that a second delivery of it changes nothing.
  let coldReadCauses = id => {
    let idStr = id->Spec.Id.toString
    Ops.eventLog.replayEnvelopes(id, ~fromSeq=0)
    ->Stream.runFold((Decision.initialState, 0, [], []), ((st, n, owners, causes), ev') => (
      Decision.evolve(st, ev'.event),
      n + 1,
      owners->recordEventOwners(ev'.event),
      switch ev'.meta.causationId {
      | Some(c) if !(causes->Array.includes(c)) => causes->Array.concat([c])
      | _ => causes
      },
    ))
    ->Effect.tap(((_, n, _, _)) =>
      EffectLogger.logInfo(
        ~comp,
        ~ids=entityIds(idStr),
        `replay (with causes, for a stable-id command): id=${idStr}, ${n->Int.toString} event(s)`,
      )
    )
  }

  // Fire-and-forget snapshot write — never awaited, never fails the command. A
  // failed write just means the next cold replay reads a longer delta.
  let fireSnapshotWrite = (id, idStr, snap: EventLog.snapshot) => {
    let _ =
      Ops.eventLog.writeSnapshot(id, snap)
      ->Promise.then(result => {
        switch result {
        | Ok() =>
          EffectLogger.logDebug(
            ~comp,
            ~ids=entityIds(idStr),
            `snapshot written: id=${idStr}, seq=${snap.seqNr->Int.toString}`,
          )->Effect.runSync
        | Error(msg) =>
          EffectLogger.logWarn(
            ~comp,
            ~ids=entityIds(idStr),
            `snapshot write failed (ignored): id=${idStr}: ${msg}`,
          )->Effect.runSync
        }
        Promise.resolve()
      })
      ->Promise.catch(err => {
        let msg = err->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
        EffectLogger.logWarn(
          ~comp,
          ~ids=entityIds(idStr),
          `snapshot write threw (ignored): id=${idStr}: ${msg}`,
        )->Effect.runSync
        Promise.resolve()
      })
  }

  // Write a snapshot when this append crossed an `interval` boundary (a multiple
  // of interval lies in (oldSeq, newSeq]). Keep-one: on a batch that crosses
  // several boundaries we still write just the latest state at newSeq. No-op
  // when snapshots are disabled or the state can't be serialized.
  let maybeWriteSnapshot = (id, idStr, ~oldSeq, ~newSeq, state) =>
    switch snapshotConfig {
    | Some({interval}) if interval > 0 && newSeq / interval > oldSeq / interval =>
      switch encodeState(state) {
      | Some(stateJson) =>
        fireSnapshotWrite(
          id,
          idStr,
          {EventLog.seqNr: newSeq, state: stateJson, schemaHash: stateSchemaHash},
        )
      | None =>
        EffectLogger.logWarn(
          ~comp,
          ~ids=entityIds(idStr),
          `snapshot skipped (state not serializable): id=${idStr}, seq=${newSeq->Int.toString}`,
        )->Effect.runSync
      }
    | _ => ()
    }

  // Reports per-command outcomes on the inline side-channels and produces the
  // per-reference Ok/Error array consumed by SQS-style consumers. Domain rejections
  // are always Ok(reference) — SQS deletes the message because retry would not help —
  // and the rich error code/detail flows to producers via reportRejected.
  let reportFinalOutcomes = (
    outcomes: array<(string, cmdOutcome, Message.meta, option<string>)>,
    ~entityId: string,
    ~appendSucceeded: bool,
    ~appendedEventCount: int,
    ~appendErrorDetail: string="",
  ): array<result<string, string>> =>
    outcomes->Array.map(((reference, outcome, meta: Message.meta, causedBy)) =>
      switch outcome {
      | CmdRejected({errorCode, errorDetail}) =>
        CommandTopic_Helpers.reportRejected(
          ~component=Spec.name,
          ~correlationId=meta.correlationId,
          ~claimed=meta.callerClaim->Option.isSome,
          ~causationId=?causedBy,
          ~cause=DomainRejection,
          reference,
          {errorCode, errorDetail},
        )
        Ok(reference)
      | CmdRefused({rejected}) =>
        CommandTopic_Helpers.reportRejected(
          ~component=Spec.name,
          ~correlationId=meta.correlationId,
          ~claimed=meta.callerClaim->Option.isSome,
          ~causationId=?causedBy,
          ~cause=AccessRefusal,
          reference,
          rejected,
        )
        Ok(reference)
      | CmdOk(_) if appendSucceeded =>
        CommandTopic_Helpers.reportAccepted(
          ~component=Spec.name,
          ~correlationId=meta.correlationId,
          ~causationId=?causedBy,
          reference,
          {entityId, eventCount: appendedEventCount},
        )
        Ok(reference)
      | CmdRepeated =>
        CommandTopic_Helpers.reportAccepted(
          ~component=Spec.name,
          ~correlationId=meta.correlationId,
          ~causationId=?causedBy,
          reference,
          {entityId, eventCount: 0},
        )
        Ok(reference)
      | CmdOk(_) =>
        // The decision succeeded and the append did not — infrastructure, not the model.
        CommandTopic_Helpers.reportRejected(
          ~component=Spec.name,
          ~correlationId=meta.correlationId,
          ~claimed=meta.callerClaim->Option.isSome,
          ~causationId=?causedBy,
          ~cause=InfrastructureFailure,
          reference,
          {errorCode: Reventless.CommandOutcome.code(AppendFailed), errorDetail: appendErrorDetail},
        )
        Error(reference)
      }
    )

  // Replays the event log, processes commands, and attempts to append.
  // Returns Ok(references) on success or non-conflict failure (per-reference Ok/Error
  // reflects per-command success), Error("conflict") on optimistic-locking failure
  // (caller retries the whole replay+process+append cycle).
  let replayProcessAppend = (
    id,
    topicItemsForId: array<CommandTopic.topicItem<Message.command'<Spec.Id.t, Spec.command>>>,
  ) => {
    let idStr = id->Spec.Id.toString

    // A batch with a command whose id is stable reads the stream with its causes
    // (`coldReadCauses`): the cache and the snapshot cannot say what already
    // happened for that command. Otherwise, warm path: seed from the in-process
    // cache and skip both the snapshot read and the event-log replay; the OCC
    // append below fences any staleness. Cold path (`coldReadState`): seed from
    // the persisted snapshot when enabled, else full replay.
    let asksForRepeats =
      topicItemsForId->Array.some(item => Message.hasStableMsgId(item.command.meta))
    let readState = if asksForRepeats {
      coldReadCauses(id)
    } else {
      switch replayCache->Lru.get(idStr) {
      | Some((state, seqNr, owners)) =>
        EffectLogger.logInfo(
          ~comp,
          ~ids=batchIds(idStr, topicItemsForId),
          `replay skipped (cached): id=${idStr}, seq=${seqNr->Int.toString}`,
        )->Effect.map(_ => (state, seqNr, owners, []))
      | None =>
        coldReadState(id)->Effect.map(((state, seqNr, owners)) => (state, seqNr, owners, []))
      }
    }

    readState->Effect.flatMap(((initialState, sequenceNr, initialOwners, causes)) => {
      let {state: finalState, owners: finalOwners, outcomes} =
        topicItemsForId->Array.reduce(
          {state: initialState, owners: initialOwners, causes, outcomes: []},
          processCommand(~seq=sequenceNr),
        )

      let eventsToAppend =
        outcomes
        ->Array.map(((_reference, outcome, meta, _)) =>
          switch outcome {
          | CmdOk(events) => events->Array.map(event => {Message.id, meta, event})
          | CmdRejected(_) | CmdRefused(_) | CmdRepeated => []
          }
        )
        ->Array.flat

      switch eventsToAppend {
      | [] =>
        // Nothing appended, but the read snapshot is valid — keep it warm for
        // the next command (also refreshes recency on a cache hit).
        replayCache->Lru.put(idStr, (initialState, sequenceNr, initialOwners))
        let perRef = reportFinalOutcomes(
          outcomes,
          ~entityId=idStr,
          ~appendSucceeded=true,
          ~appendedEventCount=0,
        )
        EffectLogger.logInfo(
          ~comp,
          ~ids=batchIds(idStr, topicItemsForId),
          `no events produced: id=${idStr}`,
        )->Effect.map(_ => Ok(perRef))
      | generatedEvents' =>
        let eventCount = generatedEvents'->Array.length->Int.toString
        let eventDetails =
          generatedEvents'->Array.map(event' => event'->eventDetail)->Array.join(", ")
        let eventJsons = generatedEvents'->Array.map(event' => event'->eventJson)->JSON.Encode.array
        EffectLogger.logInfo(
          ~comp,
          ~ids=batchIds(idStr, topicItemsForId),
          ~detail=eventJsons,
          `produced ${eventCount} event(s): [${eventDetails}]`,
        )
        ->Effect.flatMap(_ => {
          // The post-decide fold state IS the post-append replay result. Cached
          // before the append, because an append may hand its events on before it
          // returns, and a command that reaction sends this id must be decided on
          // them; both failure branches below drop the entry again.
          let newSeq = sequenceNr + generatedEvents'->Array.length
          replayCache->Lru.put(idStr, (finalState, newSeq, finalOwners))
          Effect.promise(() => Ops.eventLog.append(sequenceNr, id, generatedEvents'))
        })
        ->Effect.flatMap(appendResult =>
          switch appendResult {
          | Ok(_) =>
            let newSeq = sequenceNr + generatedEvents'->Array.length
            // Persist a snapshot if this append crossed an interval boundary
            // (fire-and-forget — never blocks or fails the command).
            maybeWriteSnapshot(id, idStr, ~oldSeq=sequenceNr, ~newSeq, finalState)
            let perRef = reportFinalOutcomes(
              outcomes,
              ~entityId=idStr,
              ~appendSucceeded=true,
              ~appendedEventCount=generatedEvents'->Array.length,
            )
            EffectLogger.logInfo(
              ~comp,
              ~ids=batchIds(idStr, topicItemsForId),
              `append: id=${idStr}`,
            )->Effect.map(_ => Ok(perRef))
          | Error(EventLog.Conflict) =>
            // Another writer advanced the stream past our (possibly cached)
            // sequenceNr — drop the entry so the retry replays cold.
            replayCache->Lru.invalidate(idStr)
            // Signal the outer replay+re-decide retry loop (which matches
            // Error(_)); the string is an internal marker, no longer a
            // cross-component substring sentinel.
            EffectLogger.logWarn(
              ~comp,
              ~ids=batchIds(idStr, topicItemsForId),
              `conflict: id=${idStr}, will retry`,
            )->Effect.map(_ => Error("conflict"))
          | Error(EventLog.StorageFailure(msg)) =>
            // Appends are atomic, so the read snapshot is likely still valid —
            // but a storage error means we can't be sure what committed;
            // drop the entry so the next attempt reads authoritative state.
            replayCache->Lru.invalidate(idStr)
            let perRef = reportFinalOutcomes(
              outcomes,
              ~entityId=idStr,
              ~appendSucceeded=false,
              ~appendedEventCount=0,
              ~appendErrorDetail=msg,
            )
            EffectLogger.logError(
              ~comp,
              ~ids=batchIds(idStr, topicItemsForId),
              `append failed: id=${idStr}: ${msg}`,
            )->Effect.map(_ => Ok(perRef))
          }
        )
      }
    })
  }

  // CommandTopic handler — processes a stream of incoming commands:
  //   1. Groups commands by aggregate ID
  //   2. For each aggregate (concurrently):
  //      a. Replays the event log to rebuild current state + sequence number
  //      b. Sequentially folds each command through processCommand
  //      c. Appends generated events to the event log (optimistic concurrency via sequenceNr)
  //      d. On conflict: retries the full replay+process+append cycle (up to 3 times)
  //   3. Returns Ok(reference) for successful commands, Error(reference) for failures
  let handleCommands: CommandTopic.commandsHandler<
    Message.command'<Spec.Id.t, Spec.command>,
  > = stream =>
    stream
    ->groupTopicItemsByIdStream
    ->Effect.flatMap(groups =>
      Effect.all(
        groups->Array.map(((id, topicItemsForId)) => {
          let idStr = id->Spec.Id.toString
          // Log commands once (outside retry loop)
          let cmdJsons =
            topicItemsForId->Array.map(
              ({command}) =>
                command->Message.commandJsonOfCommand'(
                  ~idToString=Spec.Id.toString,
                  ~commandSchema=Spec.commandSchema,
                ),
            )
          let count = cmdJsons->Array.length->Int.toString
          cmdJsons->Array.forEachWithIndex(
            (cmdJson, idx) => {
              let idxStr = (idx + 1)->Int.toString
              EffectLogger.logInfo(
                ~comp,
                ~ids=EffectLogger.idsOf(cmdJson.meta, ~entityId=idStr, ~entityType=Spec.name),
                ~detail=cmdJson.commandJson,
                `handling command ${idxStr}/${count}: ${LogFormat.cmdDetail(cmdJson)}`,
              )->Effect.runSync
            },
          )

          // Extract references once for the exhaustion branch
          let references = topicItemsForId->Array.map(item => item.reference)

          // Retry loop for conflict resolution
          let rec attempt = retryCount =>
            replayProcessAppend(id, topicItemsForId)->Effect.flatMap(
              result =>
                switch result {
                | Ok(refs) => Effect.succeed(refs)
                | Error(_) if retryCount < maxConflictRetries =>
                  EffectLogger.logWarn(
                    ~comp,
                    ~ids=batchIds(idStr, topicItemsForId),
                    `conflict retry id=${idStr} ${(retryCount + 1)
                        ->Int.toString}/${maxConflictRetries->Int.toString}`,
                  )->Effect.flatMap(_ => attempt(retryCount + 1))
                | Error(msg) =>
                  let detail = `concurrent modification (${maxConflictRetries->Int.toString} retries exhausted): ${msg}`
                  EffectLogger.logError(
                    ~comp,
                    ~ids=batchIds(idStr, topicItemsForId),
                    `max conflict retries exhausted id=${idStr}: ${msg}`,
                  )->Effect.map(_ => references->Array.map(_ => Error(detail)))
                },
            )
          attempt(0)
        }),
        {"concurrency": "unbounded"},
      )->Effect.map(Array.flat)
    )
}
