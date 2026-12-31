// Typed cold-start core for the AutomationSlice / OutboundTranslationSlice
// Lambda entry point.
//
// The "typed core, thin shell" split (docs/plans/done/minimize-lambda-entrypoint-mjs-shell.md):
// AutomationSliceEntryPoint.mjs keeps only the inherently-untyped seam — the
// dynamic `import()` of the spec + body modules named in HANDLER_CONFIG and
// the curried callback-functor applications consuming them
// (AutomationSlice_Callback.Make(Spec)(Automation) /
// OutboundTranslationSlice_Callback.Make(Spec)(Translation)). HANDLER_CONFIG
// parsing, the two phase-1/phase-2 pipelines, the TODO-list QueryDb sync, and
// handler registration live here, fully type-checked; the routed dispatch
// boundary is shared with the ReadModel / StateViewSlice entry points in
// StreamRoutedEntryPoint_Ops.
//
// This conversion also REPAIRS the wiring: the former `.mjs` predated the
// mixed-source callback rework — it applied the (now curried) functor to the
// spec module alone, read `todoItems.contents` (no longer a ref), and passed
// schema-decoded events to `phase1` (the automation callback now takes raw
// envelope JSONs plus a context). Any event through that Lambda threw at
// `callback.phase1`. The `bodyModule` and `context` HANDLER_CONFIG fields
// exist for this wiring (AutomationSliceRuntime_Builder_Single).

type handlerEntry = {
  specModule: string,
  bodyModule: string,
  callbackType: string,
  queryDbTableName: string,
  dcbQueueUrl: string,
  /** Whether `dcbQueueUrl` is a FIFO queue. Absent in a config written before
      the flavor travelled with the URL, where `false` — a standard queue — is
      what these command topics actually are. */
  commandQueueIsFifo?: bool,
  sourceUrn: string,
  context?: Reventless.AutomationSlice.context,
  /** The slice's schedules store; absent for a slice that maps no `Clock`. */
  schedulesTableName?: string,
  /** The plugin's DCB command Lambda, invoked to hear each command's outcome. Only
      for a slice sending to the DCB topic, and only where the deploy found it. */
  commandFunction?: string,
  /** The table of the view the automation works through, and the index each field
      it matches rows on is read by. */
  rowsTable?: string,
  rowsIndexes?: dict<string>,
}

let strOf = (obj: dict<JSON.t>, key: string): option<string> =>
  obj->Dict.get(key)->Option.flatMap(JSON.Decode.string)

let decodeIndexes = (json: JSON.t): option<dict<string>> =>
  json
  ->JSON.Decode.object
  ->Option.map(d =>
    d
    ->Dict.toArray
    ->Array.filterMap(((k, v)) => v->JSON.Decode.string->Option.map(i => (k, i)))
    ->Dict.fromArray
  )

let decodeContext = (json: JSON.t): option<Reventless.AutomationSlice.context> =>
  json
  ->JSON.Decode.object
  ->Option.map(c => {
    Reventless.AutomationSlice.environment: c->strOf("environment")->Option.getOr("unknown"),
    platformName: c->strOf("platformName")->Option.getOr("unknown"),
    pluginName: c->strOf("pluginName")->Option.getOr("unknown"),
    sliceName: c->strOf("sliceName")->Option.getOr("unknown"),
  })

let decodeEntry = (json: JSON.t): option<handlerEntry> =>
  json
  ->JSON.Decode.object
  ->Option.map(h => {
    specModule: h->strOf("specModule")->Option.getOr(""),
    bodyModule: h->strOf("bodyModule")->Option.getOr(""),
    callbackType: h->strOf("callbackType")->Option.getOr("automation"),
    queryDbTableName: h->strOf("queryDbTableName")->Option.getOr(""),
    dcbQueueUrl: h->strOf("dcbQueueUrl")->Option.getOr(""),
    commandQueueIsFifo: ?(h->Dict.get("commandQueueIsFifo")->Option.flatMap(JSON.Decode.bool)),
    sourceUrn: h->strOf("sourceUrn")->Option.getOr(""),
    context: ?(h->Dict.get("context")->Option.flatMap(decodeContext)),
    schedulesTableName: ?(h->strOf("schedulesTableName")),
    commandFunction: ?(h->strOf("commandFunction")),
    rowsTable: ?(h->strOf("rowsTable")),
    rowsIndexes: ?(h->Dict.get("rowsIndexes")->Option.flatMap(decodeIndexes)),
  })

