// Typed cold-start core for the DCB CommandTopic Lambda entry point.
//
// The "typed core, thin shell" split (docs/plans/done/minimize-lambda-entrypoint-mjs-shell.md).
// The `.mjs` shell owns the one boundary that is inherently untyped: reading
// `HANDLER_CONFIG` and dynamically `import()`-ing user Spec/Decision modules at
// cold start, whose types are unknowable here. Everything below is compiler-
// checked against the *real* framework signatures, so the invariants that used
// to live only in `.mjs` comments are now enforced by the build:
//
//   * decision-read scope derivation — re-deriving from annotations alone once
//     dropped inferred cross-partition reference reads and rejected every
//     reference-guarded command in prod. See
//     docs/analysis/dcb-runtime-scope-annotation-drift.md.
//   * storage `partitionTag` derivation + threading — dropping it collapsed the
//     composite fence and produced TransactionConflict bursts in prod. See
//     docs/plans/done/dcb-composite-fence-residual-burst-contention.md.
//   * the storage-ops calls take *labeled* args; the `.mjs` called them
//     positionally and relied on a comment to stay aligned with the compiled
//     signature. Here a signature change is a compile error, not a silent
//     runtime regression.

// A user StateChangeSlice spec module, dynamically imported and id-patched by the
// `.mjs` shell. Opaque here; only the fields the derivations read are projected
// out through typed getters — the single sanctioned coercion point for specs.
type specModule

@get external specName: specModule => string = "name"
@get external specModuleUrl: specModule => Nullable.t<string> = "moduleUrl"
@get external specCommandSchema: specModule => S.t<unknown> = "commandSchema"
@get external specConsumedEventSchema: specModule => S.t<unknown> = "consumedEventSchema"
@get external specEventSchema: specModule => S.t<unknown> = "eventSchema"

// The `pgConnection` object as it arrives in `HANDLER_CONFIG` — the
// `PgConnection.connectionConfig` fields plus `lockStrategy`. Present iff this
// DcbEventLog is Postgres-backed.
type pgConnectionJson
@get external pgLockStrategy: pgConnectionJson => Nullable.t<string> = "lockStrategy"
external asConnectionConfig: pgConnectionJson => PgConnection.connectionConfig = "%identity"

// The decision-read scope + storage partition for one consistency boundary,
// derived exactly the way the deploy-time `Dcb_Builder` does (both call the same
// `Reventless.DcbTag` functions — the single source of truth), so the runtime
// query can't diverge from the storage/GSI scope.
type derivedScope = {
  crossPartitionTagKeys: array<string>,
  /** Slices reading another slice's events by their own key, across partitions. */
  crossPartitionPairs: array<Reventless.DcbScopeInference.pair>,
  tagKeysByEventType: dict<array<string>>,
  /** `None` only for a Lambda hosting no StateChangeSlices, which never appends. */
  partitionTag?: Reventless.DcbTag.derivedPartitionTag,
  /** Slice name -> its partition: the handler's entity id and each command's envelope id. */
  partitionTagBySlice: dict<Reventless.DcbTag.derivedPartitionTag>,
}

let deriveScope = (specs: array<specModule>): derivedScope =>
  switch specs {
  | [] => {
      crossPartitionTagKeys: [],
      crossPartitionPairs: [],
      tagKeysByEventType: Dict.make(),
      partitionTagBySlice: Dict.make(),
    }
  | _ =>
    let slices = specs->Array.map(s => {
      Reventless.DcbTag.name: specName(s),
      commandSchema: specCommandSchema(s),
      consumedEventSchema: specConsumedEventSchema(s),
      eventSchema: specEventSchema(s),
      moduleUrl: ?(specModuleUrl(s)->Nullable.toOption),
    })
    let scope = Reventless.DcbTag.deriveEffectiveScope(slices)
    // Deploy derives this from the same slice list, so on the same code it cannot
    // fail here. It can when the framework in the Lambda layer differs from the
    // one deploy used — and then carrying on would file events under the wrong
    // keys. Refuse to start instead, saying why before the rejection can be lost.
    // Rethrown as the original JS error, so each invocation reports its message.
    let boundary = try Reventless.DcbTag.deriveBoundaryPartition(slices) catch {
    | JsExn(err) =>
      ReventlessCore.EffectLogger.logError(
        ~comp="DcbCommandTopicRuntime",
        `refusing to start: ${err->JsExn.message->Option.getOr("unknown error")}`,
      )->Effect.runSync
      JsExn.throw(err)
    }
    let partitionTagBySlice = Dict.make()
    slices->Array.forEach(s =>
      boundary
      ->Reventless.DcbTag.slicePartitionTag(s.name)
      ->Option.forEach(tag => partitionTagBySlice->Dict.set(s.name, tag))
    )
    {
      crossPartitionTagKeys: scope.crossPartitionTagKeys,
      crossPartitionPairs: scope.crossPartitionPairs,
      tagKeysByEventType: scope.tagKeysByEventType,
      partitionTag: boundary.partitionTag,
      partitionTagBySlice,
    }
  }

