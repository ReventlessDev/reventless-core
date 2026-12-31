// AutomationSlice callback — implements the TODO list pattern with mixed-source
// dispatch (Plan 04).
//
// Phase 1 (collect/resolve): for each event JSON, look up its source by
// `meta.service`, decode against the matching `Mapping.sourceEventSchema`, and
// run the mapping's `collect`/`resolve`. Multiple mappings may share a source
// name; all matching mappings run.
//
// Phase 2 (process): walk pending TODO items; for each, call
// `Automation.process` to construct the command, encode against the command
// schema (sury enforces `@s.matches` / `@compositePartitionTag` invariants
// here — failures mark the item Failed for retry), and publish via
// `publishJsons`. Publish failures revert all `Processing` items to Failed
// for the next heartbeat sweep.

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

/** A target sent an open item's command and not yet answered. */
@schema
type sentTo = {
  target: string,
  /** When the command was sent; absent when sending failed, so the next sweep sends again. */
  sentAt?: string,
  /** How often it was sent, against the Spec's `maxRetries`. */
  tries: int,
}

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
  /** Why the last attempt failed: the target's refusal, or the failure to send. */
  lastError?: string,
  /** The event that created the row, so the commands sent for it continue its
      flow. Absent on rows written before it existed, and on rows a tick created. */
  source?: Message.flowSource,
  /** Until when the item stays open, in milliseconds since 1970, as `openUntil` gave it. */
  openUntil?: float,
  /** An open item's targets that answered its command, accepted or refused: not sent to again. */
  answered?: array<string>,
  /** An open item's targets sent its command and not yet answered. */
  inFlight?: array<sentTo>,
}

/** Reads the rows of a view whose fields hold the given values: what an automation
    that works through a view is handed at each sweep. A failed read rejects. */
type readRows = (~view: string, ~where: array<(string, string)>) => promise<array<JSON.t>>

/** The item schema seen through the `JSON.t` the row actually stores.

    `item` holds `Spec.todoItemSchema`-encoded JSON, so the item schema already
    describes the stored value exactly — only the ReScript types disagree. */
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
    openUntil: ?s.matches(S.option(S.float)),
    answered: ?s.matches(S.option(S.array(S.string))),
    inFlight: ?s.matches(S.option(S.array(sentToSchema))),
  })

/**
The runtime protocol between a built callback and whoever drives it — the same
arrangement as `OutboundTranslationSlice_Callback`, and for the same reason. The
AWS entry point builds callbacks dynamically and has to ascribe a structural type
at the JS boundary; pointing that ascription at these aliases is what keeps it
from becoming an unreconcilable second declaration of the shape.

Unlike outbound, phase 1 here takes *raw* envelope JSONs: the callback routes by
`meta.service` and unwraps `{id, meta, event}` itself, per-source, through the
registered Mappings.
*/
type phase1 = (
  array<JSON.t>,
  Reventless.AutomationSlice.context,
  ~capabilities: Reventless.Capabilities.t,
) => promise<unit>

/** Phase 2: process all pending items, publishing commands.

    With `~publishJsonsAndWait`, each command's outcome is read where the target
    answers inline: a refusal is recorded on the row instead of waiting out the
    processing timeout. An outcome of `Pending` leaves the row to that timeout.

    With `~readRows`, an automation that works through a view is handed its rows;
    without it such an automation's items stay open and nothing is sent for them. */
type phase2 = (
  ReventlessInfra.CommandTopic.publishJsons,
  ~publishJsonsAndWait: CommandTopic_Helpers.publishJsonsAndWait=?,
  ~readRows: readRows=?,
) => promise<unit>

/** The whole protocol as a value, for a driver that holds a built callback and
    knows nothing of the Spec behind it. */
type runtime = {
  todoItems: Dict.t<todoRow>,
  phase1: phase1,
  phase2: phase2,
  /** The slice's schedules, by key: what its schedules store holds. */
  schedules: Dict.t<AutomationSlice_Schedules.row>,
  /** What phase 1 changed in `schedules` since the last call, for the platform to
      follow once the rows are stored. */
  takeScheduleChanges: unit => array<AutomationSlice_Schedules.platformChange>,
  /** Folds the given events' `reschedule` into empty rows, in order: a rebuild. */
  rebuildSchedules: array<JSON.t> => unit,
}

/** A tick as the runtime receives an event: an envelope from the `Clock`
    source, recorded at the scheduled time. */