// A compact entry names its slice and carries only what the deploy resolved;
// the module paths and context live in the archive registry, keyed by the same
// name (AutomationSliceRuntime_Builder_Single). Shared `queueUrl` /
// `commandQueueIsFifo` / `urns` are hoisted out of the per-entry keys, since a
// slice publishing to the DCB fallback and reading its plugin's log repeats
// both verbatim — which is what outgrew the 4KB env limit.
let decodeCompactEntry = (
  ~modules: dict<JSON.t>,
  ~sharedQueueUrl: string,
  ~sharedIsFifo: option<bool>,
  ~sharedUrns: array<string>,
  ~sharedCommandFunction: option<string>,
  h: dict<JSON.t>,
  name: string,
): handlerEntry => {
  let m = modules->Dict.get(name)->Option.flatMap(JSON.Decode.object)->Option.getOr(Dict.make())
  let urns =
    h
    ->Dict.get("u")
    ->Option.flatMap(JSON.Decode.array)
    ->Option.map(a => a->Array.filterMap(JSON.Decode.string))
    ->Option.getOr(sharedUrns)
  {
    specModule: m->strOf("specModule")->Option.getOr(""),
    bodyModule: m->strOf("bodyModule")->Option.getOr(""),
    callbackType: m->strOf("callbackType")->Option.getOr("automation"),
    queryDbTableName: h->strOf("q")->Option.getOr(""),
    dcbQueueUrl: h->strOf("k")->Option.getOr(sharedQueueUrl),
    commandQueueIsFifo: ?switch h->Dict.get("f")->Option.flatMap(JSON.Decode.bool) {
    | Some(f) => Some(f)
    | None => sharedIsFifo
    },
    // Only the first, which is all the shell registers today. The remaining
    // urns stay in the config for the multi-source registration to use.
    sourceUrn: urns->Array.get(0)->Option.getOr(""),
    context: ?(m->Dict.get("context")->Option.flatMap(decodeContext)),
    schedulesTableName: ?(h->strOf("s")),
    // A slice with its own queue (an Aggregate target) is not sent through it.
    commandFunction: ?(h->Dict.has("k") ? None : sharedCommandFunction),
    rowsTable: ?(
      h->Dict.get("r")->Option.flatMap(JSON.Decode.object)->Option.flatMap(r => r->strOf("t"))
    ),
    rowsIndexes: ?(
      h
      ->Dict.get("r")
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(r => r->Dict.get("i"))
      ->Option.flatMap(decodeIndexes)
    ),
  }
}

@val @scope("JSON") external parseAny: string => 'a = "parse"

/** Reads the rows of the view an automation works through: a query on the index of the
    first field, the other fields compared on what it returns. */
let makeReadRows = (
  ~table,
  ~indexes: dict<string>,
): ReventlessCore.AutomationSlice_Callback.readRows =>
  async (~view, ~where) => {
    let collect = stream =>
      stream
      ->Stream.runCollect
      ->Effect.map(items => items->Array.map(js => js->JSON.stringify->JSON.parseOrThrow))
      ->Effect.runPromise
    switch where->Array.get(0) {
    | None =>
      let params: AwsSdk.DynamoDb.DocumentClient.ScanCommand.input = {tableName: table}
      await Util_DynamoDb_Runtime.scanStream(params)->collect
    | Some((field, _)) =>
      let indexName = switch indexes->Dict.get(field) {
      | Some(index) => index
      | None => JsError.throwWithMessage(`no index of ${view} is known for ${field}`)
      }
      let names = where->Array.mapWithIndex(((f, _), i) => (`#f${i->Int.toString}`, f))
      let values =
        where->Array.mapWithIndex(((_, v), i) => (`:v${i->Int.toString}`, JSON.Encode.string(v)))
      let conditions =
        where->Array.mapWithIndex((_, i) => `#f${i->Int.toString} = :v${i->Int.toString}`)
      let params: AwsSdk.DynamoDb.DocumentClient.QueryCommand.input = {
        tableName: table,
        indexName,
        keyConditionExpression: conditions->Array.getUnsafe(0),
        filterExpression: ?(
          conditions->Array.length > 1
            ? Some(conditions->Array.slice(~start=1)->Array.join(" AND "))
            : None
        ),
        expressionAttributeNames: names->Dict.fromArray,
        expressionAttributeValues: values
        ->Dict.fromArray
        ->JSON.Encode.object
        ->JSON.stringify
        ->parseAny,
      }
      await Util_DynamoDb_Runtime.queryStream(params)->collect
    }
  }

/** `modulesJson` is the archive-side slice registry (`""` when there is none);
    an entry carrying its own `specModule` is a full-key config and needs it. */
let parseHandlerConfigWithModules = (modulesJson: string, rawJson: string): array<handlerEntry> =>
  rawJson == ""
    ? []
    : {
        let obj = rawJson->JSON.parseOrThrow->JSON.Decode.object->Option.getOr(Dict.make())
        let modules =
          modulesJson == ""
            ? Dict.make()
            : modulesJson->JSON.parseOrThrow->JSON.Decode.object->Option.getOr(Dict.make())
        let sharedQueueUrl = obj->strOf("queueUrl")->Option.getOr("")
        let sharedIsFifo = obj->Dict.get("commandQueueIsFifo")->Option.flatMap(JSON.Decode.bool)
        let sharedUrns =
          obj
          ->Dict.get("urns")
          ->Option.flatMap(JSON.Decode.array)
          ->Option.map(a => a->Array.filterMap(JSON.Decode.string))
          ->Option.getOr([])
        let sharedCommandFunction = obj->strOf("commandFunction")->Option.filter(f => f != "")
        obj
        ->Dict.get("handlers")
        ->Option.flatMap(JSON.Decode.array)
        ->Option.getOr([])
        ->Array.filterMap(item =>
          switch item->JSON.Decode.object {
          | None => None
          | Some(h) =>
            switch h->strOf("n") {
            | Some(name) =>
              Some(
                decodeCompactEntry(
                  ~modules,
                  ~sharedQueueUrl,
                  ~sharedIsFifo,
                  ~sharedUrns,
                  ~sharedCommandFunction,
                  h,
                  name,
                ),
              )
            | None => decodeEntry(item)
            }
          }
        )
      }

/** The full-key form, for a config that carries its own module paths. */
let parseHandlerConfig = (rawJson: string): array<handlerEntry> =>
  parseHandlerConfigWithModules("", rawJson)

