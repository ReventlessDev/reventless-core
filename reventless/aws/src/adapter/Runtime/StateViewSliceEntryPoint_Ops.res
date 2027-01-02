// Typed cold-start core for the StateViewSlice Lambda entry point.
//
// The "typed core, thin shell" split (docs/plans/done/minimize-lambda-entrypoint-mjs-shell.md):
// StateViewSliceEntryPoint.mjs keeps only the inherently-untyped seam — the
// dynamic `import()` of spec/projection modules named in HANDLER_CONFIG and the
// reads of their exports. HANDLER_CONFIG parsing (including the compact-v2
// expansion), the QueryDb operation assembly, and the whole projection stream
// pipeline (envelope decode → sury event parse → project → handleAction) live
// here, fully type-checked; the QueryDb backend branch is shared with the
// ReadModel entry point in ProjectionEntryPoint_Ops and the routed dispatch
// boundary lives in StreamRoutedEntryPoint_Ops.

type handlerEntry = {
  specModule: string,
  projectionModule: string,
  queryDbTableName: string,
  sourceUrn: string,
  // B3.3: per-slice AppSync Events channel root (list field name). Present only
  // for subscription-enabled (Stream) Postgres view slices.
  stateTopicName?: string,
  pgConnection?: PgConnection.connectionConfig,
}

// The builder writes `pgConnection` via PgConnection.connectionConfigToJson, so
// the parsed object IS the record shape — cast at the documented JSON contract
// (the AggregateEntryPoint_Ops.asConnectionConfig pattern).
external asPgConnection: JSON.t => PgConnection.connectionConfig = "%identity"

let strOf = (obj: dict<JSON.t>, key: string): option<string> =>
  obj->Dict.get(key)->Option.flatMap(JSON.Decode.string)

let pgConnectionOf = (obj: dict<JSON.t>): option<PgConnection.connectionConfig> =>
  obj
  ->Dict.get("pgConnection")
  ->Option.filter(j => j != JSON.Null)
  ->Option.map(asPgConnection)

// HANDLER_CONFIG is emitted compact (StateViewSliceRuntime_Builder_Single) to
// stay under AWS Lambda's 4KB env-var limit: a shared module-path `base`, a
// shared `sourceUrn`, and a shared `pgConnection` are hoisted out (all of a
// plugin's slices follow the platform backend toggle), and per-handler keys are
// shortened to s/p/q/u/t. Expand back to the full handlerEntry shape. Legacy
// full-key entries pass through with their own per-entry fields.
let parseHandlerConfig = (rawJson: string): array<handlerEntry> =>
  rawJson == ""
    ? []
    : {
        let obj =
          rawJson
          ->JSON.parseOrThrow
          ->JSON.Decode.object
          ->Option.getOr(Dict.make())
        let base = obj->strOf("base")->Option.getOr("")
        let sharedUrn = obj->strOf("sourceUrn")->Option.getOr("")
        let sharedPgConnection = obj->pgConnectionOf
        obj
        ->Dict.get("handlers")
        ->Option.flatMap(JSON.Decode.array)
        ->Option.getOr([])
        ->Array.filterMap(item =>
          item
          ->JSON.Decode.object
          ->Option.map(h =>
            switch h->strOf("specModule") {
            | Some(specModule) => {
                specModule,
                projectionModule: h->strOf("projectionModule")->Option.getOr(""),
                queryDbTableName: h->strOf("queryDbTableName")->Option.getOr(""),
                sourceUrn: h->strOf("sourceUrn")->Option.getOr(""),
                stateTopicName: ?(h->strOf("stateTopicName")),
                pgConnection: ?(h->pgConnectionOf),
              }
            | None => {
                specModule: base ++ h->strOf("s")->Option.getOr(""),
                projectionModule: base ++ h->strOf("p")->Option.getOr(""),
                queryDbTableName: h->strOf("q")->Option.getOr(""),
                sourceUrn: h->strOf("u")->Option.getOr(sharedUrn),
                stateTopicName: ?(h->strOf("t")),
                pgConnection: ?sharedPgConnection,
              }
            }
          )
        )
      }

// ── Projection stream pipeline ──────────────────────────────────────────────

// Events arrive as `{id, meta, recordedAt, event}` envelopes
// (Util_DynamoDbStream_Runtime.buildJsonEvent' / PgChangeFeedRelay). Surface
// `meta` + `recordedAt` to the projection as the `consumed` envelope;
// `recordedAt` defaults to "" if a producer omitted it. `meta` is already
// schema-shaped JSON written by the producer — cast at the documented contract
// (absent maps to undefined, exactly what the former JS passed through).
external asMeta: option<JSON.t> => Reventless.Message.meta = "%identity"