let tickEvent = (~key, ~at) =>
  JSON.Encode.object(
    Dict.fromArray([
      ("id", key->JSON.Encode.string),
      (
        "meta",
        {
          ...Message.generateMeta(~service=Reventless.Clock.name),
          time: at->Date.fromTime->Date.toISOString,
        }->Reventless.Util_Sury.toJson(Reventless.Message.metaSchema),
      ),
      (
        "event",
        Reventless.Clock.Tick({key, at})->Reventless.Util_Sury.toJson(Reventless.Clock.eventSchema),
      ),
    ]),
  )

module type T = {
  module Spec: Reventless.AutomationSlice.Spec
  module Automation: Reventless.AutomationSlice.Automation with module Spec := Spec

  /** The in-memory TODO list — maps item ID to row. */
  let todoItems: Dict.t<todoRow>

  /** Phase 1: update TODO list from a batch of raw event JSONs. Internally
      decodes per-source via the registered Mappings. */
  let phase1: phase1

  /** Phase 2: process all pending items, publishing commands via publishJsons. */
  let phase2: phase2

  let schedules: Dict.t<AutomationSlice_Schedules.row>
  let takeScheduleChanges: unit => array<AutomationSlice_Schedules.platformChange>
  let rebuildSchedules: array<JSON.t> => unit

  /** Takes in the rows a store held when this runtime started, each with its `id`:
      the unfinished ones, unless the list has the id already. Returns how many. */
  let restoreItems: array<JSON.t> => int
  /** Takes in the schedule rows a store held when this runtime started. */
  let restoreSchedules: array<JSON.t> => unit
}