// A pre-`bodyModule` config entry cannot rebuild the callback (the spec module
// alone lacks the mappings/process). Warn and skip rather than crash the whole
// Lambda — co-hosted slices with complete entries still run.
let warnMissingBodyModule = (entry: handlerEntry) =>
  StreamRoutedEntryPoint_Ops.logWarn(
    `handler entry for spec '${entry.specModule}' carries no bodyModule (stale HANDLER_CONFIG?); skipping`,
    {comp: "AutomationSliceRuntime"},
  )

// Fallback for automation entries from a config without `context` — sliceName
// is the only field the runtime can still recover.
let defaultContext = (sliceName: string): Reventless.AutomationSlice.context => {
  environment: NodeProcess.env->Dict.get("Environment")->Option.getOr("unknown"),
  platformName: "unknown",
  pluginName: "unknown",
  sliceName,
}

// ── Shared plumbing ─────────────────────────────────────────────────────────

// The flavor comes from the handler config rather than being assumed. It used to
// be hardcoded FIFO while the command topics are standard queues, and SQS rejects
// the MessageGroupId a FIFO publisher attaches — a failure nothing had reached,
// because the role had no sqs:SendMessage to get that far.
let makePublishJsons = (
  queueUrl: string,
  ~isFifo: bool,
): ReventlessCore.CommandTopic.publishJsons => {
  let queue: Util_SQS_Runtime.resolvedQueue = {id: queueUrl, name: queueUrl, arn: ""}
  queue->CommandTopicChannel_SQS_Runtime.publishJsons(isFifo ? AWS.SQS_FIFO : AWS.SQS)
}

// Sync the in-memory TODO list into the slice's view table: only the rows this
// container changed since it last wrote or read them. Rows are serialized through
// the callback's row schema — the same JSON shape the deploy-time QueryDb writes.
//
// Only the changed rows, because several containers run at once and each holds a
// copy of the rows it reloaded. Writing every copy back would put a row another
// container has since translated back to `Pending`, and it would be translated
// again. `synced` holds, per id, the JSON this container last wrote or read.
let makeSyncTodoItems = (
  ~queryDbTableName: string,
  ~todoItems: dict<'row>,
  ~rowSchema: S.t<'row>,
  ~synced: dict<string>,
): (unit => promise<unit>) => {
  let table: Util_DynamoDb_Runtime.resolvedTable = {
    id: "",
    name: queryDbTableName,
    arn: "",
    hashKey: "id",
  }
  let save = QueryDbStorage_DynamoDb_Runtime.save(table)
  async () => {
    let _ = await todoItems
    ->Dict.toArray
    ->Array.filterMap(((id, row)) => {
      let json = row->Reventless.Util_Sury.toJson(rowSchema)
      let text = json->JSON.stringify
      if synced->Dict.get(id) == Some(text) {
        None
      } else {
        synced->Dict.set(id, text)
        Some(save(id, json, ReventlessCore.QueryDb.Overwrite, None))
      }
    })
    ->Promise.all
  }
}

// Claim an outbound row before it is translated: store it as `Processing` only
// if the stored row is still the copy this container holds, or one whose claim
// ran out. `false` when another container changed it first.
let makeClaimTodoItem = (
  ~queryDbTableName: string,
  ~synced: dict<string>,
): ReventlessCore.OutboundTranslationSlice_Callback.claim => {
  let rowSchema = ReventlessCore.OutboundTranslationSlice_Callback.todoRowSchema
  async (id, claimed) => {
    let json = claimed->Reventless.Util_Sury.toJson(rowSchema)
    let read =
      synced
      ->Dict.get(id)
      ->Option.flatMap(text =>
        try text->JSON.parseOrThrow->Reventless.Util_Sury.fromJson(rowSchema)->Some catch {
        | _ => None
        }
      )
    // DynamoDB refuses a name or value the expression does not use.
    let names = Dict.fromArray([("#s", "status"), ("#c", "claimedUntil")])
    let values = Dict.fromArray([
      (":processing", "Processing"->JSON.Encode.string),
      (":now", Date.make()->Date.toISOString->JSON.Encode.string),
    ])
    let ranOut = "(#s = :processing AND (attribute_not_exists(#c) OR #c < :now))"
    let condition = switch read {
    // Never written by this container, so never read: it must not exist yet.
    | None =>
      names->Dict.set("#id", "id")
      `attribute_not_exists(#id) OR ${ranOut}`
    // Held as `Processing` whose claim ran out: only if it still has.
    | Some({status: Processing}) => ranOut
    // Otherwise the stored row must be the copy this container read.
    | Some(read) =>
      names->Dict.set("#r", "retryCount")
      values->Dict.set(
        ":status",
        read.status->Reventless.Util_Sury.toJson(
          ReventlessCore.OutboundTranslationSlice_Callback.todoStatusSchema,
        ),
      )
      values->Dict.set(":retries", read.retryCount->JSON.Encode.int)
      `(#s = :status AND #r = :retries) OR ${ranOut}`
    }
    switch await AwsSdk.DynamoDb.DocumentClient.PutCommand.send(
      AwsSdk.DynamoDb.DocumentClient.PutCommand.make({
        tableName: queryDbTableName,
        item: json->Util_DynamoDb_Runtime.injectId("id", id),
        conditionExpression: condition,
        expressionAttributeNames: names,
        expressionAttributeValues: values,
      }),
    ) {
    | _ =>
      synced->Dict.set(id, json->JSON.stringify)
      true
    | exception exn =>
      switch exn->JsExn.fromException->Option.flatMap(JsExn.name) {
      | Some("ConditionalCheckFailedException") =>
        synced->Dict.delete(id)
        false
      | _ => throw(exn)
      }
    }
  }
}