// The command TAG names this slice handles — used by the shell to build its
// `handlersByType` routing map.
let commandTypeNames = (spec: specModule): array<string> =>
  Reventless.DcbTag.extractVariantNames(specCommandSchema(spec))

// DynamoDB storage ops for the shared DcbEventLog, threading the derived scope.
// Mirrors `DcbEventLogStorage_DynamoDb.res`'s deploy-time wiring minus the
// Pulumi.Output layer (the table name is already resolved at runtime).
let makeDynamoStorageOps = (
  ~tableName: string,
  scope: derivedScope,
): ReventlessCore.DcbEventLog_Adapter.operations => {
  let table: Util_DynamoDb_Runtime.resolvedTable = {
    id: "",
    name: tableName,
    arn: "",
    hashKey: "id",
  }
  let pairFenceTypes = scope.crossPartitionPairs->Reventless.DcbScopeInference.pairFenceTypes
  {
    ReventlessCore.DcbEventLog_Adapter.read: DcbEventLogStorage_DynamoDb_Runtime.read(
      table,
      ~crossPartitionTagKeys=scope.crossPartitionTagKeys,
    ),
    append: DcbEventLogStorage_DynamoDb_Runtime.append(
      table,
      ~partitionTag=?scope.partitionTag,
      ~crossPartitionTagKeys=scope.crossPartitionTagKeys,
      ~pairFenceTypes,
    ),
    readStream: DcbEventLogStorage_DynamoDb_Runtime.readStream(
      table,
      ~crossPartitionTagKeys=scope.crossPartitionTagKeys,
    ),
    readFences: DcbEventLogStorage_DynamoDb_Runtime.readFences(table, ~pairFenceTypes),
  }
}

// Postgres storage ops. `logName` is the `dcbEventLogTableName` (Postgres
// evaluates the DCB query atomically, so scope/GSI routing doesn't apply).
let makePostgresStorageOps = (
  ~pgConnection: pgConnectionJson,
  ~logName: string,
): ReventlessCore.DcbEventLog_Adapter.operations => {
  let lockStrategy =
    pgConnection
    ->pgLockStrategy
    ->Nullable.toOption
    ->Option.flatMap(ReventlessPostgres.DcbEventLogStorage_Postgres_Ops.lockStrategyOfName)
    ->Option.getOr(AdvisoryLocks)
  DcbEventLogStorage_Postgres_Runtime.opsFor(
    pgConnection->asConnectionConfig,
    ~logName,
    ~lockStrategy,
  )
}

// Storage-backend selection: Postgres when `pgConnection` is present, else
// DynamoDB. One entry point for the shell.
let makeStorageOps = (
  ~tableName: string,
  ~pgConnection: option<pgConnectionJson>,
  scope: derivedScope,
): ReventlessCore.DcbEventLog_Adapter.operations =>
  switch pgConnection {
  | Some(pg) => makePostgresStorageOps(~pgConnection=pg, ~logName=tableName)
  | None => makeDynamoStorageOps(~tableName, scope)
  }

// ── Tier 2.5: typed slice-handler wiring ────────────────────────────────────
// The shell previously invoked the compiled `StateChangeSlice_Callback.Make`
// functor and its `handleCommands` result POSITIONALLY — the exact call the
// line-146 comment flagged, and the 2026-06-21 incident's regression class
// (a labelled arg added before the positional ones shifts `stream` to
// undefined, crashing inside `Stream.mapEffect`). Moving the functor call, the
// JSON→command decode, and the `handleCommands` invocation here makes all three
// compiler-checked. The loaded Spec/Decision modules enter opaque (a clean
// pass-through to the functor — not poked at); `dcbEventLog` enters as a
// boundary-typed parameter (the shell still builds it).

// The loaded slice's `command` type — opaque; flows from the decode straight
// into `handleCommands`, so decode and consume share one abstract type.
type command
type decisionModule

@get external specCommandSchemaTyped: specModule => S.t<command> = "commandSchema"

// `StateChangeSlice_Callback.Make(Spec)(Decision)` — curried in compiled form.
type sliceCallback = {
  handleCommands: (
    ~tagKeysByEventType: dict<array<string>>=?,
    ~crossPartitionTagKeys: array<string>=?,
    ~crossPartitionPairs: array<Reventless.DcbScopeInference.pair>=?,
    ~partitionTag: Reventless.DcbTag.derivedPartitionTag=?,
    ReventlessInfra.DcbEventLog.operations,
    Stream.t<
      ReventlessInfra.CommandTopic.topicItem<
        ReventlessCore.Message.command'<Reventless.Id.String.t, command>,
      >,
      string,
      unit,
    >,
  ) => Effect.t<array<result<string, string>>, string, unit>,
}
@module(
  "@reventlessdev/reventless-core/src/components/StateChangeSlice/StateChangeSlice_Callback.res.mjs"
)
external makeSliceCallback: specModule => decisionModule => sliceCallback = "Make"