module Make = (
  Spec: Reventless.AutomationSlice.Spec,
  Automation: Reventless.AutomationSlice.Automation with module Spec := Spec,
): (T with module Spec = Spec and module Automation := Automation) => {
  module Spec = Spec
  module Automation = Automation

  let todoItems: Dict.t<todoRow> = Dict.make()
  let schedules: Dict.t<AutomationSlice_Schedules.row> = Dict.make()
  let scheduleChanges: ref<array<AutomationSlice_Schedules.platformChange>> = ref([])

  let takeScheduleChanges = () => {
    let changes = scheduleChanges.contents
    scheduleChanges := []
    changes
  }

  // Only a slice that maps the Clock can receive the ticks a schedule sends.
  let readsClock =
    Automation.mappings->Array.some((module(M: Automation.Mapping)) =>
      M.sourceName == Reventless.Clock.name
    )

  let now = () => Date.make()->Date.toISOString

  // One row that cannot be read is reported, and the others still come in.
  let readStored = (json, schema) =>
    switch json->Reventless.Util_Sury.fromJson(schema) {
    | row => Some(row)
    | exception exn =>
      EffectLogger.logError(
        ~comp=`AutomationSlice(${Spec.name})`,
        `a stored row could not be read back and is left out: ${exn
          ->JsExn.fromException
          ->Option.flatMap(JsExn.message)
          ->Option.getOr("unknown")}`,
      )->Effect.runSync
      None
    }

  let restoreItems = (rows: array<JSON.t>) =>
    rows->Array.reduce(0, (count, json) => {
      let id =
        json
        ->JSON.Decode.object
        ->Option.flatMap(d => d->Dict.get("id"))
        ->Option.flatMap(JSON.Decode.string)
      switch id {
      | Some(id) if todoItems->Dict.get(id)->Option.isNone =>
        switch json->readStored(todoRowSchema) {
        | Some({status: Pending | Processing | Failed} as row) =>
          todoItems->Dict.set(id, row)
          count + 1
        | Some({status: Completed | Abandoned}) | None => count
        }
      | _ => count
      }
    })

  let restoreSchedules = (rows: array<JSON.t>) =>
    rows->Array.forEach(json =>
      switch json->readStored(AutomationSlice_Schedules.rowSchema) {
      | Some(row) if schedules->Dict.get(row.key)->Option.isNone =>
        schedules->Dict.set(row.key, row)
      | _ => ()
      }
    )

  // Meta for a command emitted for a row: derived from the event that created
  // the row, so the command continues its flow (its correlation id, the event's
  // message id as causation, its user and trace parent). A row without a source
  // (written before rows kept one, or created by a tick) starts a new flow.
  // `service` names the command's TARGET, matching the API path
  // (`CommandGenerator_Callback` passes `~serviceName=AggregateSpec.name`). An
  // aggregate derives its event meta from the command's, and ReadModel /
  // AutomationSlice callbacks dispatch mappings on `meta.service` — so naming
  // the slice here makes the target's own events unmatchable, silently.
  let makeMeta = (row: todoRow): Reventless.Message.meta =>
    switch row.source {
    | Some(source) => Message.deriveMetaFromSource(source, ~service=Spec.targetName)
    | None => Message.generateMeta(~service=Spec.targetName)
    }

  // A work item that carries personal data is stored the way an event is: its
  // marked fields sealed, its row keyed by a fingerprint of the key the mapping
  // chose, and that key sealed inside the item under `keyField`, so `process`,
  // `resolve` and `onExhausted` still see the key the slice wrote.
  let personalFields = Reventless.Pii.recordFields(Spec.todoItemSchema)
  let keyField = "$key"
  let fingerprintPurpose = `automationWorkItem:${Spec.name}`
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
            ~comp=`AutomationSlice(${Spec.name})`,
            `a work item was not stored: its row id cannot be fingerprinted (${why})`,
          )->Effect.runSync
          None
        } else {
          if !warnedUnkeyed.contents {
            warnedUnkeyed := true
            EffectLogger.logWarn(
              ~comp=`AutomationSlice(${Spec.name})`,
              `work items carrying personal data are keyed in the clear: no key to fingerprint them with (${why})`,
            )->Effect.runSync
          }
          Some(key)
        }
      }
    }

  /** The item as a row stores it: sealed, with the key it was collected under. */
  let storedItem = async (~key, item: Spec.todoItem): result<JSON.t, string> => {
    let json = item->Reventless.Util_Sury.toJson(Spec.todoItemSchema)
    switch (json, personalFields->Array.get(0)) {
    | (_, None) => Ok(json)
    | (Object(data), Some((_, marker))) =>
      let data = data->Dict.copy
      data->Dict.set(keyField, JSON.Encode.string(key))

      (
        await Reventless.Pii.sealFields(
          ~fields=personalFields->Array.concat([(keyField, marker)]),
          ~label=Spec.name,
          ~bare=true,
          data,
        )
      )
      ->Result.map(d => JSON.Object(d))
      ->Result.mapError(Reventless.Pii.errorMessage)
    | (other, _) => Ok(other)
    }
  }

  type opened =
    | Open({key: string, item: Spec.todoItem})
    | Gone(string)
    | Unopened(string)

  /** A row's item and the key it was collected under, opened. */
  let openRow = async (~id, row: todoRow): opened => {
    let decode = (json, ~key) =>
      switch Reventless.Semantic.readingRecorded(() =>
        json->Reventless.Util_Sury.fromJson(Spec.todoItemSchema)
      ) {
      | item => Open({key, item})
      | exception exn =>
        Unopened(exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown"))
      }
    switch row.item {
    | Object(data) if personalFields != [] =>
      switch await Reventless.Pii.openFields(
        ~fields=personalFields->Array.map(((f, _)) => f)->Array.concat([keyField]),
        data,
      ) {
      | Error(e) => Unopened(e->Reventless.Pii.errorMessage)
      | Ok(data) =>
        switch Reventless.Pii.goneField(Spec.todoItemSchema, data) {
        | Some(field) => Gone(field)
        | None =>
          let key = data->Dict.get(keyField)->Option.flatMap(JSON.Decode.string)->Option.getOr(id)
          data->Dict.delete(keyField)
          JSON.Object(data)->decode(~key)
        }
      }
    | json => json->decode(~key=id)
    }
  }

  /** How long a row may stay `Processing` before its command is sent again. */
  let processingTimeoutMs =
    15. *. 60. *. 1000.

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

  /** The row after the target refused its command. A business refusal or an
      infrastructure failure is a failed attempt, retried on the next pass: the
      target may not yet have seen an event the command depends on. A permission
      refusal ends the row, since waiting cannot change it. */
  let afterRefusal = (
    row: todoRow,
    ~cause: CommandTopic_Helpers.refusalCause,
    ~lastError: string,
  ): todoRow =>
    switch cause {
    | AccessRefusal => {...row->afterFailedAttempt(~lastError), status: Abandoned}
    | DomainRejection | InfrastructureFailure | VersionMismatch =>
      row->afterFailedAttempt(~lastError)
    }

  /** The command a slice wants published now that this item will never be
      processed again, if it wants one. The row is `Abandoned` either way. */
  let abandonmentCommand = async (~id: string, ~row: todoRow): option<
    Reventless.Message.commandJson,
  > =>
    switch await openRow(~id, row) {
    | Open({key, item}) =>
      Automation.onExhausted(key, item, ~lastError=row.lastError)->Option.flatMap(((
        targetId,
        command,
      )) =>
        switch command->Reventless.Util_Sury.toJson(Spec.commandSchema) {
        | commandJson => Some({Reventless.Message.id: targetId, meta: makeMeta(row), commandJson})
        | exception _ =>
          EffectLogger.logError(
            ~comp=`AutomationSlice(${Spec.name})`,
            ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
            `retries exhausted for ${id}, and the abandonment command could not be encoded`,
          )->Effect.runSync
          None
        }
      )
    | Gone(_) => None
    | Unopened(_) =>
      EffectLogger.logError(
        ~comp=`AutomationSlice(${Spec.name})`,
        ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
        `retries exhausted for ${id}, and its item could not be decoded to announce it`,
      )->Effect.runSync
      None
    }

  module Route = AutomationSlice_Route.Make(Spec, Automation)

  // An event's recorded time, from its envelope's ISO `meta.time`.
  let recordedAtOf = time =>
    switch Date.fromString(time)->Date.getTime {
    | millis if Float.isNaN(millis) => None
    | millis => Some(millis)
    }

  let apply = async (
    {collected, resolved}: AutomationSlice_Route.routed<Spec.todoItem>,
    ~capabilities,
    ~source: option<Message.flowSource>,
  ) => {
    for i in 0 to collected->Array.length - 1 {
      let (key, item) = collected->Array.getUnsafe(i)
      switch storedKey(key, ~capabilities) {
      | None => ()
      | Some(id) if todoItems->Dict.get(id)->Option.isSome => () // Already exists — skip
      | Some(id) =>
        switch await storedItem(~key, item) {
        | Error(why) =>
          EffectLogger.logError(
            ~comp=`AutomationSlice(${Spec.name})`,
            ~ids=?source->Option.map(EffectLogger.idsOfSource),
            `a work item was not stored: ${why}`,
          )->Effect.runSync
        | Ok(stored) =>
          let row: todoRow = {
            item: stored,
            status: Pending,
            createdAt: now(),
            retryCount: 0,
            maxRetries: Spec.maxRetries,
            ?source,
            openUntil: ?Automation.openUntil(item),
          }
          todoItems->Dict.set(id, row)
        }
      }
    }
    resolved
    ->Option.flatMap(key => storedKey(key, ~capabilities))
    ->Option.forEach(id =>
      todoItems
      ->Dict.get(id)
      ->Option.forEach(row => {
        todoItems->Dict.set(id, {...row, status: Completed, completedAt: now()})
      })
    )
  }

  let reschedule = (
    routed: array<AutomationSlice_Route.routed<Spec.todoItem>>,
    ~setBy,
    ~recordedAt,
  ) =>
    routed->Array.forEach(r =>
      r.rescheduled->Array.forEach(change =>
        if !readsClock {
          EffectLogger.logError(
            ~comp=`AutomationSlice(${Spec.name})`,
            ~ids={msgId: setBy},
            `a mapping changed a schedule, but no mapping reads the Clock, so no tick would reach the slice; the change is skipped`,
          )->Effect.runSync
        } else {
          switch schedules->AutomationSlice_Schedules.apply(change, ~setBy, ~recordedAt) {
          | Ok(platformChange) =>
            scheduleChanges := scheduleChanges.contents->Array.concat([platformChange])
          | Error(message) =>
            EffectLogger.logError(
              ~comp=`AutomationSlice(${Spec.name})`,
              ~ids={msgId: setBy},
              `${message}; the change is skipped`,
            )->Effect.runSync
          }
        }
      )
    )

  let phase1 = async (
    events: array<JSON.t>,
    sliceCtx: Reventless.AutomationSlice.context,
    ~capabilities: Reventless.Capabilities.t,
  ) =>
    for i in 0 to events->Array.length - 1 {
      let json = events->Array.getUnsafe(i)
      let context = json->Message.decode(Reventless.Message.contextSchema)
      let ctx = switch recordedAtOf(context.meta.time) {
      | Some(recordedAt) => {...sliceCtx, recordedAt}
      | None => sliceCtx
      }
      let sourceName = context.meta.service
      // Events arrive as `{id, meta, event}` envelopes (see Message.composeEventJson').
      // Per-mapping decoders work on the inner `event` payload (TAG + fields at
      // the top level), not the wrapper.
      let eventPayload = switch json->JSON.Decode.object {
      | Some(dict) => dict->Dict.get("event")->Option.getOr(json)
      | None => json
      }
      // Multiple mappings can share a sourceName; all matching dispatches run.
      let routed = Route.route(
        eventPayload,
        ~sourceName,
        ~sourceId=context.id,
        ~version=context.meta.schemaVersion,
        ctx,
      )
      // A tick's meta is made up as it fires, so a row it creates starts a flow.
      let source =
        sourceName == Reventless.Clock.name ? None : Some(Message.flowSourceOf(context.meta))
      for j in 0 to routed->Array.length - 1 {
        await apply(routed->Array.getUnsafe(j), ~capabilities, ~source)
      }
      reschedule(
        routed,
        ~setBy=context.meta.msgId,
        ~recordedAt=ctx.recordedAt->Option.getOr(Date.now()),
      )

      // A tick's envelope is addressed by its key.
      if sourceName == Reventless.Clock.name {
        schedules->AutomationSlice_Schedules.fired(~key=context.id)
      }
    }

  let rebuildSchedules = (events: array<JSON.t>) => {
    schedules->Dict.keysToArray->Array.forEach(key => schedules->Dict.delete(key))
    events->Array.forEach(json => {
      let context = json->Message.decode(Reventless.Message.contextSchema)
      let eventPayload = switch json->JSON.Decode.object {
      | Some(dict) => dict->Dict.get("event")->Option.getOr(json)
      | None => json
      }
      let recordedAt = recordedAtOf(context.meta.time)->Option.getOr(Date.now())
      Route.route(
        eventPayload,
        ~sourceName=context.meta.service,
        ~sourceId=context.id,
        ~version=context.meta.schemaVersion,
        {environment: "", platformName: "", pluginName: "", sliceName: Spec.name, recordedAt},
      )->reschedule(~setBy=context.meta.msgId, ~recordedAt)
    })
    scheduleChanges := []
  }

  // An item that stays open until a time, or one of an automation that works through a
  // view, keeps a ledger of its targets instead of one command's status.
  module type Rows = Reventless.AutomationSlice.WorksThrough
    with type item = Spec.todoItem
    and type command = Spec.command
  /** An open row's targets in flight, by target id. */
  let inFlightOf = (row: todoRow): dict<sentTo> =>
    row.inFlight->Option.getOr([])->Array.map(s => (s.target, s))->Dict.fromArray

  let isOpenItem = (row: todoRow) =>
    row.openUntil->Option.isSome || Automation.worksThrough->Option.isSome

  // The open rows a sweep is working on, so two sweeps at once never send for one.
  let sweeping: dict<bool> = Dict.make()

  let messageOf = exn =>
    exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")

  let closed = (row: todoRow): todoRow => {
    ...row,
    status: Completed,
    completedAt: now(),
    answered: ?None,
    inFlight: ?None,
  }

  /** The commands an open item wants sent, by target, or why none can be said. */
  let wanted = async (~key, ~item, ~now, ~readRows: option<readRows>): result<
    array<(string, Spec.command)>,
    string,
  > =>
    switch Automation.worksThrough {
    | None => Ok(Automation.process(key, item, ~now)->Option.mapOr([], c => [c]))
    | Some(module(W: Rows)) =>
      switch readRows {
      | None => Error(`this platform reads no rows of ${W.view}`)
      | Some(read) =>
        let where = W.rowsWhere->Array.map(((field, value)) => (field, value(item)))
        switch await read(~view=W.view, ~where) {
        | rows =>
          let decoded = rows->Array.filterMap(json =>
            switch json->Reventless.Util_Sury.fromJson(W.rowSchema) {
            | row => Some(row)
            | exception exn =>
              EffectLogger.logError(
                ~comp=`AutomationSlice(${Spec.name})`,
                `a row of ${W.view} could not be decoded and is left out: ${messageOf(exn)}`,
              )->Effect.runSync
              None
            }
          )
          Ok(W.processRows(key, item, decoded, ~now))
        | exception exn => Error(`the rows of ${W.view} could not be read: ${messageOf(exn)}`)
        }
      }
    }

  /** One open row at a sweep: closed when its time is over, else its commands to the
      targets not answered yet, each with the target it goes to. */
  let sweepOpenRow = async (~id, ~row: todoRow, ~readRows, ~currentTime): array<(
    Reventless.Message.commandJson,
    string,
  )> => {
    let comp = `AutomationSlice(${Spec.name})`
    let ids = row.source->Option.map(EffectLogger.idsOfSource)
    switch row.openUntil {
    | Some(until) if currentTime >= until =>
      todoItems->Dict.set(id, closed(row))
      []
    | _ =>
      switch await openRow(~id, row) {
      | Gone(field) =>
        EffectLogger.logInfo(
          ~comp,
          ~ids?,
          `${id}: its ${field} was erased; nothing to do`,
        )->Effect.runSync
        todoItems->Dict.set(id, closed(row))
        []
      | Unopened(errMsg) =>
        EffectLogger.logError(~comp, ~ids?, `failed to decode todoItem: ${errMsg}`)->Effect.runSync
        []
      | Open({key, item}) =>
        switch await wanted(~key, ~item, ~now=currentTime, ~readRows) {
        | Error(why) =>
          EffectLogger.logWarn(
            ~comp,
            ~ids?,
            `${id}: ${why}; it stays open and the next sweep tries again`,
          )->Effect.runSync
          []
        | Ok(wanted) =>
          let answered = row.answered->Option.getOr([])->Array.copy
          let inFlight = inFlightOf(row)
          let lastError = ref(row.lastError)
          let awaiting = (sent: option<sentTo>) =>
            switch sent->Option.flatMap(s => s.sentAt) {
            | Some(at) => currentTime -. Date.fromString(at)->Date.getTime < processingTimeoutMs
            | None => false
            }
          let seen: dict<bool> = Dict.make()
          let sends = []
          wanted->Array.forEach(((target, command)) =>
            if !(seen->Dict.has(target)) && !(answered->Array.includes(target)) {
              seen->Dict.set(target, true)
              let prior = inFlight->Dict.get(target)
              let tries = prior->Option.mapOr(0, s => s.tries)
              if awaiting(prior) {
                ()
              } else if tries >= Spec.maxRetries {
                let why = `${target} was sent its command ${tries->Int.toString} times without an answer, and is not sent again`
                answered->Array.push(target)
                inFlight->Dict.delete(target)
                lastError := Some(why)
                EffectLogger.logError(~comp, ~ids?, `${id}: ${why}`)->Effect.runSync
              } else {
                switch command->Reventless.Util_Sury.toJson(Spec.commandSchema) {
                | commandJson =>
                  inFlight->Dict.set(target, {target, sentAt: now(), tries: tries + 1})
                  sends->Array.push((
                    {Reventless.Message.id: target, meta: makeMeta(row), commandJson},
                    target,
                  ))
                | exception exn =>
                  let why = `the command for ${target} could not be encoded: ${messageOf(exn)}`
                  inFlight->Dict.set(target, {target, tries: tries + 1})
                  lastError := Some(why)
                  EffectLogger.logError(~comp, ~ids?, `${id}: ${why}`)->Effect.runSync
                }
              }
            }
          )
          // A target no longer wanted is waited on only while its command may still be answered.
          inFlight
          ->Dict.keysToArray
          ->Array.forEach(target =>
            if !(seen->Dict.has(target)) && !awaiting(inFlight->Dict.get(target)) {
              inFlight->Dict.delete(target)
            }
          )
          let updated = {
            ...row,
            answered,
            inFlight: inFlight->Dict.valuesToArray,
            lastError: ?lastError.contents,
          }
          // An item with no time is done once nothing is left to send or wait for.
          let done =
            row.openUntil->Option.isNone &&
            sends->Array.length == 0 &&
            inFlight->Dict.keysToArray->Array.length == 0
          todoItems->Dict.set(id, done ? closed(updated) : updated)
          sends
        }
      }
    }
  }

  /** An open row's target answered: accepted, or refused with `refusal`. */
  let answeredBy = (~id, ~target, ~refusal=?) =>
    switch todoItems->Dict.get(id) {
    | Some(row) if row.status == Pending =>
      let inFlight = inFlightOf(row)
      inFlight->Dict.delete(target)
      let answered = row.answered->Option.getOr([])
      todoItems->Dict.set(
        id,
        {
          ...row,
          inFlight: inFlight->Dict.valuesToArray,
          answered: answered->Array.includes(target) ? answered : answered->Array.concat([target]),
          lastError: ?(refusal->Option.orElse(row.lastError)),
        },
      )
    | _ => ()
    }

  /** Sending failed: each of these targets is due again at the next sweep. */
  let unsent = (~id, ~target) =>
    switch todoItems->Dict.get(id) {
    | Some(row) =>
      let inFlight = inFlightOf(row)
      inFlight
      ->Dict.get(target)
      ->Option.forEach(s => inFlight->Dict.set(target, {target, tries: s.tries}))
      todoItems->Dict.set(id, {...row, inFlight: inFlight->Dict.valuesToArray})
    | None => ()
    }

  let phase2 = async (
    publishJsons: ReventlessInfra.CommandTopic.publishJsons,
    ~publishJsonsAndWait: option<CommandTopic_Helpers.publishJsonsAndWait>=?,
    ~readRows: option<readRows>=?,
  ) => {
    let publishJsons = CommandSent.announcing(~comp=`AutomationSlice(${Spec.name})`, publishJsons)
    let publishJsonsAndWait =
      publishJsonsAndWait->Option.map(wait =>
        CommandSent.announcingAndWaiting(~comp=`AutomationSlice(${Spec.name})`, wait)
      )
    // The row each sent command belongs to, by the command's message id.
    let rowOfMsgId: dict<string> = Dict.make()
    let currentTime = await Clock.currentTimeMillis->Effect.runPromise
    // A `Failed` row at or past the ceiling is one an older build left stranded,
    // or one whose Spec lowered `maxRetries` under it. Either way it is abandoned
    // in fact, so say so rather than letting it sit in a status that promises a
    // retry no pass will make.
    let newlyAbandoned: array<string> = []
    // A command published but never answered leaves its row `Processing`. After
    // the timeout that counts as a failed attempt, so this pass sends it again
    // while the budget lasts.
    todoItems
    ->Dict.toArray
    ->Array.forEach(((id, row)) =>
      switch (row.status, row.processedAt->Option.map(t => Date.fromString(t)->Date.getTime)) {
      | (Processing, Some(processedAt)) if currentTime -. processedAt >= processingTimeoutMs =>
        let updated = row->afterFailedAttempt
        todoItems->Dict.set(id, updated)
        if updated.status == Abandoned {
          newlyAbandoned->Array.push(id)
        }
      | _ => ()
      }
    )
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
        (row.status == Pending && !isOpenItem(row)) ||
          (row.status == Failed && row.retryCount < Spec.maxRetries)
      )

    let commands = []

    for i in 0 to pending->Array.length - 1 {
      let (id, row) = pending->Array.getUnsafe(i)
      switch await openRow(~id, row) {
      | Gone(field) =>
        EffectLogger.logInfo(
          ~comp=`AutomationSlice(${Spec.name})`,
          ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
          `${id}: its ${field} was erased; nothing to do`,
        )->Effect.runSync
        todoItems->Dict.set(id, {...row, status: Completed, completedAt: now()})
      | Unopened(errMsg) =>
        EffectLogger.logError(
          ~comp=`AutomationSlice(${Spec.name})`,
          ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
          `failed to decode todoItem: ${errMsg}`,
        )->Effect.runSync
      | Open({key, item}) =>
        switch Automation.process(key, item, ~now=currentTime) {
        | Some((targetId, command)) =>
          todoItems->Dict.set(id, {...row, status: Processing, processedAt: now()})
          let commandJson = try command
          ->Reventless.Util_Sury.toJson(Spec.commandSchema)
          ->Some catch {
          | exn =>
            let errMsg =
              exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
            EffectLogger.logError(
              ~comp=`AutomationSlice(${Spec.name})`,
              ~ids=?row.source->Option.map(EffectLogger.idsOfSource),
              `failed to encode command: ${errMsg}`,
            )->Effect.runSync
            let updated = row->afterFailedAttempt
            todoItems->Dict.set(id, updated)
            if updated.status == Abandoned {
              newlyAbandoned->Array.push(id)
            }
            None
          }
          commandJson->Option.forEach(commandJson => {
            let msg: Reventless.Message.commandJson = {
              id: targetId,
              meta: makeMeta(row),
              commandJson,
            }
            rowOfMsgId->Dict.set(msg.meta.msgId, id)
            commands->Array.push(msg)
          })
        | None => () // Skip — process returned None
        }
      }
    }

    // Open items: each sends to the targets it has no answer from yet.
    let openOfMsgId: dict<(string, string)> = Dict.make()
    let openIds =
      todoItems
      ->Dict.toArray
      ->Array.filter(((id, row)) =>
        row.status == Pending && isOpenItem(row) && !(sweeping->Dict.has(id))
      )
      ->Array.map(((id, _)) => id)
    openIds->Array.forEach(id => sweeping->Dict.set(id, true))
    for i in 0 to openIds->Array.length - 1 {
      let id = openIds->Array.getUnsafe(i)
      switch todoItems->Dict.get(id) {
      | Some(row) =>
        let sends = try await sweepOpenRow(~id, ~row, ~readRows, ~currentTime) catch {
        | exn =>
          EffectLogger.logError(
            ~comp=`AutomationSlice(${Spec.name})`,
            `${id}: the open item could not be swept: ${messageOf(exn)}`,
          )->Effect.runSync
          []
        }
        sends->Array.forEach(((msg, target)) => {
          openOfMsgId->Dict.set(msg.meta.msgId, (id, target))
          commands->Array.push(msg)
        })
      | None => ()
      }
    }

    // A row `resolve` already completed while the target ran is left as it is.
    let recordOutcome = (outcome: CommandTopic_Helpers.commandOutcome) =>
      switch outcome {
      | Accepted({msgId}) =>
        openOfMsgId->Dict.get(msgId)->Option.forEach(((id, target)) => answeredBy(~id, ~target))
      | Rejected({msgId, errorCode, errorDetail}) if openOfMsgId->Dict.has(msgId) =>
        openOfMsgId
        ->Dict.get(msgId)
        ->Option.forEach(((id, target)) =>
          answeredBy(
            ~id,
            ~target,
            ~refusal=`${target}: ${CommandTopic_Helpers.describeRefusal(~errorCode, ~errorDetail)}`,
          )
        )
      | Rejected({msgId, errorCode, errorDetail, cause}) =>
        switch rowOfMsgId
        ->Dict.get(msgId)
        ->Option.flatMap(id => todoItems->Dict.get(id)->Option.map(row => (id, row))) {
        | Some((id, row)) if row.status == Processing =>
          let lastError = CommandTopic_Helpers.describeRefusal(~errorCode, ~errorDetail)
          let updated = row->afterRefusal(~cause, ~lastError)
          todoItems->Dict.set(id, updated)
          if updated.status == Abandoned {
            newlyAbandoned->Array.push(id)
          }
        | _ => ()
        }
      | Pending(_) => ()
      }

    if commands->Array.length > 0 {
      try switch publishJsonsAndWait {
      | Some(wait) => (await wait(commands))->Array.forEach(recordOutcome)
      | None => await publishJsons(commands)
      } catch {
      | exn =>
        let errMsg =
          exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
        EffectLogger.logError(
          ~comp=`AutomationSlice(${Spec.name})`,
          `failed to publish commands: ${errMsg}`,
        )->Effect.runSync
        // Mark items as Failed for retry
        pending->Array.forEach(((id, row)) => {
          switch todoItems->Dict.get(id) {
          | Some(current) if current.status == Processing =>
            let updated = row->afterFailedAttempt
            todoItems->Dict.set(id, updated)
            if updated.status == Abandoned {
              newlyAbandoned->Array.push(id)
            }
          | _ => ()
          }
        })
        openOfMsgId->Dict.valuesToArray->Array.forEach(((id, target)) => unsent(~id, ~target))
      }
    }
    openIds->Array.forEach(id => sweeping->Dict.delete(id))

    // Announced after the batch, so a publish failure above has already had its
    // say on which rows ran out of budget. A failure here cannot mark anything for
    // retry — the budget is what ran out — so the rows stay `Abandoned` regardless.
    let abandonmentCommands = []
    for i in 0 to newlyAbandoned->Array.length - 1 {
      let id = newlyAbandoned->Array.getUnsafe(i)
      switch todoItems->Dict.get(id) {
      | Some(row) =>
        switch await abandonmentCommand(~id, ~row) {
        | Some(command) => abandonmentCommands->Array.push(command)
        | None => ()
        }
      | None => ()
      }
    }
    if abandonmentCommands->Array.length > 0 {
      try await publishJsons(abandonmentCommands) catch {
      | exn =>
        let errMsg =
          exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
        EffectLogger.logError(
          ~comp=`AutomationSlice(${Spec.name})`,
          `failed to publish abandonment commands: ${errMsg}`,
        )->Effect.runSync
      }
    }
  }
}