// Rehydrate the in-memory TODO list from the slice's view table, once per
// container.
//
// `todoItems` is a module-level dict populated only by phase 1, so before this
// existed a cold start began with an empty list and every row already persisted
// was unreachable: `phase2` admits `Failed && retryCount < maxRetries`, but only
// for rows it can see. A transient failure whose container then recycled was
// stranded permanently, in a row reading `Failed` that nothing would ever pick
// up again — while `makeSyncTodoItems` kept faithfully writing it back out.
//
// Once per container rather than per invocation: within a container the dict is
// authoritative and `phase2` already re-attempts every actionable row on each
// batch, so re-reading would buy nothing and cost a scan each time. The backlog
// is therefore retried on the first event a new container handles.
//
// Memory wins on conflict. A row already in the dict may be mid-flight
// (`Processing`) or a status this invocation just advanced; the stored copy is
// by definition no fresher.
//
// Only `Pending` and `Failed` are read, and `Processing` rows whose claim ran
// out: their container stopped mid-translation. `Completed` rows are the bulk of
// a mature table and are never actionable, and neither are `Abandoned` ones — a
// row whose retry budget is spent is terminal, so it is left in the table rather
// than carried into memory. That the status says so is what lets this filter
// decide it: `maxRetries` is Spec-level and still not known here, and before the
// status existed an exhausted row had to be loaded and then filtered out by
// `phase2`.
//
// Each row read is recorded in `synced` as read, so the sync leaves it alone
// until this container changes it.
let makeLoadTodoItems = (
  ~queryDbTableName: string,
  ~todoItems: dict<'row>,
  ~rowSchema: S.t<'row>,
  ~comp: string,
  ~synced: dict<string>,
): (unit => promise<unit>) => {
  let loaded = ref(false)
  async () =>
    if loaded.contents {
      ()
    } else {
      loaded := true
      let params: AwsSdk.DynamoDb.DocumentClient.ScanCommand.input = {
        tableName: queryDbTableName,
        consistentRead: true,
        filterExpression: "#s = :pending OR #s = :failed OR (#s = :processing AND (attribute_not_exists(#c) OR #c < :now))",
        expressionAttributeNames: [("#s", "status"), ("#c", "claimedUntil")]->Dict.fromArray,
        expressionAttributeValues: [
          (":pending", "Pending"->JSON.Encode.string),
          (":failed", "Failed"->JSON.Encode.string),
          (":processing", "Processing"->JSON.Encode.string),
          (":now", Date.make()->Date.toISOString->JSON.Encode.string),
        ]->Dict.fromArray,
      }
      let restored = await Util_DynamoDb_Runtime.scanStream(params)
      ->Stream.runCollect
      ->Effect.map(items =>
        items->Array.reduce(0, (count, item) => {
          let json = item->JSON.stringifyAny->Option.getOr("")->JSON.parseOrThrow
          let id =
            json
            ->JSON.Decode.object
            ->Option.flatMap(d => d->Dict.get("id"))
            ->Option.flatMap(JSON.Decode.string)
          switch id {
          | Some(id) if todoItems->Dict.get(id)->Option.isNone =>
            switch json->Reventless.Util_Sury.fromJson(rowSchema) {
            | row =>
              todoItems->Dict.set(id, row)
              synced->Dict.set(id, row->Reventless.Util_Sury.toJson(rowSchema)->JSON.stringify)
              count + 1
            | exception _ => count
            }
          | _ => count
          }
        })
      )
      ->Effect.catchAll(err =>
        ReventlessCore.EffectLogger.logError(
          ~comp,
          `restore: couldn't read pending TODO rows from ${queryDbTableName}: ${DynamoDb_Error.message(
              err,
            )}`,
        )->Effect.map(_ => 0)
      )
      ->Effect.runPromise
      if restored > 0 {
        ReventlessCore.EffectLogger.logInfo(
          ~comp,
          `restore: reloaded ${restored->Int.toString} unfinished TODO row(s) from ${queryDbTableName}`,
        )->Effect.runSync
      }
    }
}

// ── An automation's schedules ───────────────────────────────────────────────
// The rows are the truth: they are written before the platform is told, and a
// cold container reads them all once, as it does the to-do list. Unlike to-do
// rows, a schedule row can go, so the sync deletes what the dict no longer holds.

let scheduleTable = (tableName): Util_DynamoDb_Runtime.resolvedTable => {
  id: "",
  name: tableName,
  arn: "",
  hashKey: "id",
}

