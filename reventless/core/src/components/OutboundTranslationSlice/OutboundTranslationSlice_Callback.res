// OutboundTranslationSlice callback — implements the tracked external call pattern.
//
// Phase 1 (collect): updates the in-memory TODO list from events (no resolve)
// Phase 2 (translate): calls Translation.translate for each pending item individually

@schema
type todoStatus =
  | Pending
  | Processing
  | Completed
  /** Failed and will be tried again. */
  | Failed
  /** Failed for the last time — the retry budget is spent and no pass will pick
      this row up again. Distinct from `Failed` because the two are opposite
      instructions to whoever is reading: wait, or intervene. */
  | Abandoned

@schema
type todoRow = {
  item: JSON.t,
  status: todoStatus,
  createdAt: string,
  processedAt?: string,
  completedAt?: string,
  retryCount: int,
  /** The ceiling `retryCount` is racing, copied from the Spec when the row is
      created. Optional because rows written before this field existed are
      rehydrated through `S.parseOrThrow`, and a required field would fail that
      decode — silently, since the restore swallows it per row. */
  maxRetries?: int,
  lastError?: string,
  /** The event that created the row, so the command sent for it continues its
      flow. Absent on rows written before it existed. */
  source?: Message.flowSource,
  /** Until when the runtime that claimed the row to translate it holds it. Past
      it, a `Processing` row is one whose runtime stopped, and may be claimed again. */
  claimedUntil?: string,
}

/** The item schema seen through the `JSON.t` the row actually stores.

    `item` holds `Spec.outboundItemSchema`-encoded JSON, so the item schema
    already describes the stored value exactly — only the ReScript types
    disagree. */
external itemAsJson: S.t<'item> => S.t<JSON.t> = "%identity"

/**
The row schema as the API describes it: `item` carried by the slice's own item
schema instead of as opaque JSON.

`todoRowSchema` types `item` as `JSON.t`, which the schema→GraphQL IR can only
classify as `Unknown` — and `Unknown` renders as `String!`. The field then
serves a stored object through a String, which fails at execution ("String
cannot represent value: { … }") the moment a client selects it. Describing the
item shape gives the field a real object type instead.

Shape only: never encode or parse a row with this. The runtime field is `JSON.t`
and the identity cast above would have `S.parseOrThrow` hand back an item where
the row's own code expects JSON.
*/
let todoRowSchemaFor = (itemSchema: S.t<'item>): S.t<todoRow> =>
  S.schema(s => {
    item: s.matches(itemSchema->itemAsJson),
    status: s.matches(todoStatusSchema),
    createdAt: s.matches(S.string),
    processedAt: ?s.matches(S.option(S.string)),
    completedAt: ?s.matches(S.option(S.string)),
    retryCount: s.matches(S.int),
    maxRetries: ?s.matches(S.option(S.int)),
    lastError: ?s.matches(S.option(S.string)),
    source: ?s.matches(S.option(Message.flowSourceSchema)),
    claimedUntil: ?s.matches(S.option(S.string)),
  })

/**
The runtime protocol between a built callback and whoever drives it.

Defined here, once, and referenced by every party — `module type T` below, the
in-process builder, and the AWS entry point, which cannot name `T` because it
builds callbacks dynamically per `HANDLER_CONFIG` entry and must ascribe a
structural type at the JS boundary.

That ascription is the reason these aliases exist. A driver that restates the
shape instead of referencing it becomes a second source of truth that the
compiler cannot reconcile with this one: when `phase1` gained its `sourceId`,
the AWS entry point kept passing bare events and nothing complained, because its
hand-written copy was internally consistent. The mismatch surfaced only at
runtime, as `undefined` destructured from a tuple that was never a tuple.
*/
type phase1<'event> = (
  array<(string, 'event)>,
  ~metas: array<option<Reventless.Message.meta>>=?,
  ~capabilities: Reventless.Capabilities.t,
) => promise<unit>

/**
Where rows are shared by runtimes that run at once, as Lambdas share a table, each
row is claimed before it is translated, so no two translate it. `claim(id, row)`
stores `row` (already `Processing`, with its `claimedUntil`) only if the stored row
is still the one this runtime read, and says whether it did. A row it could not
claim is another runtime's: phase 2 drops it from its own list. Without a claim,
the list is this runtime's alone.
*/
type claim = (string, todoRow) => promise<bool>

/** How long a claim holds: past the longest a runtime may run. */
let claimMs =
  15. *. 60. *. 1000.

/** Whether a `Processing` row's claim has run out at `now`. A row with no claim is
    one an older build left `Processing`: its runtime is gone. */
let claimRanOut = (row: todoRow, ~now: Date.t) =>
  row.status == Processing &&
    row.claimedUntil->Option.mapOr(true, until => Date.fromString(until) < now)

/** Phase 2: translate all pending items, optionally publishing commands.

    `~capabilities` is supplied by whoever drives the callback — the in-process
    builder or the Lambda entry point — because that is the layer that knows what
    the platform provisioned. It arrives here rather than at `Make` so the
    functor stays a pure function of the Spec, appliable before a runtime exists. */
type phase2 = (
  ReventlessInfra.CommandTopic.publishJsons,
  ~capabilities: Reventless.Capabilities.t,
  ~publishJsonsAndWait: CommandTopic_Helpers.publishJsonsAndWait=?,
  ~claim: claim=?,
) => promise<unit>

/** The whole protocol as a value — what a driver holding a built callback needs,
    with no knowledge of the Spec it was built from. */
type runtime<'event> = {
  todoItems: Dict.t<todoRow>,
  phase1: phase1<'event>,
  phase2: phase2,
}