type envelope<'event> = {
  event: JSON.t,
  meta: Reventless.Message.meta,
  recordedAt: string,
  // The producer time, read off the JSON rather than through `asMeta` — that
  // cast admits `undefined`, so `meta.time` throws on an envelope without one.
  // "" where the producer wrote none, which appends no trail entry.
  producerTime: string,
}

let decodeEnvelope = (json: JSON.t): envelope<'event> => {
  let fields = json->JSON.Decode.object
  {
    event: switch fields->Option.flatMap(f => f->Dict.get("event")) {
    | Some(JSON.Null) | None => json
    | Some(event) => event
    },
    meta: fields->Option.flatMap(f => f->Dict.get("meta"))->asMeta,
    recordedAt: fields
    ->Option.flatMap(f => f->Dict.get("recordedAt"))
    ->Option.flatMap(JSON.Decode.string)
    ->Option.getOr(""),
    producerTime: fields
    ->Option.flatMap(f => f->Dict.get("meta"))
    ->Option.flatMap(JSON.Decode.object)
    ->Option.flatMap(m => m->Dict.get("time"))
    ->Option.flatMap(JSON.Decode.string)
    ->Option.getOr(""),
  }
}

let exnMessage = StreamRoutedEntryPoint_Ops.exnMessage

// The event an envelope carries, as the source of the rows its actions change.
// Read off the JSON, like `producerTime`: an envelope without a meta yields none.
let sourcesOf = (json: JSON.t): array<ReventlessCore.Projection.changeSource> => {
  let fields = json->JSON.Decode.object->Option.getOr(Dict.make())
  let meta = fields->Dict.get("meta")->Option.flatMap(JSON.Decode.object)
  let string = (d, k) => d->Option.flatMap(d => d->Dict.get(k))->Option.flatMap(JSON.Decode.string)
  switch string(meta, "msgId") {
  | Some(msgId) =>
    let (entityId, entityType) = ReventlessCore.ViewChange.entityOfEnvelope(fields)
    [{msgId, correlationId: ?string(meta, "correlationId"), ?entityId, ?entityType}]
  | None => []
  }
}

// The typed core of buildJsonEventsHandler: decode each envelope, parse the
// event against the slice's consumed-event schema, project, and run every
// resulting action against the view table. A decode failure logs and yields no
// actions (the batch continues — at-least-once delivery would otherwise wedge
// the whole source on one malformed record).
// A state of a spec module that exports no schema, which is written as it is.
external asStored: 'state => JSON.t = "%identity"