let makeScheduleStore = (
  ~tableName,
  ~rows: dict<ReventlessCore.AutomationSlice_Schedules.row>,
  ~comp,
) => {
  let table = scheduleTable(tableName)
  let save = QueryDbStorage_DynamoDb_Runtime.save(table)
  let delete = QueryDbStorage_DynamoDb_Runtime.delete(table)
  let stored: ref<array<string>> = ref([])
  let loaded = ref(false)
  let load = async () =>
    if !loaded.contents {
      loaded := true
      let params: AwsSdk.DynamoDb.DocumentClient.ScanCommand.input = {
        tableName,
        consistentRead: true,
      }
      let _ = await Util_DynamoDb_Runtime.scanStream(params)
      ->Stream.runCollect
      ->Effect.map(items =>
        items->Array.forEach(item => {
          let json = item->JSON.stringifyAny->Option.getOr("")->JSON.parseOrThrow
          switch json->Reventless.Util_Sury.fromJson(
            ReventlessCore.AutomationSlice_Schedules.rowSchema,
          ) {
          | row if rows->Dict.get(row.key)->Option.isNone => rows->Dict.set(row.key, row)
          | _ => ()
          | exception _ => ()
          }
        })
      )
      ->Effect.catchAll(err =>
        ReventlessCore.EffectLogger.logError(
          ~comp,
          `restore: couldn't read the schedules from ${tableName}: ${DynamoDb_Error.message(err)}`,
        )
      )
      ->Effect.runPromise
      stored := rows->Dict.keysToArray
    }
  let sync = async () => {
    let keys = rows->Dict.keysToArray
    let _ = await rows
    ->Dict.toArray
    ->Array.map(((key, row)) =>
      save(
        key,
        row->Reventless.Util_Sury.toJson(ReventlessCore.AutomationSlice_Schedules.rowSchema),
        ReventlessCore.QueryDb.Overwrite,
        None,
      )
    )
    ->Promise.all
    let _ = await stored.contents
    ->Array.filter(key => !(keys->Array.includes(key)))
    ->Array.map(key => delete(key, None))
    ->Promise.all
    stored := keys
  }
  (load, sync)
}

/** This Lambda's own ARN, which the slice's schedules invoke. */
let ownArn = () => {
  let env = key => NodeProcess.env->Dict.get(key)->Option.getOr("")
  let account = env("SCHEDULER_ROLE_ARN")->String.split(":")->Array.get(4)->Option.getOr("")
  `arn:aws:lambda:${env("AWS_REGION")}:${account}:function:${env("AWS_LAMBDA_FUNCTION_NAME")}`
}

let platformSchedulesOf = (~slice) =>
  ScheduledPublisher_EventBridgeScheduler_Runtime.platformSchedules(
    ~roleArn=NodeProcess.env->Dict.get("SCHEDULER_ROLE_ARN")->Option.getOr(""),
    ~lambdaArn=ownArn(),
    ~slice,
  )

// ── Platform capabilities ───────────────────────────────────────────────────

/**
What this Lambda hands a slice's `translate`.

Built here rather than reached for inside the plugin, because a plugin depends on
`reventless-spec` and cannot name Amazon Location — the whole point of the
injected record. This module is the AWS side of that seam and calls the SDK
directly: no proxy hop through the browser's Function URL, and no dependence on a
public unauthenticated endpoint for an unattended path.

Resolved per call rather than captured once, so a Lambda whose configuration is
updated does not need a cold start to see it. An unset `PLACE_INDEX_NAME` reaches
`Geocoder_AwsLocation_Backend` as `""`, which answers `Unavailable` — a retryable
outcome, not a verdict on the address. `MESSAGING_EMAIL_SENDER` is read the same
way, and empty yields a provider with no channels rather than one that claims a
channel it cannot send on.
*/
/** The email transport this deployment chose.

    Read per call like the sender beside it, and defaulting to SES on anything it
    does not recognize — including the empty string a platform that named nothing
    exports. The deploy already refuses an unknown value (`Capability_Messaging`
    parses it there, where a human is watching); defaulting again here is for the
    case that cannot be refused, a Lambda whose variable was edited by hand. SES
    is the safe direction: a message that should have been logged and was sent is
    recoverable, a customer notification silently swallowed by a log line is not. */
let messagingEmailProvider = (): Reventless.Messaging.provider => {
  let sender = NodeProcess.env->Dict.get("MESSAGING_EMAIL_SENDER")->Option.getOr("")
  switch NodeProcess.env->Dict.get("MESSAGING_EMAIL_PROVIDER")->Option.getOr("") {
  | "log" => ReventlessCore.Messaging_Log_Backend.provider(~sender)
  | _ =>
    Messaging_Ses_Backend.provider(
      ~sender,
      ~configurationSet=NodeProcess.env
      ->Dict.get("MESSAGING_CONFIGURATION_SET")
      ->Option.getOr(""),
    )
  }
}

let capabilities = (): Reventless.Capabilities.t => {
  geocode: (~text) =>
    Geocoder_AwsLocation_Backend.search(
      ~indexName=NodeProcess.env->Dict.get("PLACE_INDEX_NAME")->Option.getOr(""),
      ~text,
    ),
  messaging: messagingEmailProvider(),
  // The platform's pool and identity store, both read per call like the sender
  // above. An empty pool id is a plugin deployed with no platform to read one
  // from, and answers `Unavailable` with no operations.
  identityProvider: IdentityProvider_Cognito_Backend.provider(
    ~poolId=NodeProcess.env->Dict.get("IDENTITY_PROVIDER_ID")->Option.getOr(""),
    ~identityStore=NodeProcess.env->Dict.get("IDENTITY_STORE_TABLE")->Option.getOr(""),
  ),
  secrets: ReventlessCore.Secrets_Node_Backend.provider,
  // The platform's stash table, read per call like the sender above. An empty
  // name is a platform that provisions none, and refuses both calls.
  stash: Stash_DynamoDb_Backend.provider(
    ~tableName=NodeProcess.env->Dict.get("STASH_TABLE")->Option.getOr(""),
  ),
  text: Text_Http_Backend.text(),
  // None deployed yet: a translation that tells a thing is told it is not reachable.
  devices: Reventless.Capabilities.none.devices,
  selfRegistrationInitially: AwsSelfRegistration.initially(),
  // Doors run in the command function; an automation checks nobody.
  personCheck: Reventless.Capabilities.none.personCheck,
}

