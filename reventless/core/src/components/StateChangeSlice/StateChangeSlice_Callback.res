module type T = {
  module Spec: Reventless.StateChangeSlice.Spec
  module Decision: Reventless.StateChangeSlice.Decision with module Spec := Spec
  let handleCommands: (
    ~tagKeysByEventType: Dict.t<array<string>>=?,
    ~crossPartitionTagKeys: array<string>=?,
    /** The boundary's pairs; the slice reads those it is the reader of from the index. */
    ~crossPartitionPairs: array<Reventless.DcbScopeInference.pair>=?,
    /** This slice's partition within its boundary; inferred from the slice alone when absent. */
    ~partitionTag: Reventless.DcbTag.derivedPartitionTag=?,
    DcbEventLog.operations,
    Stream.t<
      CommandTopic.topicItem<Message.command'<Reventless.Id.String.t, Spec.command>>,
      string,
      unit,
    >,
  ) => Effect.t<array<result<string, string>>, string, unit>
  /** Flushes this slice's in-process decision-model projection cache. The cache
      is keyed on durable storage positions, so it must be cleared whenever the
      backing store is reset out-of-band (test isolation; operational flush). */
  let resetCache: unit => unit
}

module Make = (
  Spec: Reventless.StateChangeSlice.Spec,
  Decision: Reventless.StateChangeSlice.Decision with module Spec := Spec,
): (T with module Spec = Spec and module Decision := Decision) => {
  module Spec = Spec
  module Decision = Decision

  let comp = `StateChangeSlice(${Spec.name})`

  let decoder = Reventless.DcbDecode.makeDecoder(
    Spec.consumedEventSchema,
    ~versions=Reventless.EventVersions.current,
  )
  let queryEventTypes = decoder.eventTypes

  // For a command with a stable id the read also covers the slice's own produced
  // types: an event among them whose `causationId` is this command's `msgId` says
  // the command was handled already. Reading them through the same query, rather
  // than a tag of their own, keeps every event's tag set — and so the
  // `tag_composite` key a composite read depends on — exactly what the model
  // declares; it also puts the produced types under the append condition, so two
  // concurrent copies cannot both append. The produced types not consumed are
  // dropped by the decoder and never reach `evolve`.
  let producedEventTypes = Reventless.DcbTag.extractAllVariantNames(Spec.eventSchema)
  let queryEventTypesWithOwn = Array.concat(
    queryEventTypes,
    producedEventTypes->Array.filter(t => !(queryEventTypes->Array.includes(t))),
  )

  // The consumed types the slice reads whole, by their kind tag (`@readWhole`).
  let wholeEventTypes = Reventless.DcbTag.wholeEventTypesOfSchema(Spec.consumedEventSchema)

  // A whole read returning more events than this is logged as a warning: it is meant for kinds
  // with few events, and nothing can know a kind's size before it runs.
  let wholeReadWarnAt = 100

  /**
  The produced events with their personal fields sealed by the installed provider:
  the one form both the stored event and the published message carry. Refused,
  never degraded, when a field cannot be sealed or comes out unsealed; the detail
  names the event type and the field, never the value.
  */
  let sealRawEvents = async (raws: array<ReventlessInfra.DcbEventLog.rawEvent>): result<
    array<ReventlessInfra.DcbEventLog.rawEvent>,
    string,
  > => {
    let out = []
    let failure = ref(None)
    for i in 0 to raws->Array.length - 1 {
      let raw = raws->Array.getUnsafe(i)
      switch (failure.contents, raw.data) {
      | (None, Object(data)) =>
        switch await Reventless.Pii.sealData(Spec.eventSchema, ~eventType=raw.eventType, data) {
        | Error(e) =>
          failure := Some(`cannot seal ${raw.eventType}: ${e->Reventless.Pii.errorMessage}`)
        | Ok(sealed) =>
          switch Reventless.Pii.unsealedField(Spec.eventSchema, ~eventType=raw.eventType, sealed) {
          | Some(field) =>
            failure := Some(`refused ${raw.eventType}: its personal field ${field} is not sealed`)
          | None => out->Array.push({...raw, data: JSON.Object(sealed)})
          }
        }
      | (None, _) => out->Array.push(raw)
      | (Some(_), _) => ()
      }
    }
    switch failure.contents {
    | Some(msg) => Error(msg)
    | None => Ok(out)
    }
  }

  /** A read event with its sealed personal fields opened, before the decoder
      reads it. Most events hold nothing sealed and pass without a promise. */
  let openRaw = (raw: ReventlessInfra.DcbEventLog.rawSequencedEvent) =>
    switch raw.data {
    | Object(data)
      if Reventless.Pii.needsOpen(Spec.consumedEventSchema, ~eventType=raw.eventType, data) =>
      Effect.promise(async () =>
        switch await Reventless.Pii.openData(
          Spec.consumedEventSchema,
          ~eventType=raw.eventType,
          data,
        ) {
        | Ok(opened) => {...raw, data: JSON.Object(opened)}
        | Error(e) =>
          JsError.throwWithMessage(
            `cannot open ${raw.eventType}: ${e->Reventless.Pii.errorMessage}`,
          )
        }
      )
    | _ => Effect.succeed(raw)
    }

  let encodeEvent = (
    ~parentMeta: Message.meta,
    // The command's `sentAt`, which its events record as `meta.time`.
    ~eventTime: option<string>=?,
    ~tagKeysByEventType: Dict.t<array<string>>,
    event: Spec.event,
  ): ReventlessInfra.DcbEventLog.rawEvent => {
    // Encode through the event schema (like the Aggregate path's Message.encode),
    // NOT JSON.stringifyAny: the runtime representation drops `None` option
    // fields entirely, while the consumer side (DcbDecode) parses with the sury
    // schema — an encoding that writes `null` for an absent field would reject the
    // missing key and the event would be dropped as schema drift.
    let json = event->Reventless.Util_Sury.toJson(Spec.eventSchema)
    let (eventType, data) = json->Message.splitMessage
    // Use `extractTagsExpanded` (not `extractTags`) so per-element tags on
    // `array<string>` fields are emitted — e.g. OrderPlaced's
    // `productIds: array<string>` produces one tag per productId rather than
    // dropping the field entirely. The stored event then carries each productId
    // as a GSI tag attribute, so composite/GSI readers and the per-productId
    // partition (for events partitioned by productId) resolve correctly.
    //
    // Note: a productId here is a *secondary* tag on OrderPlaced (the partition
    // tag is orderId). The DynamoDB adapter fences a tag only when it is the
    // event's partition tag, so emitting productId tags does NOT bump
    // `fence#productId:<x>` — that fence is owned by productId-partitioned events
    // (e.g. CatalogProductSynced). This keeps read-scope and fence-scope aligned;
    // see `docs/analysis/dcb-consistency-check-issues.md`.
    // Keep only the keys this event type is *indexed* by (`tagKeysByEventType`,
    // which Dcb_Builder threads from the inferred scope — or the full annotated tag
    // set on an ambiguous boundary, where this filter is a no-op). A foreign
    // reference key that is payload here (e.g. `categoryId` on `ProductAdded`) is
    // dropped, so the event is never written to that key's GSI and a cross-partition
    // read of it can't sweep up this event. When no entry exists for the type, keep
    // all tags (back-compat for callers that don't thread the map).
    let baseTags = Reventless.DcbTag.extractTagsExpanded(Spec.eventSchema, event)
    let indexedTags = switch tagKeysByEventType->Dict.get(eventType) {
    | Some(keys) => baseTags->Array.filter(t => keys->Array.includes(t.key))
    | None => baseTags
    }
    // A type some slice of the boundary reads whole carries its kind tag.
    let tags =
      indexedTags->Reventless.DcbTag.withKindTag(
        ~eventType,
        ~indexedKeys=tagKeysByEventType->Dict.get(eventType)->Option.getOr([]),
      )
    // Inherit service from the triggering command — the DcbEventLog publish path
    // overrides service to `<name>DcbEventLog` for routing so EventCollector
    // subscriptions still match.
    let meta = Message.eventMetaOf(~parent=parentMeta, ~sentAt=eventTime)
    {eventType, data: JSON.Object(data), tags, meta}
  }

  // The partition inferred from this slice alone, for callers that do not thread
  // the boundary's. Lazy and non-throwing: it only names ids in logs and outcomes,
  // and a slice that needs its siblings to resolve must not fail to load for that.
  let slicePartitionTag = Lazy.make(() =>
    try Some(
      Reventless.DcbTag.deriveSlicePartition({
        name: Spec.name,
        commandSchema: Spec.commandSchema->S.castToUnknown,
        consumedEventSchema: Spec.consumedEventSchema->S.castToUnknown,
        eventSchema: Spec.eventSchema->S.castToUnknown,
        moduleUrl: Spec.moduleUrl,
      }),
    ) catch {
    | _ => None
    }
  )

  // A command key the slice does not decide by stays out of its query; which keys
  // those are depends on the partition, so `handleCommands` asks per boundary.
  let scopeShape = Reventless.DcbTag.sliceShapeFromSchemas(
    ~name=Spec.name,
    ~commandSchema=Spec.commandSchema,
    ~consumedEventSchema=Spec.consumedEventSchema,
    ~eventSchema=Spec.eventSchema,
  )

  // The consumed events whose `@owner` field names who owns what a command acts
  // on, read off the slice's own schema. Empty for a slice that marks none.
  let ownerFieldsByEventType = Reventless.Owner.fieldNamesByVariant(
    Spec.consumedEventSchema->S.castToUnknown,
  )
  let actsOnOwned = ownerFieldsByEventType->Dict.keysToArray->Array.length > 0

  // Extracts the entity id of a read event from its own tags, for logging
  // which events the decision model was built from. Prefers this slice's
  // partition key, but consumed events from other sources are tagged by their
  // own key (e.g. CatalogProductSynced → productId, not this slice's orderId),
  // so fall back to the read event's own tag value(s) instead of logging no id.
  let readEventId = (
    ~partitionTag: option<Reventless.DcbTag.derivedPartitionTag>,
    tags: array<Reventless.DcbTag.tag>,
  ): option<string> => {
    let ownTagValues = () => {
      let vals =
        tags->Array.reduce([], (acc, t: Reventless.DcbTag.tag) =>
          acc->Array.includes(t.value) ? acc : acc->Array.concat([t.value])
        )
      vals->Array.length == 0 ? None : Some(vals->Array.join(","))
    }
    switch partitionTag {
    | Some(Composite(spec)) => Some(Reventless.DcbTag.getCompositePartitionKeyValue(tags, spec))
    | Some(pt) =>
      switch tags->Reventless.DcbTag.partitionValueOfTags(pt) {
      | "" => ownTagValues()
      | v => Some(v)
      }
    | None => ownTagValues()
    }
  }

  let maxRetries = 3

  // In-process decision-model projection cache (per warm Lambda instance, per
  // slice). Keyed on the serialised DCB query, it holds the
  // `(decisionState, readHead)` the previous command for that query derived.
  //
  // On a hit, `handleSingleCommand` seeds the fold from the cached state and
  // reads only events *after* `readHead` (the delta) instead of folding full
  // history — O(delta) instead of O(history) per warm same-entity command.
  //
  // What is cached is deliberately the state the slice *decided on* and the head
  // it *read up to* — NOT the events this command produced, and NOT the
  // position `append` returned. The produced events are read back by the next
  // command's delta read (their position is always > readHead on both the
  // DynamoDB and in-memory backends), so the cache never needs to fold produced
  // events (sidestepping the consumedEvent/event type split) nor trust the
  // append position (which is the batch *base* on DynamoDB but the batch *max*
  // in-memory). Correctness still rests entirely on the conditional append's
  // fence: a stale cached state only changes the *decision*, and a stale
  // decision conflicts at append time → retry → re-read refreshes the state.
  //
  // Capacity is fixed at 100 entries; a per-slice knob is a future refinement
  // (see the plan's Step 4).
  let projectionCacheCapacity = 100
  // The owners folded so far ride along with the state: a delta read never
  // sees the event that recorded them. So do the events read per cross-partition
  // fence, which a delta read adds to.
  let projectionCache: Lru.t<
    string,
    (Decision.state, option<Reventless.DcbTag.sequencePosition>, array<string>, dict<int>),
  > = Lru.make(~capacity=projectionCacheCapacity, ~ttlMs=Lru.decodedStateTtlMs())

  let resetCache = () => projectionCache->Lru.clear

  // Processes one command against the DCB event log with optimistic concurrency:
  //   1. Reads relevant events (filtered by command tags) to build the decision
  //      model — seeded from the projection cache when warm, so only events after
  //      the cached head are read (delta), else the full history (cold)
  //   2. Decodes raw events using consumedEventSchema
  //   3. Calls Decision.decide to produce new events
  //   4. Encodes produced events to raw and appends with a condition
  //   5. On conflict, retries from step 1 (up to maxRetries)
  let handleSingleCommand = (
    ~tagKeysByEventType,
    ~crossPartitionTagKeys,
    ~payloadTagKeys,
    ~pairEventTypes,
    ~partitionTag,
    dcbEventLog: DcbEventLog.operations,
    command': Message.command'<Reventless.Id.String.t, Spec.command>,
  ) => {
    let cmdJson =
      command'->Message.commandJsonOfCommand'(
        ~idToString=Reventless.Id.String.toString,
        ~commandSchema=Spec.commandSchema,
      )
    // Render `Name({fields})` without the standalone command id: for DCB slice
    // commands the id is the entity/partition id, which is already shown among
    // the fields, so a leading `(id)` would just duplicate it.
    EffectLogger.logInfo(
      ~comp,
      ~ids=EffectLogger.idsOf(cmdJson.meta),
      ~detail=cmdJson.commandJson,
      `handling command: ${cmdJson->LogFormat.cmdDetailNoId}`,
    )->Effect.runSync

    // A command an Extension derived carries a stable id: the read then also asks
    // whether this very command already left events (see `queryEventTypesWithOwn`).
    let asksForRepeat = Message.hasStableMsgId(command'.meta)
    let query = Reventless.DcbTag.buildQueryFromCommand(
      ~eventTypes=asksForRepeat ? queryEventTypesWithOwn : queryEventTypes,
      ~schema=Spec.commandSchema,
      ~value=command'.command,
      ~tagKeysByEventType,
      ~crossPartitionTagKeys,
      ~payloadTagKeys,
      ~pairEventTypes,
      ~wholeEventTypes,
    )

    // Log the DCB query parameters — the OR clauses (event types + tags) the
    // read below filters on. Constant across retries, so logged once per command.
    let queryDetail =
      query
      ->Array.map((qi: Reventless.DcbTag.queryItem) => {
        let types = switch qi.eventTypes {
        | Some(ts) => ts->Array.map(LogFormat.bold)->Array.join("|")
        | None => "*"
        }
        let tags = switch qi.tags {
        | Some(ts) =>
          ts->Array.map((t: Reventless.DcbTag.tag) => `${t.key}=${t.value}`)->Array.join(",")
        | None => ""
        }
        tags == "" ? types : `${types}{${tags}}`
      })
      ->Array.join(" OR ")
    EffectLogger.logInfo(
      ~comp,
      ~ids=EffectLogger.idsOf(cmdJson.meta),
      `query: ${queryDetail}`,
    )->Effect.runSync

    // Extract the entity ID from the command for use in Accepted outcomes.
    let entityId = switch partitionTag {
    | Some(Reventless.DcbTag.Composite(spec)) =>
      let tags = Reventless.DcbTag.extractTags(Spec.commandSchema, command'.command)
      Some(Reventless.DcbTag.getCompositePartitionKeyValue(tags, spec))
    | Some(Simple(pt)) => Reventless.DcbTag.getPartitionTagValue(query, pt)
    | Some(ByEventType(_)) | None => None
    }
    // The lines of this command name it and, for a simple partition, the entity it decides on:
    // the partition tag's key and value, as a row change names a DCB event's entity.
    let ids = switch partitionTag {
    | Some(Simple(pt)) => EffectLogger.idsOf(cmdJson.meta, ~entityId?, ~entityType=pt.key)
    | _ => EffectLogger.idsOf(cmdJson.meta)
    }

    // The owner fields of a read event, when it lies in this command's own
    // partition. A cross-partition read (a catalog product) never says who owns
    // the thing the command acts on, even if its event marks an owner.
    let ownerFieldsOf = (raw: ReventlessInfra.DcbEventLog.rawSequencedEvent) =>
      switch (partitionTag, entityId) {
      | (Some(pt), Some(eid))
        if actsOnOwned && raw.tags->Reventless.DcbTag.partitionValueOfTags(pt) == eid =>
        ownerFieldsByEventType->Dict.get(raw.eventType)->Option.getOr([])
      | _ => []
      }

    // Before `decide`: an owner-marked slice refuses a caller who does not own
    // the partition. `None` lets `decide` run.
    let ownershipRefusal = (owners: array<string>) =>
      actsOnOwned
        ? Reventless.OwnerScope.decideActing(
            ~claim=command'.meta.callerClaim,
            ~recordedOwners=entityId->Option.map(_ => owners),
          )->CommandTopic_Helpers.ownershipRefusal(
            ~component=Spec.name,
            ~command=cmdJson.commandJson->Message.variantNameOfJson,
          )
        : None

    // Fail closed: a query that can't be serialized yields `None`, not the empty
    // string. The old `""` fallback made every unserializable query collide on
    // one shared cache slot, so one slice's folded state could seed another's —
    // a silent correctness bug. `None` simply bypasses the cache (cold read, no
    // write) for that operation.
    //
    // A command asking for a repeat bypasses the cache too: a cached head sits
    // past the events an earlier delivery left, so a delta read could not see
    // them. Such a command pays a full read of its partition for the guarantee
    // that a second delivery changes nothing.
    let cacheKey = asksForRepeat ? None : query->JSON.stringifyAny
    let cacheGet = () =>
      switch cacheKey {
      | Some(k) => Lru.get(projectionCache, k)
      | None => None
      }
    let cachePut = v =>
      switch cacheKey {
      | Some(k) => Lru.put(projectionCache, k, v)
      | None => ()
      }
    let cacheInvalidate = () =>
      switch cacheKey {
      | Some(k) => Lru.invalidate(projectionCache, k)
      | None => ()
      }

    // Working seed across retries: the `(state, head)` the read folds from.
    // Starts from the projection cache (warm) or empty (cold); the conflict
    // branch re-seeds it with the just-read `(state, head)` so each retry reads
    // only the delta the conflicting writer added rather than full history.
    let seed = ref(cacheGet())

    // One hit/miss sample per command, keyed on whether the warm-instance cache
    // seeded this command's decision read. If Miss dominates Hit for a slice, the
    // flat-capacity cache is thrashing a wide entity set — the operator's cue to
    // disable it. Paired with DcbDecisionModelDeltaEventCount (the delta size a
    // hit actually read); both consumed by the reventless-aws metric filters.
    Metrics.emitCount(
      ~metric=seed.contents->Option.isSome
        ? "DcbDecisionModelCacheHit"
        : "DcbDecisionModelCacheMiss",
      ~slice=Spec.name,
    )

    // The cross-partition clauses read through an eventually consistent index.
    // Their fences are read first, strongly, and the read must reach their counts.
    let fenceClauses = Reventless.DcbFenceCount.clauses(query, ~crossPartitionTagKeys)

    let rec attempt = (~retries) => {
      let (baseState, afterPos, baseOwners, baseSeen) = switch seed.contents {
      | Some((state, head, owners, seen)) => (state, head, owners, seen)
      | None => (Decision.initialState, None, [], Dict.make())
      }
      let seen = baseSeen->Dict.copy
      // A consumed event this code cannot read stops the decision: decided without it,
      // the slice would act as if the event were not there.
      let unreadable = ref(None)
      let fencesRead = switch (fenceClauses, dcbEventLog.readFences) {
      | ([], _) | (_, None) => Effect.succeed([])
      | (clauses, Some(readFences)) =>
        Effect.tryPromise(
          ~catch=e => `reading the fences failed: ${String.make(e)}`,
          () => readFences(clauses->Array.map(c => c.tag)),
        )
      }
      // The index has not yet shown every event its fence counted. A missed event
      // may sit below the head, so the next attempt reads in full, after a wait.
      let indexBehind = (missing: array<Reventless.DcbFenceCount.shortfall>) => {
        let detail =
          missing
          ->Array.map(m =>
            `${m.tag.key}=${m.tag.value} ${m.eventType}: read ${m.read->Int.toString} of ${m.counted->Int.toString}`
          )
          ->Array.join(", ")
        if retries > 0 {
          seed := None
          EffectLogger.logWarn(
            ~comp,
            ~ids,
            `index behind its fence (retrying ${(maxRetries - retries + 1)
                ->Int.toString}/${maxRetries->Int.toString}): ${detail}`,
          )
          ->Effect.flatMap(_ => Effect.sleep(Duration.millis(100 * (maxRetries - retries + 1))))
          ->Effect.flatMap(_ => attempt(~retries=retries - 1))
        } else {
          cacheInvalidate()
          CommandTopic_Helpers.reportRejected(
            ~component=Spec.name,
            ~correlationId=cmdJson.meta.correlationId,
            ~claimed=cmdJson.meta.callerClaim->Option.isSome,
            ~causationId=?cmdJson.meta.causationId,
            ~cause=InfrastructureFailure,
            cmdJson.meta.msgId,
            {
              errorCode: Reventless.CommandOutcome.code(Conflict),
              errorDetail: `index behind its fence: ${detail}`,
            },
          )
          EffectLogger.logError(
            ~comp,
            ~ids,
            `index behind its fence, retries exhausted: ${detail}`,
          )->Effect.map(_ => Error(detail))
        }
      }
      let cacheHit = seed.contents->Option.isSome

      // Consistency: governed by the slice's build-time `readConsistency` mode
      // (default `EscalateOnRetry`). Correctness is identical in every mode — the
      // conditional append's fence is always evaluated strongly, so a stale read
      // can only cost a rejected append (then a retry), never a wrong write. The
      // mode is a per-slice RCU/latency lever against replica-lag conflicts.
      //   EscalateOnRetry — eventual on the first attempt (cheaper RCU), then
      //     strong on every retry so a replica-lag conflict self-heals.
      //   AlwaysStrong    — strong every attempt (known-hot slices).
      //   AlwaysEventual  — eventual every attempt (cost-sensitive, low-contention).
      let strongConsistency = switch Spec.readConsistency {
      | Reventless.ReadConsistency.EscalateOnRetry => retries < maxRetries
      | AlwaysStrong => true
      | AlwaysEventual => false
      }

      // A slice that consumes nothing (`consumedEvent = unit`) reads nothing: the store is
      // not asked at all.

      fencesRead->Effect.flatMap(fences =>
        (
          Reventless.DcbTag.readsNothing(query)
            ? Stream.empty
            : dcbEventLog.readStream(~query, ~after=?afterPos, ~strongConsistency)
        )
        ->Stream.mapEffect(openRaw)
        // The head accumulator starts at `afterPos` (the seeded head), not `None`,
        // so an empty delta read keeps the cached head — the append must condition
        // on the head that actually exists, not assert "no events exist yet".
        // Every read event moves the head and is checked as this command's own
        // doing before it is decoded; only the consumed ones reach `evolve`.
        ->Stream.runFold((baseState, afterPos, [], baseOwners, false), (
          (dm, _pos, reads, owners, repeated),
          raw,
        ) => {
          seen->Reventless.DcbFenceCount.countRead(
            fenceClauses,
            ~eventType=raw.eventType,
            ~tags=raw.tags,
          )
          // Only a command with a stable id asks; a fresh id never matches a stored
          // cause, and asking would only make the answer depend on what the slice
          // happens to read.
          let repeated =
            repeated || (asksForRepeat && raw.meta.causationId == Some(command'.meta.msgId))
          let data = raw.data->JSON.Decode.object->Option.getOr(Dict.make())
          switch unreadable.contents->Option.isSome
            ? None
            : decoder.read(
                ~eventType=raw.eventType,
                ~data,
                ~version=raw.meta.schemaVersion,
                ~source=Reventless.EventVersions.sourceOf(raw.meta.service),
              ) {
          | exception Message.UnreadableEvent({eventType, reason}) =>
            unreadable := Some((Message.unreadableMessage(~eventType, ~reason), false))
            (dm, Some(raw.position), reads, owners, repeated)
          | exception Message.NewerEvent({eventType, version, current}) =>
            unreadable :=
              Some((Message.describeExn(Message.NewerEvent({eventType, version, current})), true))
            (dm, Some(raw.position), reads, owners, repeated)
          | None => (dm, Some(raw.position), reads, owners, repeated)
          | Some(event) => (
              Decision.evolve(dm, event),
              Some(raw.position),
              reads->Array.concat([
                switch readEventId(~partitionTag, raw.tags) {
                | Some(id) => `${raw.eventType->LogFormat.bold}(${id})`
                | None => raw.eventType->LogFormat.bold
                },
              ]),
              owners->Reventless.OwnerScope.recordOwners(~fields=ownerFieldsOf(raw), data),
              repeated,
            )
          }
        })
        ->Effect.tap(((_, _, reads, _, _)) => {
          // On a warm first attempt, record how many events the delta read
          // returned — near-zero on a healthy hit; a large value means the entity
          // churned between commands, so the cache saved little. Gated to the first
          // attempt (retries at maxRetries) so each command yields at most one
          // sample, aligned 1:1 with a CacheHit. Conflict-driven retry reads are
          // covered by AppendRetry instead.
          if cacheHit && retries == maxRetries {
            Metrics.emitCount(
              ~metric="DcbDecisionModelDeltaEventCount",
              ~slice=Spec.name,
              ~value=reads->Array.length,
            )
          }
          EffectLogger.logInfo(
            ~comp,
            ~ids,
            `read${cacheHit ? " (cached, delta)" : ""}: ${reads
              ->Array.length
              ->Int.toString} event(s)${reads->Array.length == 0
                ? ""
                : ` [${reads->Array.join(", ")}]`}`,
          )
        })
        ->Effect.tap(_ =>
          wholeEventTypes
          ->Array.filterMap(
            t => {
              let read =
                seen
                ->Dict.get(Reventless.DcbFenceCount.seenKey(Reventless.DcbTag.kindTag(t), t))
                ->Option.getOr(0)
              read > wholeReadWarnAt ? Some(`${t}: ${read->Int.toString}`) : None
            },
          )
          ->Array.join(", ")
          ->(
            large =>
              large == ""
                ? Effect.succeed()
                : EffectLogger.logWarn(
                    ~comp,
                    ~ids,
                    `read whole more than ${wholeReadWarnAt->Int.toString} events of a kind (${large}); a whole read is meant for kinds with few events`,
                  )
          )
        )
        ->Effect.flatMap(((state, headPosition, _, owners, repeated)) =>
          switch (
            unreadable.contents,
            Reventless.DcbFenceCount.shortfalls(fences, fenceClauses, seen),
          ) {
          | (Some((detail, newer)), _) =>
            cacheInvalidate()
            // A newer event is read by newer code: during a deploy, the command is sent
            // again and the newer code answers it.
            CommandTopic_Helpers.reportRejected(
              ~component=Spec.name,
              ~correlationId=cmdJson.meta.correlationId,
              ~claimed=cmdJson.meta.callerClaim->Option.isSome,
              ~causationId=?cmdJson.meta.causationId,
              ~cause=newer ? VersionMismatch : InfrastructureFailure,
              cmdJson.meta.msgId,
              {errorCode: Reventless.CommandOutcome.code(UnreadableEvent), errorDetail: detail},
            )
            EffectLogger.logError(~comp, ~ids, `not decided: ${detail}`)->Effect.map(
              _ => Error(detail),
            )
          | (None, []) =>
            // Identity, not content: the decision model folds the whole matched
            // history, so serialising it here makes the line's size a function of
            // how long the entity has been in use.
            EffectLogger.logDebug(
              ~comp,
              ~ids,
              `deciding: id=${entityId->Option.getOr("-")} head=${headPosition->Option.getOr(
                  "-",
                )} cmd=${cmdJson->LogFormat.cmdName}`,
            )->Effect.flatMap(
              _ =>
                switch ownershipRefusal(owners) {
                | _ if repeated =>
                  // Before `decide`, and before the ownership check it passed the first
                  // time: the partition already holds events this command caused, so it
                  // was delivered again. Accepted, nothing new.
                  CommandTopic_Helpers.reportAccepted(
                    ~component=Spec.name,
                    ~correlationId=cmdJson.meta.correlationId,
                    ~causationId=?cmdJson.meta.causationId,
                    cmdJson.meta.msgId,
                    switch entityId {
                    | Some(eid) => {entityId: eid, eventCount: 0}
                    | None => {eventCount: 0}
                    },
                  )
                  EffectLogger.logInfo(
                    ~comp,
                    ~ids,
                    `repeat dropped: ${cmdJson->LogFormat.cmdName} msgId=${cmdJson.meta.msgId} already caused events in id=${entityId->Option.getOr(
                        "-",
                      )}`,
                  )->Effect.map(_ => Ok("ok"))
                | Some({rejected, isDefect}) =>
                  // Refused before `decide`; the read snapshot is still valid.
                  cachePut((state, headPosition, owners, seen))
                  CommandTopic_Helpers.reportRejected(
                    ~component=Spec.name,
                    ~correlationId=cmdJson.meta.correlationId,
                    ~claimed=cmdJson.meta.callerClaim->Option.isSome,
                    ~causationId=?cmdJson.meta.causationId,
                    ~cause=AccessRefusal,
                    cmdJson.meta.msgId,
                    rejected,
                  )
                  let line = `refused: ${rejected.errorDetail} id=${entityId->Option.getOr("-")}`

                  (
                    isDefect
                      ? EffectLogger.logError(~comp, ~ids, line)
                      : EffectLogger.logWarn(~comp, ~ids, line)
                  )->Effect.map(_ => Ok("rejected"))
                | None =>
                  switch Decision.decide(state, command'.command) {
                  | Ok(newEvents) if newEvents->Array.length == 0 =>
                    // No append, but the read snapshot is valid — cache it for the next command.
                    cachePut((state, headPosition, owners, seen))
                    CommandTopic_Helpers.reportAccepted(
                      ~component=Spec.name,
                      ~correlationId=cmdJson.meta.correlationId,
                      ~causationId=?cmdJson.meta.causationId,
                      cmdJson.meta.msgId,
                      switch entityId {
                      | Some(eid) => {entityId: eid, eventCount: 0}
                      | None => {eventCount: 0}
                      },
                    )
                    EffectLogger.logInfo(~comp, ~ids, "no events produced")->Effect.map(
                      _ => Ok("ok"),
                    )
                  | Ok(newEvents) =>
                    let eventTime = Message.sentAtOf(
                      ~commandSchema=Spec.commandSchema,
                      command'.command,
                    )
                    let encoded =
                      newEvents->Array.map(
                        e =>
                          encodeEvent(
                            ~parentMeta=command'.meta,
                            ~eventTime?,
                            ~tagKeysByEventType,
                            e,
                          ),
                      )
                    Effect.promise(() => sealRawEvents(encoded))->Effect.flatMap(
                      sealResult =>
                        switch sealResult {
                        | Error(detail) =>
                          // Refused before the append: nothing is stored, and the read
                          // snapshot is still valid.
                          cachePut((state, headPosition, owners, seen))
                          CommandTopic_Helpers.reportRejected(
                            ~component=Spec.name,
                            ~correlationId=cmdJson.meta.correlationId,
                            ~claimed=cmdJson.meta.callerClaim->Option.isSome,
                            ~causationId=?cmdJson.meta.causationId,
                            ~cause=InfrastructureFailure,
                            cmdJson.meta.msgId,
                            {
                              errorCode: Reventless.CommandOutcome.code(AppendFailed),
                              errorDetail: detail,
                            },
                          )
                          EffectLogger.logError(
                            ~comp,
                            ~ids,
                            `append refused: ${detail}`,
                          )->Effect.map(_ => Error(detail))
                        | Ok(rawEvents) =>
                          let eventCount = rawEvents->Array.length->Int.toString
                          // Through the redacting formatter, like every other log line.
                          let eventDetails =
                            rawEvents
                            ->Array.map(
                              e =>
                                switch e.data {
                                | Object(dict) =>
                                  Message.combineMessage(
                                    e.eventType,
                                    dict,
                                  )->LogFormat.cmdLabelOfJson
                                | _ => LogFormat.bold(e.eventType)
                                },
                            )
                            ->Array.join(", ")
                          let eventJsons = rawEvents->Array.map(e => e.data)->JSON.Encode.array
                          let fenceCounts = Reventless.DcbFenceCount.readCounts(
                            fences,
                            fenceClauses,
                            seen,
                          )
                          let condition: Reventless.DcbTag.appendCondition = {
                            query,
                            after: ?headPosition,
                            fenceCounts: ?(fenceCounts == [] ? None : Some(fenceCounts)),
                          }
                          EffectLogger.logInfo(
                            ~comp,
                            ~ids,
                            ~detail=eventJsons,
                            `produced ${eventCount} event(s): [${eventDetails}]`,
                          )
                          ->Effect.flatMap(
                            _ =>
                              Effect.promise(
                                () =>
                                  // What it did not read cannot have changed under it: no condition.
                                  Reventless.DcbTag.readsNothing(query)
                                    ? dcbEventLog.append(rawEvents)
                                    : dcbEventLog.append(rawEvents, ~condition),
                              ),
                          )
                          ->Effect.flatMap(
                            appendResult =>
                              switch appendResult {
                              | Ok(_position) =>
                                // Cache the decided-on state at the read head (NOT including the
                                // events we just appended, and NOT the returned position): the
                                // next command's delta read picks our events up from `headPosition`.
                                cachePut((state, headPosition, owners, seen))
                                CommandTopic_Helpers.reportAccepted(
                                  ~component=Spec.name,
                                  ~correlationId=cmdJson.meta.correlationId,
                                  ~causationId=?cmdJson.meta.causationId,
                                  cmdJson.meta.msgId,
                                  switch entityId {
                                  | Some(eid) => {
                                      entityId: eid,
                                      eventCount: rawEvents->Array.length,
                                    }
                                  | None => {eventCount: rawEvents->Array.length}
                                  },
                                )
                                EffectLogger.logInfo(
                                  ~comp,
                                  ~ids,
                                  `append: ${eventCount} event(s)`,
                                )->Effect.map(_ => Ok("ok"))
                              | Error(err) =>
                                // Typed classification (was substring-matching the error string,
                                // which disagreed with the backends' casing).
                                let (errorCode, errDetail) = switch err {
                                | ReventlessInfra.DcbEventLog.Conflict => (
                                    Reventless.CommandOutcome.code(Conflict),
                                    "conflict: condition check failed",
                                  )
                                | StorageFailure(msg) => (
                                    Reventless.CommandOutcome.code(AppendFailed),
                                    msg,
                                  )
                                }
                                if retries > 0 {
                                  // Re-seed from the just-read snapshot so the retry reads only
                                  // the delta the conflicting writer added, not full history.
                                  seed := Some((state, headPosition, owners, seen))
                                  // Per-slice CloudWatch counter: rising AppendRetry signals a
                                  // slice feeling contention (the metric to watch the eventual
                                  // default with — see dcb-high-contention-handling.md).
                                  Metrics.emitCount(~metric="AppendRetry", ~slice=Spec.name)
                                  EffectLogger.logWarn(
                                    ~comp,
                                    ~ids,
                                    `append failed (retrying ${(maxRetries - retries + 1)
                                        ->Int.toString}/${maxRetries->Int.toString}): ${errDetail}`,
                                  )->Effect.flatMap(_ => attempt(~retries=retries - 1))
                                } else {
                                  // Retries exhausted — drop any cached snapshot so the next
                                  // command for this entity takes the cold full-read path.
                                  cacheInvalidate()

                                  // A surfaced Conflict means the 3-retry loop could not absorb
                                  // the contention — the operator signal for "this slice is hot"
                                  // (consider sharding / async — Issue 10, §4 of the analysis).
                                  if errorCode == Reventless.CommandOutcome.code(Conflict) {
                                    Metrics.emitCount(~metric="AppendConflict", ~slice=Spec.name)
                                  }
                                  // Both arms here are storage, not the model: a surfaced Conflict is
                                  // contention the retry loop couldn't absorb, and AppendFailed is the
                                  // store failing. `decide` had already said Ok.
                                  CommandTopic_Helpers.reportRejected(
                                    ~component=Spec.name,
                                    ~correlationId=cmdJson.meta.correlationId,
                                    ~claimed=cmdJson.meta.callerClaim->Option.isSome,
                                    ~causationId=?cmdJson.meta.causationId,
                                    ~cause=InfrastructureFailure,
                                    cmdJson.meta.msgId,
                                    {errorCode, errorDetail: errDetail},
                                  )
                                  EffectLogger.logError(
                                    ~comp,
                                    ~ids,
                                    `append failed, retries exhausted: ${errDetail}`,
                                  )->Effect.map(_ => Error(errDetail))
                                }
                              },
                          )
                        },
                    )
                  | Error(error) =>
                    // Business-rule rejection — no append, but the read snapshot is valid; cache it.
                    cachePut((state, headPosition, owners, seen))
                    let errorJson = error->Reventless.Util_Sury.toJson(Spec.errorSchema)
                    let errorCode = errorJson->Message.variantNameOfJson
                    let (_, payloadDict) = errorJson->Message.splitMessage
                    let errorDetail =
                      payloadDict->Dict.toArray->Array.length == 0
                        ? ""
                        : payloadDict->JSON.Encode.object->JSON.stringify
                    CommandTopic_Helpers.reportRejected(
                      ~component=Spec.name,
                      ~correlationId=cmdJson.meta.correlationId,
                      ~claimed=cmdJson.meta.callerClaim->Option.isSome,
                      ~causationId=?cmdJson.meta.causationId,
                      ~cause=DomainRejection,
                      cmdJson.meta.msgId,
                      {errorCode, errorDetail},
                    )
                    EffectLogger.logError(
                      ~comp,
                      ~ids,
                      `decide rejected: ${errorCode} ${errorDetail}`,
                    )->Effect.map(_ => Ok("rejected"))
                  }
                },
            )
          | (None, missing) => indexBehind(missing)
          }
        )
      )
    }

    attempt(~retries=maxRetries)
  }

  // CommandTopic handler — processes each command sequentially through handleSingleCommand,
  // returning Ok(reference) or Error(reference) per command.
  let handleCommands = (
    ~tagKeysByEventType=Dict.make(),
    ~crossPartitionTagKeys=[],
    ~crossPartitionPairs=[],
    ~partitionTag=?,
    dcbEventLog,
    stream,
  ) => {
    let partitionTag = switch partitionTag {
    | Some(_) => partitionTag
    | None => slicePartitionTag->Lazy.get
    }
    // The kind tag is read across partitions, also where the caller did not thread the boundary.
    let crossPartitionTagKeys =
      wholeEventTypes == [] || crossPartitionTagKeys->Array.includes(Reventless.DcbTag.kindTagKey)
        ? crossPartitionTagKeys
        : crossPartitionTagKeys->Array.concat([Reventless.DcbTag.kindTagKey])
    let payloadTagKeys =
      scopeShape->Reventless.DcbTag.commandPayloadTagKeys(~partitionTag, ~crossPartitionTagKeys)
    let pairEventTypes =
      crossPartitionPairs->Reventless.DcbScopeInference.pairEventTypes(~reader=Spec.name)
    stream
    ->Stream.mapEffect(({ReventlessInfra.CommandTopic.reference: reference, command}) =>
      handleSingleCommand(
        ~tagKeysByEventType,
        ~crossPartitionTagKeys,
        ~payloadTagKeys,
        ~pairEventTypes,
        ~partitionTag,
        dcbEventLog,
        command,
      )->Effect.map(result =>
        switch result {
        | Ok(_) => Ok(reference)
        | Error(_) => Error(reference)
        }
      )
    )
    ->Stream.runCollect
  }
}