module type T = {
  module Spec: Reventless.OutboundTranslationSlice.Spec
  module Translation: Reventless.OutboundTranslationSlice.Translation with module Spec := Spec

  /** The in-memory TODO list -- maps item ID to row. */
  let todoItems: Dict.t<todoRow>

  /** Phase 1: update TODO list from a batch of `(sourceId, event)` pairs
      (collect only, no resolve). `sourceId` is the envelope id of the entity the
      event was published for. `~metas`, by the same index, are the events' metas
      where their envelopes had one: a row keeps its event's flow from them. `~capabilities` supplies the key a
      personal item's row id is fingerprinted with. */
  let phase1: phase1<Spec.consumedEvent>

  /** Phase 2: translate all pending items, optionally publishing commands via publishJsons. */
  let phase2: phase2

  /** Takes in the rows a store held when this runtime started, each with its `id`:
      the unfinished ones, unless the list has the id already. Returns how many. */
  let restoreItems: array<JSON.t> => int
}

module Make = (
  Spec: Reventless.OutboundTranslationSlice.Spec,
  Translation: Reventless.OutboundTranslationSlice.Translation with module Spec := Spec,
): (T with module Spec = Spec and module Translation := Translation) => {
  module Spec = Spec
  module Translation = Translation

  let todoItems: Dict.t<todoRow> = Dict.make()

  let now = () => Date.make()->Date.toISOString

  // A `Processing` row comes in too: phase 2 leaves it until its claim runs out. One
  // row that cannot be read is reported, and the others still come in.
  let restoreItems = (rows: array<JSON.t>) =>
    rows->Array.reduce(0, (count, json) => {
      let id =
        json
        ->JSON.Decode.object
        ->Option.flatMap(d => d->Dict.get("id"))
        ->Option.flatMap(JSON.Decode.string)
      switch id {
      | Some(id) if todoItems->Dict.get(id)->Option.isNone =>
        switch json->Reventless.Util_Sury.fromJson(todoRowSchema) {
        | {status: Pending | Processing | Failed} as row =>
          todoItems->Dict.set(id, row)
          count + 1
        | {status: Completed | Abandoned} => count
        | exception exn =>
          EffectLogger.logError(
            ~comp=`OutboundTranslationSlice(${Spec.name})`,
            `a stored row could not be read back and is left out: ${exn
              ->JsExn.fromException
              ->Option.flatMap(JsExn.message)
              ->Option.getOr("unknown")}`,
          )->Effect.runSync
          count
        }
      | _ => count
      }
    })

  // Meta for a command emitted for a row: derived from the event that created
  // the row, so the command continues its flow (its correlation id, the event's
  // message id as causation, its user and trace parent). A row without a source
  // (written before rows kept one, or given no meta) starts a new flow.
  //
  // `service` names the command's TARGET, matching what the API path does
  // (`CommandGenerator_Callback` passes `~serviceName=AggregateSpec.name`). It is
  // load-bearing rather than descriptive: an aggregate derives its event's meta
  // from the command's, and ReadModel/AutomationSlice callbacks dispatch mappings
  // on `meta.service`. Naming the slice here instead makes the aggregate emit an
  // event no mapping for that aggregate matches — projected as zero actions, with
  // no error. Falls back to the slice's own name only when there is no target, in
  // which case the command goes to the plugin's DCB topic and nothing dispatches
  // on it.
  let makeMeta = (row: todoRow): Reventless.Message.meta => {
    let service = Spec.targetName->Option.getOr(`OutboundTranslationSlice:${Spec.name}`)
    switch row.source {
    | Some(source) => Message.deriveMetaFromSource(source, ~service)
    | None => Message.generateMeta(~service)
    }
  }

  /** Record a failed attempt. The row is marked `Abandoned` at the moment the
      budget runs out rather than being left to fall out of the next pass's
      filter, so a reader never has to compare `retryCount` against a constant
      that lives only in this Spec. */
  let afterFailedAttempt = (row: todoRow, ~lastError: option<string>=?): todoRow => {
    let retryCount = row.retryCount + 1
    {
      ...row,
      status: retryCount >= Spec.maxRetries ? Abandoned : Failed,
      retryCount,
      lastError: ?switch lastError {
      | Some(_) as given => given
      | None => row.lastError
      },
    }
  }

  /** The row after the target refused the command `translate` produced. Only an
      infrastructure failure is retried: a retry runs `translate` again, and the
      outside service has already acted once. A business or permission refusal
      ends the row, with the target's reason. */
  let afterRefusal = (
    row: todoRow,
    ~cause: CommandTopic_Helpers.refusalCause,
    ~lastError: string,
  ): todoRow =>
    switch cause {
    | InfrastructureFailure | VersionMismatch => row->afterFailedAttempt(~lastError)
    | DomainRejection | AccessRefusal => {...row->afterFailedAttempt(~lastError), status: Abandoned}
    }

  /** Ask the slice whether abandonment is worth telling the domain about, and
      publish what it says. Failing to publish here cannot mark the row for retry
      — the budget is what ran out — so the loss is logged and the row stays
      `Abandoned`. */
  let announceAbandonment = async (
    ~id: string,
    ~row: todoRow,
    ~publishJsons: ReventlessInfra.CommandTopic.publishJsons,
  ) =>
    switch Reventless.Semantic.readingRecorded(() =>
      row.item->Reventless.Util_Sury.fromJson(Spec.outboundItemSchema)
    ) {
    | item =>
      switch Translation.onExhausted(id, item, ~lastError=row.lastError) {
      | None => ()
      | Some((targetId, cmd)) =>
        try {
          let msg: Reventless.Message.commandJson = {
            id: targetId,
            meta: makeMeta(row),
            commandJson: cmd->Reventless.Util_Sury.toJson(Spec.inboundCommandSchema),
          }
          await publishJsons([msg])
        } catch {
        | exn =>
          let errMsg =
            exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
          EffectLogger.logError(
            ~comp=`OutboundTranslationSlice(${Spec.name})`,
            ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
            `retries exhausted for ${id}, and the abandonment command could not be published: ${errMsg}`,
          )->Effect.runSync
        }
      }
    | exception _ =>
      EffectLogger.logError(
        ~comp=`OutboundTranslationSlice(${Spec.name})`,
        ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
        `retries exhausted for ${id}, and its item could not be decoded to announce it`,
      )->Effect.runSync
    }

  // A work item that carries personal data is stored the way an event is: its
  // marked fields sealed, and its row keyed by a fingerprint of the key `collect`
  // chose, which may hold the address the work is about. A table key can be
  // neither encrypted nor erased.
  let personalFields = Reventless.Pii.recordFields(Spec.outboundItemSchema)
  let fingerprintPurpose = `outboundWorkItem:${Spec.name}`
  let warnedUnkeyed = ref(false)

  /** The id a row is stored under, or `None` when it cannot be stored safely. */
  let storedKey = (key, ~capabilities: Reventless.Capabilities.t): option<string> =>
    if personalFields == [] {
      Some(key)
    } else {
      switch capabilities.secrets.fingerprint(~purpose=fingerprintPurpose, key) {
      | Ok(fingerprint) => Some(fingerprint)
      | Error(Unavailable(why)) =>
        if Reventless.Pii.Provider.isRequired() {
          EffectLogger.logError(
            ~comp=`OutboundTranslationSlice(${Spec.name})`,
            `a work item was not stored: its row id cannot be fingerprinted (${why})`,
          )->Effect.runSync
          None
        } else {
          if !warnedUnkeyed.contents {
            warnedUnkeyed := true
            EffectLogger.logWarn(
              ~comp=`OutboundTranslationSlice(${Spec.name})`,
              `work items carrying personal data are keyed in the clear: no key to fingerprint them with (${why})`,
            )->Effect.runSync
          }
          Some(key)
        }
      }
    }

  let phase1 = async (
    events: array<(string, Spec.consumedEvent)>,
    ~metas: array<option<Reventless.Message.meta>>=[],
    ~capabilities: Reventless.Capabilities.t,
  ) =>
    for i in 0 to events->Array.length - 1 {
      let (sourceId, event) = events->Array.getUnsafe(i)
      let source =
        metas->Array.get(i)->Option.flatMap(meta => meta)->Option.map(Message.flowSourceOf)
      // Collect new outbound items
      let collected = Translation.collect(event, ~sourceId)
      for j in 0 to collected->Array.length - 1 {
        let (key, item) = collected->Array.getUnsafe(j)
        switch storedKey(key, ~capabilities) {
        | None => ()
        | Some(id) if todoItems->Dict.get(id)->Option.isSome => () // idempotent
        | Some(id) =>
          let json = item->Reventless.Util_Sury.toJson(Spec.outboundItemSchema)
          let stored = switch json {
          | Object(data) if personalFields != [] =>
            (
              await Reventless.Pii.sealRecord(Spec.outboundItemSchema, data)
            )->Result.map(d => JSON.Object(d))
          | other => Ok(other)
          }
          switch stored {
          | Error(e) =>
            EffectLogger.logError(
              ~comp=`OutboundTranslationSlice(${Spec.name})`,
              ~ids=?source->Option.map(EffectLogger.idsOfSource),
              `a work item was not stored: ${e->Reventless.Pii.errorMessage}`,
            )->Effect.runSync
          | Ok(stored) =>
            let row: todoRow = {
              item: stored,
              status: Pending,
              createdAt: now(),
              retryCount: 0,
              maxRetries: Spec.maxRetries,
              ?source,
            }
            todoItems->Dict.set(id, row)
          }
        }
      }
    }

  let phase2 = async (
    publishJsons: ReventlessInfra.CommandTopic.publishJsons,
    ~capabilities: Reventless.Capabilities.t,
    ~publishJsonsAndWait: option<CommandTopic_Helpers.publishJsonsAndWait>=?,
    ~claim: option<claim>=?,
  ) => {
    let publishJsons = CommandSent.announcing(
      ~comp=`OutboundTranslationSlice(${Spec.name})`,
      publishJsons,
    )
    let publishJsonsAndWait =
      publishJsonsAndWait->Option.map(wait =>
        CommandSent.announcingAndWaiting(~comp=`OutboundTranslationSlice(${Spec.name})`, wait)
      )
    // Ids that ran out of budget during this pass, announced once at the end so
    // one item's abandonment cannot interleave with another's attempt.
    let newlyAbandoned: array<string> = []

    // A `Failed` row at or past the ceiling is one an older build left stranded,
    // or one whose Spec lowered `maxRetries` under it. Either way it is abandoned
    // in fact, so say so rather than letting it sit in a status that promises a
    // retry no pass will make.
    todoItems
    ->Dict.toArray
    ->Array.forEach(((id, row)) =>
      if row.status == Failed && row.retryCount >= Spec.maxRetries {
        todoItems->Dict.set(id, {...row, status: Abandoned})
        newlyAbandoned->Array.push(id)
      }
    )

    let pending =
      todoItems
      ->Dict.toArray
      ->Array.filter(((_, row)) =>
        row.status == Pending ||
        row.status == Failed && row.retryCount < Spec.maxRetries ||
        claimRanOut(row, ~now=Date.make())
      )

    // Process each item individually -- each translate call is independent
    let _ = await pending->Array.reduce(Promise.resolve(), async (prev, (id, read)) => {
      let _ = await prev

      // Claimed first, so no other runtime translates it too.
      let claimed = {
        ...read,
        status: Processing,
        processedAt: now(),
        claimedUntil: Date.fromTime(Date.now() +. claimMs)->Date.toISOString,
      }
      // Taken in this runtime's own list at once: another pass of it, started while an
      // earlier row was translated, may have taken this one since it was listed.
      let free = switch todoItems->Dict.get(id) {
      | Some(current) => current === read
      | None => false
      }
      if free {
        todoItems->Dict.set(id, claimed)
      }
      let ours = switch claim {
      | Some(claim) if free =>
        switch await claim(id, claimed) {
        | ours => ours
        | exception JsExn(err) =>
          todoItems->Dict.set(id, read)
          JsExn.throw(err)
        }
      | _ => true
      }
      if !free {
        ()
      } else if !ours {
        EffectLogger.logInfo(
          ~comp=`OutboundTranslationSlice(${Spec.name})`,
          ~ids=?read.source->Option.map(EffectLogger.idsOfSource),
          `${id}: another runtime holds it; left to that one`,
        )->Effect.runSync
        todoItems->Dict.delete(id)
      } else {
        let row = read

        // Opened first: a personal field is sealed in the row, and one whose
        // subject was erased since leaves nothing to send.
        let opened = switch row.item {
        | Object(data) if personalFields != [] =>
          switch await Reventless.Pii.openRecord(Spec.outboundItemSchema, data) {
          | Ok(data) =>
            switch Reventless.Pii.goneField(Spec.outboundItemSchema, data) {
            | Some(field) => Error(#Gone(field))
            | None => Ok(JSON.Object(data))
            }
          | Error(e) => Error(#Unopened(e->Reventless.Pii.errorMessage))
          }
        | other => Ok(other)
        }
        let item = switch opened {
        | Error(#Gone(field)) =>
          EffectLogger.logInfo(
            ~comp=`OutboundTranslationSlice(${Spec.name})`,
            ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
            `${id}: its ${field} was erased; nothing to do`,
          )->Effect.runSync
          todoItems->Dict.set(id, {...row, status: Completed, completedAt: now()})
          None
        | Error(#Unopened(why)) =>
          EffectLogger.logError(
            ~comp=`OutboundTranslationSlice(${Spec.name})`,
            ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
            `${id}: its work item does not open: ${why}`,
          )->Effect.runSync
          let updated = row->afterFailedAttempt(~lastError=why)
          todoItems->Dict.set(id, updated)
          if updated.status == Abandoned {
            newlyAbandoned->Array.push(id)
          }
          None
        | Ok(itemJson) =>
          try Reventless.Semantic.readingRecorded(() =>
            itemJson->Reventless.Util_Sury.fromJson(Spec.outboundItemSchema)
          )->Some catch {
          | exn =>
            let errMsg =
              exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
            EffectLogger.logError(
              ~comp=`OutboundTranslationSlice(${Spec.name})`,
              ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
              `failed to decode outboundItem: ${errMsg}`,
            )->Effect.runSync
            None
          }
        }

        switch item {
        | None => ()
        | Some(item) =>
          // A message sent for this item says which flow it came of.
          let capabilities = switch row.source {
          | Some({correlationId, msgId}) => {
              ...capabilities,
              messaging: capabilities.messaging->Reventless.Messaging.withCause(
                ~cause={correlationId, msgId},
              ),
            }
          | None => capabilities
          }
          let result = try await Translation.translate(id, item, ~capabilities) catch {
          | exn =>
            let msg =
              exn
              ->JsExn.fromException
              ->Option.flatMap(JsExn.message)
              ->Option.getOr("unknown error")
            Error(msg)
          }

          switch result {
          | Ok(Some((targetId, cmd))) =>
            // Encode command and publish
            let commandJson = try cmd
            ->Reventless.Util_Sury.toJson(Spec.inboundCommandSchema)
            ->Some catch {
            | exn =>
              let errMsg =
                exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
              EffectLogger.logError(
                ~comp=`OutboundTranslationSlice(${Spec.name})`,
                ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
                `failed to encode inbound command: ${errMsg}`,
              )->Effect.runSync
              None
            }

            switch commandJson {
            | Some(commandJson) =>
              try {
                let msg: Reventless.Message.commandJson = {
                  id: targetId,
                  meta: makeMeta(row),
                  commandJson,
                }
                let refusal = switch publishJsonsAndWait {
                | Some(wait) =>
                  switch (await wait([msg]))->Array.get(0) {
                  | Some(Rejected({errorCode, errorDetail, cause})) =>
                    Some((cause, CommandTopic_Helpers.describeRefusal(~errorCode, ~errorDetail)))
                  | Some(Accepted(_) | Pending(_)) | None => None
                  }
                | None =>
                  await publishJsons([msg])
                  None
                }
                switch refusal {
                | Some((cause, lastError)) =>
                  let updated = row->afterRefusal(~cause, ~lastError)
                  todoItems->Dict.set(id, updated)
                  if updated.status == Abandoned {
                    newlyAbandoned->Array.push(id)
                  }
                | None => todoItems->Dict.set(id, {...row, status: Completed, completedAt: now()})
                }
              } catch {
              | exn =>
                let errMsg =
                  exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
                EffectLogger.logError(
                  ~comp=`OutboundTranslationSlice(${Spec.name})`,
                  ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
                  `failed to publish command: ${errMsg}`,
                )->Effect.runSync
                let updated = row->afterFailedAttempt(~lastError=errMsg)
                todoItems->Dict.set(id, updated)
                if updated.status == Abandoned {
                  newlyAbandoned->Array.push(id)
                }
              }
            | None =>
              let updated = row->afterFailedAttempt
              todoItems->Dict.set(id, updated)
              if updated.status == Abandoned {
                newlyAbandoned->Array.push(id)
              }
            }

          | Ok(None) =>
            // Fire-and-forget: no command to publish
            todoItems->Dict.set(id, {...row, status: Completed, completedAt: now()})

          | Error(msg) =>
            let updated = row->afterFailedAttempt(~lastError=msg)
            todoItems->Dict.set(id, updated)
            if updated.status == Abandoned {
              newlyAbandoned->Array.push(id)
            }
          }
        }
      }
    })

    // The row is already `Abandoned`; this only asks whether the domain hears.
    let _ = await newlyAbandoned->Array.reduce(Promise.resolve(), async (prev, id) => {
      let _ = await prev
      switch todoItems->Dict.get(id) {
      | Some(row) => await announceAbandonment(~id, ~row, ~publishJsons)
      | None => ()
      }
    })
  }
}