// ── Phase-1/phase-2 pipelines ───────────────────────────────────────────────
// Both run: collect the batch → phase 1 → sync (so consumers observe Pending
// rows even if phase 2 fails) → phase 2 → sync. Unlike the in-process builders
// (which DETACH phase 2 to avoid a local-bus self-deadlock), the Lambda AWAITS
// it: SQS decouples the downstream fan-out, and a detached promise would
// freeze with the runtime between invocations.

// The callback shapes the shell's functor applications produce
// (AutomationSlice_Callback.T / OutboundTranslationSlice_Callback.T), typed at
// the seam.
// The entry point builds callbacks dynamically per HANDLER_CONFIG entry, so it
// cannot name `AutomationSlice_Callback.T` / `OutboundTranslationSlice_Callback.T`
// — the Spec is not known statically — and has to ascribe a structural type where
// the value crosses from the dynamically-imported JS module into ReScript.
//
// These are aliases of the protocol types each callback module owns, never
// restatements of them. That distinction is the whole point: a hand-written copy
// is a second source of truth the compiler cannot reconcile with the first, and
// it drifts silently. It did — when `phase1` gained its `sourceId` the copy here
// kept saying `array<'event>`, stayed internally consistent, compiled, and then
// destructured a bare event as a tuple at runtime, so every outbound slice on AWS
// died reading `.TAG` of `undefined` on its first record. As aliases, the same
// change is a compile error here instead.
type automationCallback = ReventlessCore.AutomationSlice_Callback.runtime
type outboundCallback<'event> = ReventlessCore.OutboundTranslationSlice_Callback.runtime<'event>

/** A scheduled slice's schedule rows, as the Lambda keeps them: load once, sync,
    and the platform that follows them. */
type schedulesStep = {
  load: unit => promise<unit>,
  sync: unit => promise<unit>,
  platform: ReventlessInfra.AutomationSlice.platformSchedules,
}

let loadSchedules = async step =>
  switch step {
  | Some({load}) => await load()
  | None => ()
  }

// The rows are stored first, then the platform follows them.
let followSchedules = async (step, callback: automationCallback) =>
  switch step {
  | Some({sync, platform}) =>
    let changes = callback.takeScheduleChanges()
    if changes->Array.length > 0 {
      await sync()
      await ReventlessCore.AutomationSlice_Schedules.tell(platform, changes)
    }
  | None => ()
  }

// Automation: phase 1 takes the RAW envelope JSONs — the callback routes by
// `meta.service` and unwraps `{id, meta, event}` itself — plus the context.
let makeAutomationJsonEventsHandler = (
  ~context: Reventless.AutomationSlice.context,
  ~callback: automationCallback,
  ~publishJsons: ReventlessCore.CommandTopic.publishJsons,
  ~publishJsonsAndWait: option<ReventlessCore.CommandTopic_Helpers.publishJsonsAndWait>=?,
  ~syncTodoItems: unit => promise<unit>,
  ~loadTodoItems: unit => promise<unit>,
  ~schedules: unit => option<schedulesStep>=() => None,
  ~readRows: option<ReventlessCore.AutomationSlice_Callback.readRows>=?,
): ReventlessCore.EventCollector.jsonEventsHandler =>
  stream =>
    stream
    ->Stream.runCollect
    ->Effect.flatMap(jsons =>
      Effect.promise(async () => {
        await loadTodoItems()
        await loadSchedules(schedules())
        await callback.phase1(jsons, context, ~capabilities=capabilities())
        await syncTodoItems()
        await followSchedules(schedules(), callback)
        await callback.phase2(publishJsons, ~publishJsonsAndWait?, ~readRows?)
        await syncTodoItems()
      })
    )

// Outbound: phase 1 takes DECODED consumed events. Mirrors the in-process
// builder's decode — the tolerant DcbDecode on the inner `event` payload, so
// event types the slice does not consume are dropped silently instead of
// logging an error per event.
let makeOutboundJsonEventsHandler = (
  // What this slice is handed: the function's capabilities, its mail capped when
  // it sends registration mail.
  ~capabilities: unit => Reventless.Capabilities.t=capabilities,
  ~consumedEventSchema: S.t<'event>,
  ~callback: outboundCallback<'event>,
  ~publishJsons: ReventlessCore.CommandTopic.publishJsons,
  ~publishJsonsAndWait: option<ReventlessCore.CommandTopic_Helpers.publishJsonsAndWait>=?,
  ~syncTodoItems: unit => promise<unit>,
  ~loadTodoItems: unit => promise<unit>,
  ~claim: ReventlessCore.OutboundTranslationSlice_Callback.claim,
): ReventlessCore.EventCollector.jsonEventsHandler => {
  let decoder = Reventless.DcbDecode.makeDecoder(
    consumedEventSchema,
    ~versions=Reventless.EventVersions.current,
  )
  stream =>
    stream
    ->Stream.mapEffect(json =>
      Effect.sync(() => {
        let envelope = json->JSON.Decode.object
        let rawEvent = envelope->Option.flatMap(d => d->Dict.get("event"))->Option.getOr(json)
        // The entity the event was published for, mirroring the in-process
        // builder. An Aggregate's event payload does not repeat its own id, so
        // without lifting this out of the envelope `collect` cannot name the
        // subject of the outbound item it creates.
        let sourceId =
          envelope
          ->Option.flatMap(d => d->Dict.get("id"))
          ->Option.flatMap(JSON.Decode.string)
          ->Option.getOr("")
        let (eventType, dataDict) = rawEvent->ReventlessCore.Message.splitMessage
        let meta = ReventlessCore.Message.metaOfEnvelope(envelope)
        switch decoder.decode(
          ~eventType,
          ~data=dataDict,
          ~version=meta->Option.flatMap(m => m.schemaVersion),
          ~source=Reventless.EventVersions.sourceOf(meta->Option.mapOr("", m => m.service)),
        ) {
        | Some(event) => [(sourceId, event, meta)]
        | None => []
        }
      })
    )
    ->Stream.flatMap(events => Stream.fromIterable(events))
    ->Stream.runCollect
    ->Effect.flatMap(events =>
      Effect.promise(async () => {
        await loadTodoItems()
        await callback.phase1(
          events->Array.map(((sourceId, event, _)) => (sourceId, event)),
          ~metas=events->Array.map(((_, _, meta)) => meta),
          ~capabilities=capabilities(),
        )
        await syncTodoItems()
        await callback.phase2(
          publishJsons,
          ~capabilities=capabilities(),
          ~publishJsonsAndWait?,
          ~claim,
        )
        await syncTodoItems()
      })
    )
}