// Builds the per-slice JSON-command handler: decode each topic item's JSON
// command against the slice's schema (dropping undecodable ones), then dispatch
// the decoded stream through the slice callback. Returns the same
// `Stream.t<topicItem<JSON>> => Effect` the shell's routing map keys on.
let buildSliceHandler = (
  spec: specModule,
  decision: decisionModule,
  scope: derivedScope,
  dcbEventLog: ReventlessInfra.DcbEventLog.operations,
) => {
  let callback = makeSliceCallback(spec)(decision)
  let commandSchema = spec->specCommandSchemaTyped
  (jsonStream: Stream.t<ReventlessInfra.CommandTopic.topicItem<JSON.t>, string, unit>): Effect.t<
    array<result<string, string>>,
    string,
    unit,
  > => {
    // Commands that do not fit this code, refused beside the ones it handles.
    let refused = []
    let decodedStream =
      jsonStream
      ->Stream.mapEffect(topicItem =>
        Effect.sync(() =>
          switch ReventlessCore.Message.decodeCommand'(
            topicItem.command,
            Reventless.Id.String.schema,
            commandSchema,
          ) {
          | decoded =>
            Some({ReventlessInfra.CommandTopic.command: decoded, reference: topicItem.reference})
          | exception ReventlessCore.Message.UnfitCommand({commandType, reason, byRule}) =>
            let detail = ReventlessCore.Message.unfitMessage(~commandType, ~reason)
            Console.error(`StateChangeSlice(${specName(spec)}): refused: ${detail}`)
            refused->Array.push(
              ReventlessCore.CommandTopic_Helpers.refuseUnfit(
                ~component=specName(spec),
                topicItem.command,
                ~reference=topicItem.reference,
                ~detail,
                ~byRule,
              ),
            )
            None
          | exception _ => None
          }
        )
      )
      ->Stream.flatMap(opt =>
        switch opt {
        | Some(item) => Stream.fromIterable([item])
        | None => Stream.empty
        }
      )
    callback.handleCommands(
      ~tagKeysByEventType=scope.tagKeysByEventType,
      ~crossPartitionTagKeys=scope.crossPartitionTagKeys,
      ~crossPartitionPairs=scope.crossPartitionPairs,
      ~partitionTag=?scope.partitionTagBySlice->Dict.get(specName(spec)),
      dcbEventLog,
      decodedStream,
    )->Effect.map(results => results->Array.concat(refused))
  }
}

// ── Inbound translation receiver wiring (Route 0) ───────────────────────────
// Every inbound mutation's resolver invokes this Lambda with a `doorInvocation`.
// The functor call lives here to be compiler-checked, as in `buildSliceHandler`.

// The dynamically-imported Translation module — opaque; a clean pass-through to
// the functor (only `translate` is read, inside the compiled callback).
type translationModule

type inboundCallback = {
  receive: (
    ReventlessInfra.CommandTopic.publishJsons,
    JSON.t,
    ~capabilities: Reventless.Capabilities.t,
    ~publishJsonsAndWait: ReventlessInfra.CommandTopic.publishJsonsAndWait=?,
    ~caller: Reventless.Identity.t=?,
    ~door: ReventlessInfra.InboundTranslationSlice.door=?,
  ) => promise<ReventlessInfra.InboundTranslationSlice.receiveResult>,
  refuse: (
    ~body: string,
    ~errorCode: string,
    string,
  ) => ReventlessInfra.InboundTranslationSlice.receiveResult,
  webhook?: ReventlessCore.InboundTranslationSlice_Webhook.route,
  auditLog: dict<ReventlessCore.InboundTranslationSlice_Callback.auditRow>,
}
@module(
  "@reventlessdev/reventless-core/src/components/InboundTranslationSlice/InboundTranslationSlice_Callback.res.mjs"
)
external makeInboundCallback: specModule => translationModule => inboundCallback = "Make"