let makeJsonEventsHandler = (
  ~sliceName: string,
  ~eventSchema: S.t<'event>,
  ~project: Reventless.StateViewSlice.consumed<'event> => array<
    Reventless.Projection.action<string, 'state>,
  >,
  ~queryDbOps: ReventlessCore.QueryDb_Adapter.operations,
  ~subIdConfig: option<Reventless.ReadModel.subIdConfig<'state>>,
  ~stateSchema: option<S.t<'state>>,
): ReventlessCore.EventCollector.jsonEventsHandler => {
  let typedOps =
    queryDbOps->ProjectionEntryPoint_Ops.withStateCodec(
      ~comp=`StateViewSlice(${sliceName})`,
      ~stateSchema,
    )
  // Each row the events change is logged.
  let onChange = ReventlessCore.ViewChange.reporter(
    ~comp=sliceName,
    ~view=sliceName,
    ~stateToJson=state =>
      switch stateSchema {
      | Some(schema) =>
        Reventless.Semantic.readingRecorded(() => state->Reventless.Util_Sury.toJson(schema))
      | None => state->asStored
      },
  )
  let lookup = eventSchema->S.castToUnknown->Reventless.DcbDecode.buildVariantLookup
  let decoder =
    eventSchema->Reventless.DcbDecode.makeDecoder(~versions=Reventless.EventVersions.current)
  // The log's stream carries every event type of the plugin: `None` for one this view
  // does not consume. A schema that is no variant consumes whatever parses.
  let decode = (event: JSON.t, ~source, ~version): option<'event> => {
    let eventType = event->Reventless.Message.variantNameOfJson
    switch lookup->Dict.get(eventType) {
    | None if lookup->Dict.keysToArray != [] => None
    // Consumed by its name alone, whatever details it was stored with.
    | Some(PayloadLess) => decoder.read(~eventType, ~data=Dict.make(), ~version, ~source)
    | None | Some(WithFields) =>
      Some(
        event->Reventless.Message.decodeEvent(
          eventSchema,
          ~versions=Reventless.EventVersions.current,
          ~source,
          ~version,
        ),
      )
    }
  }
  stream =>
    stream
    ->Stream.mapEffect(json =>
      Effect.sync(() =>
        try {
          let {event, meta, recordedAt, producerTime} = decodeEnvelope(json)
          // Through the plugin's versions; one newer than this code is thrown on, so the
          // delivery is tried again rather than dropped.
          let service =
            json
            ->JSON.Decode.object
            ->Option.flatMap(f => f->Dict.get("meta"))
            ->Option.flatMap(JSON.Decode.object)
            ->Option.flatMap(m => m->Dict.get("service"))
            ->Option.flatMap(JSON.Decode.string)
            ->Option.getOr("")
          let actions =
            event
            ->decode(
              ~source=Reventless.EventVersions.sourceOf(service),
              ~version=json->Reventless.Message.envelopeVersion,
            )
            ->Option.mapOr([], event => project({event, meta, recordedAt}))
          // The trail is appended here, with this envelope's own time, which the
          // apply below no longer has.
          let sources = sourcesOf(json)
          let actions = switch stateSchema {
          | Some(schema) if producerTime !== "" =>
            actions->Array.map(ReventlessCore.Projection.rewriteAction(_, ~at=producerTime, schema))
          | _ => actions
          }
          actions->Array.map(action => (action, sources))
        } catch {
        | Reventless.Message.NewerEvent(_) as newer => throw(newer)
        | Reventless.Message.UnreadableEvent({eventType, reason}) =>
          StreamRoutedEntryPoint_Ops.logError(
            "failed to decode event",
            {
              comp: `StateViewSlice(${sliceName})`,
              detail: Reventless.Message.unreadableMessage(~eventType, ~reason),
            },
          )
          []
        | exn =>
          StreamRoutedEntryPoint_Ops.logError(
            "failed to decode event",
            {comp: "StateViewSliceRuntime", detail: exnMessage(exn)},
          )
          []
        }
      )
    )
    ->Stream.flatMap(actions => Stream.fromIterable(actions))
    ->Stream.runForEach(((action, sources)) =>
      // Thread the slice's `subIdConfig` (generated from `@subId`) so
      // sub-id-dependent actions like `UpdateMultiState` can resolve the sort
      // key. Dropping it here made every such action hit the
      // `MissingSubIdConfig` guard and silently write nothing, while the
      // test-harness callback path (which threads it) stayed green. `None` for
      // slices without an `@subId` is correct — those never emit sub-id
      // actions. `~comp` is the slice's spec name — attribution for
      // Projection.handleAction's debug-lazy action log.
      Effect.promise(() =>
        ReventlessCore.Projection.handleAction(
          ~comp=sliceName,
          ~sources,
          ~onChange,
          action,
          typedOps,
          subIdConfig,
        )
      )->Effect.map(_ => ())
    )
}

// ── Handler assembly (called by the shell per HANDLER_CONFIG entry) ─────────
// `sliceModules` types the shell's reads off the two dynamically imported
// modules: the spec module exports `name` / `consumedEventSchema` / `config` /
// `subIdConfig`; the `project` function lives in the sibling projection module
// (`<Name>_Projection.res`).

type sliceModules<'event, 'state> = {
  name: string,
  consumedEventSchema: S.t<'event>,
  project: Reventless.StateViewSlice.consumed<'event> => array<
    Reventless.Projection.action<string, 'state>,
  >,
  config?: ProjectionEntryPoint_Ops.specConfig,
  subIdConfig?: Reventless.ReadModel.subIdConfig<'state>,
  // Absent on a module that predates it.
  stateSchema?: S.t<'state>,
}

let makeRegisteredHandler = (
  entry: handlerEntry,
  modules: sliceModules<'event, 'state>,
): StreamRoutedEntryPoint_Ops.registeredHandler => {
  let stateSchema = modules.stateSchema->Option.map(S.castToUnknown)
  let queryDbOps =
    ProjectionEntryPoint_Ops.makeQueryDbOps(
      ~queryDbTableName=entry.queryDbTableName,
      ~pgConnection=entry.pgConnection,
      ~stateTopicName=entry.stateTopicName,
      ~indexes=ProjectionEntryPoint_Ops.indexesOf(modules.config),
      ~subIdField=ProjectionEntryPoint_Ops.subIdFieldOf(modules.subIdConfig),
      ~stateSchema,
    )
    ->ProjectionEntryPoint_Ops.withUnionMemberTypes(~stateSchema)
    ->ProjectionEntryPoint_Ops.withDisplayName(~stateSchema)
  {
    handler: StreamRoutedEntryPoint_Ops.toStreamHandler(
      makeJsonEventsHandler(
        ~sliceName=modules.name,
        ~eventSchema=modules.consumedEventSchema,
        ~project=modules.project,
        ~queryDbOps,
        ~subIdConfig=modules.subIdConfig,
        ~stateSchema=modules.stateSchema,
      ),
    ),
    // Matches the `StateViewSlice(<name>)` shape the rest of the framework
    // logs under.
    comp: `StateViewSlice(${modules.name})`,
  }
}