// ── Handler assembly (called by the shell per HANDLER_CONFIG entry) ─────────
// Comp matches what the slice's own callback logs under, so a filter catches
// both the framework's lines and the application handler's.

/**
A built slice, in the two ways the Lambda drives it.

`registered` handles a stream batch. `sweep` runs the TODO backlog with no event
to trigger it — the scheduled path, and the reason `translatePending` exists on
the in-process builder. Both close over the *same* publish/sync/load closures, so
a sweep landing on a container that has already served a batch reuses the load it
did then, and one landing cold does the reload itself.
*/
type builtSlice = {
  registered: StreamRoutedEntryPoint_Ops.registeredHandler,
  sweep: unit => promise<unit>,
  comp: string,
  name: string,
  /** Delivers `Tick({key, at})`; `None` for an outbound slice, which maps no `Clock`. */
  tick: option<(~key: string, ~at: float) => promise<unit>>,
  /** Brings the slice's schedules in line with its spec and its rows, at a deploy;
      `None` for an outbound slice. */
  reconcile?: unit => promise<unit>,
}

let makeAutomationRegisteredHandler = (
  entry: handlerEntry,
  ~sliceName: string,
  ~callback: automationCallback,
  ~schedule: option<Reventless.Schedule.time>,
): builtSlice => {
  let comp = `AutomationSlice(${sliceName})`
  let publishJsons = makePublishJsons(
    entry.dcbQueueUrl,
    ~isFifo=entry.commandQueueIsFifo->Option.getOr(false),
  )
  let publishJsonsAndWait =
    entry.commandFunction->Option.map(functionName =>
      DcbPlatformCommands_Runtime.publishJsonsAndWait(~functionName)
    )
  let synced = Dict.make()
  let syncTodoItems = makeSyncTodoItems(
    ~queryDbTableName=entry.queryDbTableName,
    ~todoItems=callback.todoItems,
    ~rowSchema=ReventlessCore.AutomationSlice_Callback.todoRowSchema,
    ~synced,
  )
  let loadTodoItems = makeLoadTodoItems(
    ~queryDbTableName=entry.queryDbTableName,
    ~todoItems=callback.todoItems,
    ~rowSchema=ReventlessCore.AutomationSlice_Callback.todoRowSchema,
    ~comp,
    ~synced,
  )
  let context = entry.context->Option.getOr(defaultContext(sliceName))
  let readRows = switch (entry.rowsTable, entry.rowsIndexes) {
  | (Some(table), indexes) =>
    Some(makeReadRows(~table, ~indexes=indexes->Option.getOr(Dict.make())))
  | (None, _) => None
  }
  // Built on first use: the platform reads the environment, which a test sets late.
  let step = ref(None)
  let schedules = () =>
    switch (step.contents, entry.schedulesTableName) {
    | (Some(s), _) => Some(s)
    | (None, Some(tableName)) =>
      let (load, sync) = makeScheduleStore(~tableName, ~rows=callback.schedules, ~comp)
      let s = {load, sync, platform: platformSchedulesOf(~slice=sliceName)}
      step := Some(s)
      Some(s)
    | (None, None) => None
    }
  {
    registered: {
      handler: StreamRoutedEntryPoint_Ops.toStreamHandler(
        makeAutomationJsonEventsHandler(
          ~context,
          ~callback,
          ~publishJsons,
          ~publishJsonsAndWait?,
          ~syncTodoItems,
          ~loadTodoItems,
          ~schedules,
          ~readRows?,
        ),
      ),
      comp,
    },
    sweep: async () => {
      await loadTodoItems()
      await callback.phase2(publishJsons, ~publishJsonsAndWait?, ~readRows?)
      await syncTodoItems()
    },
    comp,
    name: sliceName,
    // The same steps as an event batch, with the tick as its one event.
    tick: Some(
      async (~key, ~at) => {
        await loadTodoItems()
        await loadSchedules(schedules())
        await callback.phase1(
          [ReventlessCore.AutomationSlice_Callback.tickEvent(~key, ~at)],
          context,
          ~capabilities=capabilities(),
        )
        await syncTodoItems()
        // A once-only schedule's row goes when it fires.
        switch schedules() {
        | Some({sync}) => await sync()
        | None => ()
        }
        await callback.phase2(publishJsons, ~publishJsonsAndWait?, ~readRows?)
        await syncTodoItems()
      },
    ),
    reconcile: async () =>
      switch schedules() {
      | Some({load, sync, platform}) =>
        await load()
        await ReventlessCore.AutomationSlice_Schedules.reconcile(
          callback.schedules,
          platform,
          ~declaredTime=schedule,
          ~now=Date.now(),
        )
        await sync()
      // No Clock mapping, so no schedule of the slice may stay on the platform.
      | None =>
        let platform = platformSchedulesOf(~slice=sliceName)
        let names = await platform.names()
        for i in 0 to names->Array.length - 1 {
          await platform.removeName(names->Array.getUnsafe(i))
        }
      },
  }
}