// The request's audit row to its table, when one was threaded. A failed write is
// logged, not raised: the commands are published. Without a table the row is taken
// and dropped, so a warm function does not keep one per request.
let persistAudit = async (
  callback: inboundCallback,
  auditQueryDbOps: option<ReventlessCore.QueryDb_Adapter.operations>,
  result: ReventlessInfra.InboundTranslationSlice.receiveResult,
) => {
  let id = result->ReventlessCore.InboundTranslationSlice_Callback.requestIdOf
  let row = callback.auditLog->ReventlessCore.InboundTranslationSlice_Callback.takeAuditRow(id)
  switch auditQueryDbOps {
  | Some(ops) =>
    switch row {
    | Some(row) =>
      let json =
        row->Reventless.Util_Sury.toJson(
          ReventlessCore.InboundTranslationSlice_Callback.auditRowSchema,
        )
      // `save` resolves `Error(_)` rather than throwing, so its result is read.
      try {
        switch await ops.save(id, json, ReventlessCore.QueryDb.Overwrite, None) {
        | Ok() => ()
        | Error(err) =>
          ReventlessCore.EffectLogger.logError(
            ~comp="InboundTranslationSlice.audit",
            `failed to persist audit row ${id}: ${err->ReventlessCore.QueryDb.storageErrorToString}`,
          )->Effect.runSync
        }
      } catch {
      | exn =>
        let detail =
          exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown error")
        ReventlessCore.EffectLogger.logError(
          ~comp="InboundTranslationSlice.audit",
          `failed to persist audit row ${id}: ${detail}`,
        )->Effect.runSync
      }
    | None => ()
    }
  | None => ()
  }
}

// Builds the inbound receive handler: `receive` for the resolver's caller, then
// the request's audit row. Answers the `commandOutcome` JSON the AppSync
// direct-invocation route answers with.
let buildInboundReceiver = (
  spec: specModule,
  translation: translationModule,
  ~publishJsons: ReventlessInfra.CommandTopic.publishJsons,
  ~auditQueryDbOps: option<ReventlessCore.QueryDb_Adapter.operations>,
  // Absent in async mode, where the target answers nothing inline.
  ~publishJsonsAndWait: option<ReventlessInfra.CommandTopic.publishJsonsAndWait>,
) => {
  let callback = makeInboundCallback(spec)(translation)
  async (args: JSON.t, identity: Nullable.t<Reventless.Identity.t>): JSON.t => {
    // What a door is handed here: see `DoorCapabilities`. A slice declaring any
    // other need is refused at deploy.
    let result = await callback.receive(
      publishJsons,
      args,
      ~capabilities=DoorCapabilities.capabilities(),
      ~publishJsonsAndWait?,
      ~caller=ReventlessCore.InboundTranslationSlice_Callback.doorCaller(identity),
    )
    await persistAudit(callback, auditQueryDbOps, result)
    result
    ->ReventlessCore.InboundTranslationSlice_Callback.receiveResultToOutcome
    // `CommandTopic_Helpers`, not `CommandTopic`, which imports `@pulumi/pulumi`.
    ->ReventlessCore.CommandTopic_Helpers.commandOutcomeToJson
  }
}

// The slice's webhook door, when its spec declares an endpoint: both operations
// persist the audit row they write.
let buildWebhookSlice = (
  spec: specModule,
  translation: translationModule,
  ~publishJsons: ReventlessInfra.CommandTopic.publishJsons,
  ~auditQueryDbOps: option<ReventlessCore.QueryDb_Adapter.operations>,
  ~publishJsonsAndWait: option<ReventlessInfra.CommandTopic.publishJsonsAndWait>,
): Nullable.t<ReventlessCore.InboundTranslationSlice_Webhook.slice> => {
  let callback = makeInboundCallback(spec)(translation)
  let persisted = async result => {
    await persistAudit(callback, auditQueryDbOps, result)
    result
  }
  callback.webhook
  ->Option.map((route): ReventlessCore.InboundTranslationSlice_Webhook.slice => {
    route,
    receive: async (input, ~caller) =>
      await persisted(
        await callback.receive(
          publishJsons,
          input,
          ~capabilities=DoorCapabilities.capabilities(),
          ~publishJsonsAndWait?,
          ~caller,
          ~door=Webhook,
        ),
      ),
    refuse: async (~body, ~errorCode, error) =>
      await persisted(callback.refuse(~body, ~errorCode, error)),
  })
  ->Nullable.fromOption
}

/** Serve a Function URL request on the plugin's webhook slices. Answers the
    response shape a Function URL expects. */
let serveWebhook = async (
  slices: array<ReventlessCore.InboundTranslationSlice_Webhook.slice>,
  request: ReventlessCore.InboundTranslationSlice_Webhook.request,
): JSON.t => {
  let {status, body} = await ReventlessCore.InboundTranslationSlice_Webhook.dispatch(
    slices,
    request,
  )
  Dict.fromArray([
    ("statusCode", JSON.Encode.int(status)),
    (
      "headers",
      Dict.fromArray([
        ("content-type", JSON.Encode.string("application/json")),
      ])->JSON.Encode.object,
    ),
    ("body", JSON.Encode.string(body)),
  ])->JSON.Encode.object
}