let makeOutboundRegisteredHandler = (
  entry: handlerEntry,
  ~sliceName: string,
  ~consumedEventSchema: S.t<'event>,
  ~callback: outboundCallback<'event>,
): builtSlice => {
  let comp = `OutboundTranslationSlice(${sliceName})`
  let publishJsons = makePublishJsons(
    entry.dcbQueueUrl,
    ~isFifo=entry.commandQueueIsFifo->Option.getOr(false),
  )
  let publishJsonsAndWait =
    entry.commandFunction->Option.map(functionName =>
      DcbPlatformCommands_Runtime.publishJsonsAndWait(~functionName)
    )
  let synced = Dict.make()
  let syncTodoItems = makeSyncTodoItems(
    ~queryDbTableName=entry.queryDbTableName,
    ~todoItems=callback.todoItems,
    ~rowSchema=ReventlessCore.OutboundTranslationSlice_Callback.todoRowSchema,
    ~synced,
  )
  let loadTodoItems = makeLoadTodoItems(
    ~queryDbTableName=entry.queryDbTableName,
    ~todoItems=callback.todoItems,
    ~rowSchema=ReventlessCore.OutboundTranslationSlice_Callback.todoRowSchema,
    ~comp,
    ~synced,
  )
  let claim = makeClaimTodoItem(~queryDbTableName=entry.queryDbTableName, ~synced)
  let sliceCapabilities = () => Messaging_DailyCap.forSlice(capabilities(), ~slice=sliceName)
  {
    registered: {
      handler: StreamRoutedEntryPoint_Ops.toStreamHandler(
        makeOutboundJsonEventsHandler(
          ~capabilities=sliceCapabilities,
          ~consumedEventSchema,
          ~callback,
          ~publishJsons,
          ~publishJsonsAndWait?,
          ~syncTodoItems,
          ~loadTodoItems,
          ~claim,
        ),
      ),
      comp,
    },
    sweep: async () => {
      await loadTodoItems()
      await callback.phase2(
        publishJsons,
        ~capabilities=sliceCapabilities(),
        ~publishJsonsAndWait?,
        ~claim,
      )
      await syncTodoItems()
    },
    comp,
    name: sliceName,
    tick: None,
  }
}

/**
Run every slice's TODO backlog, for a scheduled invocation carrying no records.

Sequential rather than concurrent: the slices in one Lambda share its memory and
its downstream quotas, and a sweep is never latency-critical. A slice that throws
is logged and does not stop the rest — a sweep that abandoned the remaining
slices because one geocoder was down would be a worse version of the problem it
exists to fix.
*/
let runSweeps = async (slices: array<builtSlice>) => {
  for i in 0 to slices->Array.length - 1 {
    let slice = slices->Array.getUnsafe(i)
    try {
      await slice.sweep()
    } catch {
    | exn =>
      let msg = exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
      ReventlessCore.EffectLogger.logError(~comp=slice.comp, `sweep failed: ${msg}`)->Effect.runSync
    }
  }
}

// ── Schedules ───────────────────────────────────────────────────────────────

/** A Scheduler invocation: which slice's schedule fired, its key, and its scheduled time. */
type tickInvocation = {slice: string, key: string, at: string}

/**
Deliver a schedule's firing to its slice. `at` is the Scheduler's placeholder,
filled in as `2026-10-16T06:00:00Z`. A tick for a slice this Lambda does not host,
or one that maps no `Clock`, throws, so the Scheduler retries and the error is logged.
*/
let runTick = async (slices: array<builtSlice>, invocation: tickInvocation) =>
  switch slices->Array.find(s => s.name == invocation.slice)->Option.flatMap(s => s.tick) {
  | Some(tick) =>
    let at = invocation.at->Date.fromString->Date.getTime
    if at->Float.isNaN {
      JsError.throwWithMessage(`tick for ${invocation.slice}: "${invocation.at}" is not a time`)
    }
    await tick(~key=invocation.key, ~at)
  | None =>
    JsError.throwWithMessage(`tick for ${invocation.slice}: no automation of that name here`)
  }

/**
Bring every automation's schedules in line, at a deploy: its declared time into its
rows, and the platform's schedules to its rows. Run by the deploy, so a failure fails
it; unlike a sweep, one slice's failure stops the rest.
*/
let reconcileSchedules = async (slices: array<builtSlice>) => {
  if NodeProcess.env->Dict.get("SCHEDULER_ROLE_ARN")->Option.getOr("") == "" {
    JsError.throwWithMessage(`reconcile: SCHEDULER_ROLE_ARN is not set`)
  }
  let reconciles = slices->Array.filterMap(s => s.reconcile)
  for i in 0 to reconciles->Array.length - 1 {
    await (reconciles->Array.getUnsafe(i))()
  }
  ReventlessCore.EffectLogger.logInfo(
    ~comp="AutomationSliceRuntime",
    `reconcile: the schedules of ${reconciles
      ->Array.length
      ->Int.toString} automation(s) are in line`,
  )->Effect.runSync
}
