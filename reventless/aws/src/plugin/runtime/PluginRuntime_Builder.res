let log = ReventlessCore.Logger.fromEnv()

type adminConfig = {
  eventTopicArn?: Pulumi.Output.t<string>,
  pluginReadModelTableName?: Pulumi.Output.t<string>,
  schedulerRoleArn?: Pulumi.Output.t<string>,
  schedulerQueueArn?: Pulumi.Output.t<string>,
  schedulerQueueName?: Pulumi.Output.t<string>,
  appSyncApiId?: Pulumi.Output.t<string>,
  clonerEnabled: bool,
}

let configRef: ref<adminConfig> = ref({
  clonerEnabled: false,
})

/**
Deploy-derived environment for a plugin's slice Lambdas, keyed by variable name.

A capability the platform provisions — a geocoder, and the same shape whenever
the next one arrives — is reachable only through a value the platform computes:
a URL, an index name, a queue. The deployer never types it, which is what keeps
it out of `commandHandlerConfig` (memory, timeout, the knobs a human chooses)
and out of the hand-edited config files this framework exists to remove.

Kept apart from `configRef` because the two are filled at different moments and
by different halves: `registerConfig` runs inside `deployPlatform` and replaces
its record wholesale, while these values are only knowable in `deployPlugin`,
where a plugin stack reads them off the platform's stack reference.

Keyed by the variable name rather than by capability so the runtime builders
merge a dict they need no knowledge of. Naming a capability's variable is then
a single decision at the single call site that knows which capability it is —
not a table two modules have to agree on.
*/
let capabilityEnvRef: dict<Pulumi.Output.t<string>> = Dict.make()

/** Registers one deploy-derived variable. Must be called before the plugin
    builds — the slice runtimes read the dict when their finalizer runs. */
let registerCapabilityEnv = (name: string, value: Pulumi.Output.t<string>) =>
  capabilityEnvRef->Dict.set(name, value)

/** The registered variables, for a runtime builder to merge into its Lambda's
    environment. Empty is the ordinary answer for a platform that provisions no
    capability, so this returns `[]` rather than throwing. */
let capabilityEnv = () => capabilityEnvRef->Dict.toArray

/** The settings among them the command function hands its doors too. */
let doorSettings = [
  Reventless.AnonymousRequestLimit.envKey,
  Reventless.AnonymousRequestLimit.viewEnvKey,
  Reventless.Admission.initiallyEnvKey,
  ReventlessCore.Secrets_Node_Backend.fingerprintKeyVariable,
  Reventless.PersonCheck.secretEnvKey,
]

/**
The geocoding place index, when the platform provisioned one.

Separate from `capabilityEnv` because an env dict cannot express a *grant*: a
slice Lambda calling Amazon Location needs `geo:SearchPlaceIndexForText` on this
index, and its role is created later, in the slice runtime's finalizer. So the
name travels twice — once as a variable the runtime reads, once as the resource
its role must be allowed to touch.

A plain Output with `""` for "not provisioned", plus a separate bool for "was it
registered at all", rather than `ref<option<Pulumi.Output.t<_>>>`: that shape
compiles to `Option.getOr`, whose nested-option probe corrupts the Output proxy.
The bool is an ordinary value and is known synchronously, which is what the
finalizer needs in order to decide whether to attach a policy at all.
*/
let geocoderPlaceIndexRef: ref<Pulumi.Output.t<string>> = ref(Pulumi.Output.make(""))
let geocoderProvisionedRef = ref(false)

let registerGeocoderPlaceIndex = (indexName: Pulumi.Output.t<string>) => {
  geocoderPlaceIndexRef := indexName
  geocoderProvisionedRef := true
}

let geocoderPlaceIndex = () => geocoderPlaceIndexRef.contents
let geocoderProvisioned = () => geocoderProvisionedRef.contents

/** The messaging sender, carried for the same reason and in the same shape: a
    slice Lambda sending mail needs `ses:SendEmail` on the identity, and the
    identity is what the address names. */
let messagingSenderRef: ref<Pulumi.Output.t<string>> = ref(Pulumi.Output.make(""))
let messagingProvisionedRef = ref(false)

let registerMessagingSender = (sender: Pulumi.Output.t<string>) => {
  messagingSenderRef := sender
  messagingProvisionedRef := true
}

let messagingSender = () => messagingSenderRef.contents
let messagingProvisioned = () => messagingProvisionedRef.contents

/** The pool and the identity store, carried for the grant: a slice making
    principals needs Cognito's admin calls on the one pool and writes on the one
    store. Granted only to a plugin with a slice that declares the need — see
    `AutomationSliceRuntime_Builder_Single.makeIdentityProviderGrant`. */
type identityProviderResources = {
  poolArn: Pulumi.Output.t<string>,
  storeArn: Pulumi.Output.t<string>,
}

let identityProviderRef: ref<identityProviderResources> = ref({
  poolArn: Pulumi.Output.make(""),
  storeArn: Pulumi.Output.make(""),
})
let identityProviderProvisionedRef = ref(false)

let registerIdentityProvider = (resources: identityProviderResources) => {
  identityProviderRef := resources
  identityProviderProvisionedRef := true
}

let identityProvider = () => identityProviderRef.contents
let identityProviderProvisioned = () => identityProviderProvisionedRef.contents

/** The stash's table, carried for the grant: a slice that puts or takes needs
    those two calls on the one table. Granted only to a function with a slice that
    declares the need. `""` where the platform this plugin deploys against
    provisions none. */
let stashArnRef: ref<Pulumi.Output.t<string>> = ref(Pulumi.Output.make(""))
let stashTableRef: ref<Pulumi.Output.t<string>> = ref(Pulumi.Output.make(""))
let stashProvisionedRef = ref(false)

let registerStash = (~table: Pulumi.Output.t<string>, ~arn: Pulumi.Output.t<string>) => {
  stashTableRef := table
  stashArnRef := arn
  stashProvisionedRef := true
}

let stashArn = () => stashArnRef.contents

/** Where an alarm of the deployment tells its operator: the platform's topic, or
    `""` where the platform names no operator. */
let operatorAlertsRef: ref<Pulumi.Output.t<string>> = ref(Pulumi.Output.make(""))
let registerOperatorAlerts = (arn: Pulumi.Output.t<string>) => operatorAlertsRef := arn
let operatorAlerts = () => operatorAlertsRef.contents
let stashTable = () => stashTableRef.contents
let stashProvisioned = () => stashProvisionedRef.contents

type sliceModulePaths = {
  specPath: string,
  decisionPath: string,
}

type dcbConfig = {
  pluginName: string,
  dcbTableName?: Pulumi.Output.t<string>,
  stateChangeSliceModulePaths: array<sliceModulePaths>,
}

let dcbConfigRef: ref<dcbConfig> = ref({
  pluginName: "",
  stateChangeSliceModulePaths: [],
})

let registeredSliceModulePaths: array<sliceModulePaths> = []

let registerStateChangeSliceSpec = (~specPath: string, ~decisionPath: string) => {
  let _ = registeredSliceModulePaths->Array.push({specPath, decisionPath})
}

// InboundTranslationSlice registration for the shared DCB command Lambda. Unlike
// StateChangeSlices (routed by command TAG), inbound slices are invoked directly
// by their AppSync mutation resolver with an `__inboundTranslation` payload — the
// entry point routes those to a `receive` handler built from the spec + translation
// modules. Registration is two-phase: the AWS `InboundTranslationSlice_Builder`
// functor registers the module paths at instantiation (spec/translation `moduleUrl`,
// like StateChangeSlice), and its wrapped `make` registers the audit QueryDb's
// resolved table-name Output once the component is constructed (the physical name
// is Pulumi-generated, so it can't be reconstructed at runtime). Both fire before
// `forDcbCommandTopic` reads them.
type inboundSliceReg = {
  specPath: string,
  translationPath: string,
  /** What the slice says it needs of the platform: the stash is handed and
      granted to the command function when one of them declares it. */
  capabilityNeeds: array<Reventless.CapabilityNeed.t>,
  // Plain `Pulumi.Output.t<string>`, never `option<Pulumi.Output.t<string>>`:
  // any generic `Option.*` call over an Output runs `valFromOption`, whose
  // `.BS_PRIVATE_NESTED_SOME_NONE` probe hits the Output proxy (every property
  // access returns a truthy Output), mis-classifies it as a nested-option and
  // corrupts it into `{BS_PRIVATE_NESTED_SOME_NONE:0}`. The empty-string Output
  // is the "no audit table" sentinel (serialized as `null` downstream).
  mutable auditTableName: Pulumi.Output.t<string>,
}
let registeredInboundSlices: dict<inboundSliceReg> = Dict.make()

let registerInboundTranslationSliceSpec = (
  ~specName: string,
  ~specPath: string,
  ~translationPath: string,
  ~capabilityNeeds: array<Reventless.CapabilityNeed.t>=[],
) =>
  switch registeredInboundSlices->Dict.get(specName) {
  | Some(reg) =>
    registeredInboundSlices->Dict.set(
      specName,
      {...reg, specPath, translationPath, capabilityNeeds},
    )
  | None =>
    registeredInboundSlices->Dict.set(
      specName,
      {specPath, translationPath, capabilityNeeds, auditTableName: Pulumi.Output.make("")},
    )
  }

let registerInboundAuditTableName = (~specName: string, tableName: Pulumi.Output.t<string>) =>
  switch registeredInboundSlices->Dict.get(specName) {
  | Some(reg) => reg.auditTableName = tableName
  | None =>
    registeredInboundSlices->Dict.set(
      specName,
      {specPath: "", translationPath: "", capabilityNeeds: [], auditTableName: tableName},
    )
  }

// Webhook endpoints. Each slice's route is read off its spec at run time, so the
// deploy needs only whether any slice has one (the sync command Lambda then gets a
// Function URL) and the secrets they name, which become that Lambda's environment.
// A secret is read when the slice registers, outside any `apply`, so a missing one
// fails `pulumi preview` too.
let webhookSlices: array<string> = []
let webhookSecrets: dict<Pulumi.Output.t<string>> = Dict.make()

let registerWebhook = (~specName: string, ~secret: option<string>) => {
  if !(webhookSlices->Array.includes(specName)) {
    webhookSlices->Array.push(specName)
  }
  secret->Option.forEach(secret =>
    webhookSecrets->Dict.set(
      ReventlessCore.InboundTranslationSlice_Webhook.secretEnvKey(secret),
      Pulumi.Config.make(Some("webhook"))->Pulumi.Config.requireSecret(secret),
    )
  )
}

// The plugin's webhook base URL, once its command Lambda has one; "" until then.
let webhookUrlRef: ref<Pulumi.Output.t<string>> = ref(Pulumi.Output.make(""))

/**
Redundant with the seams that populate `dcbConfigRef` automatically:
`pluginName` is set by `registerPluginName` (called from `Plugin_Builder.make`
when the plugin builds), the DCB table name by `registerDcbTableName`, and slice
module paths by `registerStateChangeSliceSpec` (from each slice's `moduleUrl`).
No deploy program needs to call this. Kept only so any out-of-tree caller still
compiles; slated for removal.
*/
@deprecated(
  "pluginName is auto-registered by Plugin_Builder.make; use registerDcbTableName / registerStateChangeSliceSpec for the other fields. This call is unnecessary and will be removed."
)
let registerDcbConfig = (~pluginName, ~dcbTableName=?, ~stateChangeSliceModulePaths=[], ()) => {
  dcbConfigRef := {pluginName, ?dcbTableName, stateChangeSliceModulePaths}
  stateChangeSliceModulePaths->Array.length
}

let registerDcbTableName = (dcbTableName: Pulumi.Output.t<string>) =>
  dcbConfigRef := {...dcbConfigRef.contents, dcbTableName}

type heartbeatConfig = {
  pluginId: string,
  heartbeatTimeout: int,
  epQueueUrl?: Pulumi.Output.t<string>,
}

let heartbeatConfigRef: ref<heartbeatConfig> = ref({
  pluginId: "",
  heartbeatTimeout: 10,
})

// heartbeatTimeout is mandatory: it drives the HEARTBEAT_TIMEOUT env var (and thus
// the Heartbeat(interval) command the bundled Lambda emits), which must match the
// EventBridge schedule rate derived from the same heartbeatInterval. A default here
// silently decoupled the two (schedule every 60min, Heartbeat(10) → 12min grace →
// flapping); make callers supply it so the values can't diverge.
let registerHeartbeatConfig = (~pluginId, ~heartbeatTimeout, ~epQueueUrl=?, ()) =>
  heartbeatConfigRef := {pluginId, heartbeatTimeout, ?epQueueUrl}

// Resolves once this plugin's EventCollector Lambda exists at its new code.
// `Platform.deployPlugin` gates the deploy-time re-detect on it: the re-detect
// only asks the platform to re-run the connect handshake, and this is the Lambda
// that ANSWERS it, with the `pluginDefinition` its deployed code carries. Fired
// before this Lambda is updated, the plugin answers with the previous deploy's
// definition, `Connect` sees a definition it already holds and emits nothing, and
// the row keeps the old structure — with no second re-detect to correct it.
//
// A bare `Output<unit>` rather than an `option<Output<_>>`: an Output is a
// JS Proxy, and wrapping one in a ReScript option produces the nested-Some
// sentinel instead of the value. Empty until `forPluginEventCollector` runs,
// which the gate reads only after `P.make()` has returned.
let eventCollectorReadyRef: ref<Pulumi.Output.t<unit>> = ref(Pulumi.Output.make())

// Mapping file URL → the URLs of the delegates its extension point publishes from,
// registered by `Platform.ExtensionPoint`. An aliased delegate is imported from its
// own URL at the event collector's start, so its package goes into the archive.
let extensionPointDelegateUrls: dict<array<string>> = Dict.make()

let registerExtensionPointDelegates = (~mappingsModule, ~delegateModules) =>
  extensionPointDelegateUrls->Dict.set(mappingsModule, delegateModules)

// The modules the event collector imports at its start for one extension point.
let extensionPointModules = (ep: ReventlessCore.Plugin_Helpers.extensionPointEntry) =>
  [
    ep.specModule,
    ep.mappingsModule,
    ...extensionPointDelegateUrls->Dict.get(ep.mappingsModule)->Option.getOr([]),
  ]

// Per-flavor commandHandlerConfig override for the two DCB command-handler Lambdas
// (`<Plugin>DcbCmdHandler` sync / `<Plugin>DcbAsyncCmdHandler` async); populated by
// Platform.MakeWithConfig from `commandHandlerConfig.stateChanges.{sync,async}`.
let syncStateChangesConfigRef: ref<ReventlessCore.Runtime.commandHandlerConfig> = ref(
  ({}: ReventlessCore.Runtime.commandHandlerConfig),
)
let asyncStateChangesConfigRef: ref<ReventlessCore.Runtime.commandHandlerConfig> = ref(
  ({}: ReventlessCore.Runtime.commandHandlerConfig),
)
let setStateChangesConfig = (~sync=?, ~async=?, ()) => {
  sync->Option.forEach(c => syncStateChangesConfigRef := c)
  async->Option.forEach(c => asyncStateChangesConfigRef := c)
}

let registerConfig = (
  ~eventTopicArn=?,
  ~pluginReadModelTableName=?,
  ~schedulerRoleArn=?,
  ~schedulerQueueArn=?,
  ~schedulerQueueName=?,
  ~appSyncApiId=?,
  ~clonerEnabled=false,
  (),
) =>
  configRef := {
      ?eventTopicArn,
      ?pluginReadModelTableName,
      ?schedulerRoleArn,
      ?schedulerQueueArn,
      ?schedulerQueueName,
      ?appSyncApiId,
      clonerEnabled,
    }

// PluginRuntime_Builder is a functor so that the caller can inject the EventCollectorChannel
// implementation. All other runtime builders hardcode EventCollectorChannel.DynamoDbStream, but
// the Plugin admin handler (EventCollectorEntryPoint) is shared across DCB and aggregate
// plugins which may use different event log backends. The functor keeps the builder generic
// while the concrete instantiation picks the right channel at the platform level.
module Make = (
  EventCollectorChannel: ReventlessCore.EventCollector_Adapter.Channel
    with type runtimeParts = Util.Lambda.runtimeParts,
): (
  ReventlessCore.PluginRuntime_Builder.T
    with type context = PulumiAws.Lambda.context
    and type runtimeParts = Util.Lambda.runtimeParts
    and module EventCollectorChannel = EventCollectorChannel
) => {
  type context = PulumiAws.Lambda.context
  type runtimeParts = Util.Lambda.runtimeParts
  module EventCollectorChannel = EventCollectorChannel

  let registerPluginName = (pluginName: string) =>
    dcbConfigRef := {...dcbConfigRef.contents, pluginName}

  let outputOrPlaceholder = opt =>
    switch opt {
    | Some(v) => v->Pulumi.Output.asInput
    | None => "NOT_AVAILABLE"->Pulumi.Output.make->Pulumi.Output.asInput
    }

  // Synthesises an admin-flavoured eventCollectorContext when no plugin context
  // is registered for this EventCollector. The admin Lambda processes outgoing
  // events of its own Plugin ExtensionPoint and does not consume the auto-
  // included Connect extension (it IS the Plugin EP). The fake pluginDefinition
  // keeps the JSON shape consistent so the entry point can parse uniformly.
  let synthesizeAdminContext = (): ReventlessCore.Plugin_Helpers.eventCollectorContext => {
    let config = configRef.contents
    // Encoded from the one placeholder value, through the same schema the entry
    // point decodes with. It was a hand-written JSON literal, which drifted: the
    // schema gained `dcbEventLog` and `kind` and the literal did not follow.
    let fakePluginDefinitionJson =
      ReventlessCore.Platform_Admin_Structure.internalPluginDefinition
      ->Reventless.Util_Sury.toJsonString(Reventless.Plugin.pluginDefinitionSchema)
      ->Pulumi.Output.make
    let adminEpEventTopicArn = switch config.eventTopicArn {
    | Some(arn) => arn
    | None => Pulumi.Output.make("NOT_AVAILABLE")
    }
    {
      pluginDefinitionJson: fakePluginDefinitionJson,
      // Admin ships no UI-fragment manifest.
      uiFragmentsJson: "null"->Pulumi.Output.make,
      extensionPoints: [
        {
          specModule: ReventlessCore.Plugin_Helpers.adminPluginExtensionPointSpecModule,
          mappingsModule: ReventlessCore.Plugin_Helpers.adminPluginExtensionPointMappingsModule,
          eventTopicArn: adminEpEventTopicArn,
          aggregateNames: [ReventlessCore.PluginSpec.name],
        },
      ],
      extensions: [],
      pluginExtensionPointCmdTopicUrl: Pulumi.Output.make(""),
      publishToAggregates: Dict.make(),
    }
  }

  let forPluginEventCollector: ReventlessCore.Runtime.forEventCollector<
    ReventlessCore.Runtime.effectInvocationHandler<
      EventCollectorChannel.callbackEvent,
      context,
      unit,
      string,
    >,
    ReventlessCore.EventCollector.component,
  > = (~handler as _, ~eventTopics, ~resources, ~memorySize=1024, ~timeout=30, eventCollector) => {
    let resource = eventCollector->ReventlessCore.Component.toPulumiResource
    let name =
      resource.name->ReventlessCore.ComponentType.nameOpt(
        ReventlessCore.EventCollector.componentType,
      )
    let opts = {Pulumi.ComponentResource.parent: resource}
    let config = configRef.contents

    // Extract the SQS queue from the EventCollector channel
    let channel = eventCollector->ReventlessCore.EventCollector_Adapter.channel
    let channelParts: Util.SQS.channelParts = Obj.magic(channel.parts)
    let queue = channelParts.queue

    // B2.3d: if this plugin's DCB log is Postgres-backed, hand its EventCollector
    // SQS queue to the change-feed relay registry. `resource.name` is the plugin
    // component name (`<plugin>Plugin`), so the canonical log_name is
    // `<plugin>DcbEventLog` — the key DcbEventLogStorage_Postgres registered under.
    if DcbBackend.isPostgres() {
      switch resource.name {
      | Some(compName) =>
        let pluginName =
          compName->String.endsWith("Plugin")
            ? compName->String.slice(~start=0, ~end=compName->String.length - 6)
            : compName
        DcbBackend.attachCollectorQueue(
          ~logName=pluginName ++ "DcbEventLog",
          ~url=queue.id,
          ~arn=queue.arn,
        )
      | None => ()
      }
    }

    // Classic Postgres logs: `~eventTopics` is keyed by aggregate name, so each key
    // attaches this plugin's EventCollector queue to exactly the aggregates whose
    // event-log DynamoDB stream the collector would have subscribed on the DynamoDB
    // path (admin's extension-point filtering included).
    if EventLogBackend.isPostgres() {
      eventTopics
      ->Dict.keysToArray
      ->Array.forEach(aggregateName =>
        EventLogBackend.attachCollectorQueue(~aggregateName, ~url=queue.id, ~arn=queue.arn)
      )
    }

    // Pull the per-EventCollector context registered by Plugin_Helpers.connect
    // (plugins) or synthesise an admin one if none registered.
    let context: ReventlessCore.Plugin_Helpers.eventCollectorContext = switch ReventlessCore.Plugin_Helpers.eventCollectorContextRef.contents->Dict.get(
      name,
    ) {
    | Some(ctx) => ctx
    | None => synthesizeAdminContext()
    }

    let envVars: dict<Pulumi.Input.t<string>> = Dict.make()

    // Lambda env vars carry the actual cmd-topic URLs that publishToAggregates
    // points at (HANDLER_CONFIG holds only the env-var names — same indirection
    // PluginExtensionPointEntryPoint uses).
    context.publishToAggregates
    ->Dict.toArray
    ->Array.forEach(((_aggName, queueUrlOutput)) => {
      // Env var name follows the existing convention: PTA_<aggregate>_QUEUE_URL.
      let envVarName = `PTA_${_aggName}_QUEUE_URL`
      // Stored without the start it shares with this function's own queue. Each URL
      // through its own `.apply`, never `Output.all`, and a value that is no URL is
      // passed on as it is: see the note on the aggregate walk further down.
      let shorten = (url: string, own) =>
        typeof(url) === #string ? url->Util_QueueUrl.shorten(~own) : url
      let stored = if Pulumi.Output.isOutput(queueUrlOutput) {
        queue.id->Pulumi.Output.flatMap(own => queueUrlOutput->Pulumi.Output.apply(shorten(_, own)))
      } else if typeof(queueUrlOutput) === #string {
        queue.id->Pulumi.Output.apply(own => (queueUrlOutput->Obj.magic: string)->shorten(own))
      } else {
        queueUrlOutput
      }
      envVars->Dict.set(envVarName, stored->Pulumi.Output.asInput)
    })

    // Outgoing arrays first — resolve EP eventTopicArns, then bundle everything
    // into one Output.apply that builds the JSON.
    let epEventTopicArnsOutput =
      context.extensionPoints
      ->Array.map(ep => ep.eventTopicArn)
      ->Pulumi.Output.all

    // HANDLER_CONFIG no longer carries pluginDefinition — it grew past AWS
    // Lambda's 5120-byte UpdateFunctionConfiguration limit once pluginStructure
    // started landing inline. The full pluginDefinition is shipped as a
    // separate `pluginDefinition.json` asset bundled alongside index.mjs (see
    // the buildCodeArchive call below); the entry point reads it from disk at
    // cold start. Slim HANDLER_CONFIG keeps just the orchestration fields.
    let handlerConfigJson = Pulumi.Output.all([
      queue.id,
      context.pluginExtensionPointCmdTopicUrl->Pulumi.Output.asInput->Obj.magic,
      config.eventTopicArn->outputOrPlaceholder->Obj.magic,
      config.pluginReadModelTableName->outputOrPlaceholder->Obj.magic,
      config.schedulerRoleArn->outputOrPlaceholder->Obj.magic,
      config.schedulerQueueArn->outputOrPlaceholder->Obj.magic,
      config.schedulerQueueName->outputOrPlaceholder->Obj.magic,
      config.appSyncApiId->outputOrPlaceholder->Obj.magic,
      epEventTopicArnsOutput->Pulumi.Output.asInput->Obj.magic,
    ])->Pulumi.Output.apply(values => {
      let queueUrl = values->Array.getUnsafe(0)
      let pluginEpCmdTopicUrl = values->Array.getUnsafe(1)
      let topLevelEventTopicArn = values->Array.getUnsafe(2)
      let rmTable = values->Array.getUnsafe(3)
      let schedRoleArn = values->Array.getUnsafe(4)
      let schedQueueArn = values->Array.getUnsafe(5)
      let schedQueueName = values->Array.getUnsafe(6)
      let appSyncApiId = values->Array.getUnsafe(7)
      let epEventTopicArns: array<string> = Obj.magic(values->Array.getUnsafe(8))

      let dict = Dict.make()
      dict->Dict.set("queueUrl", JSON.Encode.string(queueUrl))
      dict->Dict.set("pluginExtensionPointCmdTopicUrl", JSON.Encode.string(pluginEpCmdTopicUrl))
      dict->Dict.set("eventTopicArn", JSON.Encode.string(topLevelEventTopicArn))
      dict->Dict.set("pluginReadModelTableName", JSON.Encode.string(rmTable))
      dict->Dict.set("appSyncApiId", JSON.Encode.string(appSyncApiId))
      dict->Dict.set("clonerEnabled", JSON.Encode.bool(config.clonerEnabled))
      dict->Dict.set("schedulerRoleArn", JSON.Encode.string(schedRoleArn))
      dict->Dict.set("schedulerQueueArn", JSON.Encode.string(schedQueueArn))
      dict->Dict.set("schedulerQueueName", JSON.Encode.string(schedQueueName))

      // pluginDefinition lives in pluginDefinition.json (see asset bundle
      // below). The entry point reads it via fs.readFileSync at cold start.

      // Pair each EP with its already-resolved eventTopicArn (parallel arrays)
      // BEFORE sorting, so the (ep, arn) pairing survives the reorder. Then
      // sort by ep.specModule for stable JSON output across deploys — without
      // this, push-order drift in upstream Dict iteration produces pointless
      // Lambda env-var "updates" on every `pulumi up`.
      let extensionPointsArr =
        context.extensionPoints
        ->Array.mapWithIndex((ep, i) => (ep, epEventTopicArns->Array.getUnsafe(i)))
        ->Array.toSorted(((a, _), (b, _)) => String.compare(a.specModule, b.specModule))
        ->Array.map(((ep, eventTopicArn)) => {
          let entryDict = Dict.make()
          entryDict->Dict.set("specModule", JSON.Encode.string(ep.specModule))
          entryDict->Dict.set("mappingsModule", JSON.Encode.string(ep.mappingsModule))
          entryDict->Dict.set("eventTopicArn", JSON.Encode.string(eventTopicArn))
          entryDict->Dict.set(
            "aggregateNames",
            ep.aggregateNames->Array.map(JSON.Encode.string)->JSON.Encode.array,
          )
          JSON.Encode.object(entryDict)
        })
      dict->Dict.set("extensionPoints", JSON.Encode.array(extensionPointsArr))

      let connectExtensionValue = switch context.connectExtension {
      | Some(ce) =>
        let ceDict = Dict.make()
        ceDict->Dict.set("specModule", JSON.Encode.string(ce.specModule))
        ceDict->Dict.set("mappingsModule", JSON.Encode.string(ce.mappingsModule))
        ceDict->Dict.set("extensionPointName", JSON.Encode.string(ce.extensionPointName))
        JSON.Encode.object(ceDict)
      | None => JSON.Encode.null
      }
      dict->Dict.set("connectExtension", connectExtensionValue)

      // User-declared extensions — one entry per merged extension group.
      // Each entry carries enough metadata for the bundled handler to
      // dynamic-import the spec / mapping modules and filter the top-level
      // publishToAggregates map down to the subset this extension actually uses.
      // Sort by extension name so the serialized JSON is stable across deploys.
      let extensionsArr =
        context.extensions
        ->Array.toSorted((a, b) => String.compare(a.name, b.name))
        ->Array.map(ext => {
          let entryDict = Dict.make()
          entryDict->Dict.set("name", JSON.Encode.string(ext.name))
          entryDict->Dict.set("specModule", JSON.Encode.string(ext.specModule))
          entryDict->Dict.set("mappingsModule", JSON.Encode.string(ext.mappingsModule))
          entryDict->Dict.set("delegateModule", JSON.Encode.string(ext.delegateModule))
          entryDict->Dict.set("extensionPointName", JSON.Encode.string(ext.extensionPointName))
          entryDict->Dict.set(
            "aggregateNames",
            ext.aggregateNames->Array.map(JSON.Encode.string)->JSON.Encode.array,
          )
          JSON.Encode.object(entryDict)
        })
      dict->Dict.set("extensions", JSON.Encode.array(extensionsArr))

      // publishToAggregates lives in queueUrls.json (see the asset bundle below).
      // It is one entry per target, so it grows with the plugin, and together with
      // the PTA_ vars it names it carried the catalog EventCollector past Lambda's
      // 4KB environment ceiling. Only the map moves: it is built from
      // Dict.keysToArray, so it holds no Pulumi Output and can be serialized here.
      // The URLs themselves cannot follow — see the note on the aggregate walk
      // further down.

      let json = JSON.Encode.object(dict)->JSON.stringify
      // The PTA_ vars are the rest of this Lambda's environment and the half
      // that grows with the plugin. Their names are known here; their values
      // are still Outputs, so the budget check estimates those.
      let queueUrlKeys =
        context.publishToAggregates
        ->Dict.keysToArray
        ->Array.map(n => `PTA_${n}_QUEUE_URL`)
      Util_LambdaEnvBudget.check(
        ~lambdaName=name,
        ~handlerConfigJson=json,
        ~outputValuedKeys=queueUrlKeys,
        ~outputValueAllowance=Util_LambdaEnvBudget.queueNameAllowance,
      )
      json
    })
    envVars->Dict.set("HANDLER_CONFIG", handlerConfigJson->Pulumi.Output.asInput)

    // User-extension packages: each merged extension entry contributes three
    // module specifiers (EP spec, user mapping file, delegate spec). Extract
    // their npm package names and resolve to package roots so buildCodeArchive
    // can include them in the asset zip — the bundled entry point then
    // dynamic-imports each module at cold start. Admin path has no
    // extensions, so packageDirs stays empty and the asset matches the
    // pre-extension-wiring shape.
    let packageDirs: dict<string> = Dict.make()
    let addPackageFor = spec => {
      let pkgName = Util_Bundle.extractPackageName(spec)
      packageDirs->Dict.set(pkgName, Util_Bundle.resolvePackageRoot(pkgName))
    }
    context.extensions->Array.forEach(ext => {
      [ext.specModule, ext.mappingsModule, ext.delegateModule]->Array.forEach(addPackageFor)
    })
    // Outgoing EPs: the entry point dynamic-imports ep.specModule and
    // ep.mappingsModule at cold start (EventCollectorEntryPoint.mjs).
    // Without this walk the EP spec package (e.g. <plugin>-spec) is missing
    // from the asset zip even though HANDLER_CONFIG references it, and the
    // Lambda crashes with MODULE_NOT_FOUND before any event is processed.
    context.extensionPoints->Array.forEach(ep =>
      ep->extensionPointModules->Array.forEach(addPackageFor)
    )
    // The auto-included PluginConnectExtension entry is also dynamic-imported
    // at cold start. Its modules live in reventless-infra / reventless-core,
    // which are explicitly bundled below — walking it here is defensive but
    // costs nothing once those entries dedupe in packageDirs.
    switch context.connectExtension {
    | Some(ce) => [ce.specModule, ce.mappingsModule]->Array.forEach(addPackageFor)
    | None => ()
    }
    // Bundle the framework packages alongside the entry point so the deployed
    // Lambda picks up uncommitted local changes without waiting for the Lambda
    // Layer rebuild (the layer fetches @reventlessdev/reventless-* from GitHub
    // Packages, not the local pnpm workspace). Mirrors the DCB asset pattern in
    // forDcbCommandTopic below. Slightly larger function bundle in exchange
    // for matching dev/CI source.
    packageDirs->Dict.set(
      "@reventlessdev/reventless-aws",
      Util_Bundle.resolvePackageRoot("@reventlessdev/reventless-aws"),
    )
    packageDirs->Dict.set(
      "@reventlessdev/reventless-core",
      Util_Bundle.resolvePackageRoot("@reventlessdev/reventless-core"),
    )

    // pluginDefinition.json must resolve before the asset zip is built;
    // wrap the bundle in an Output.apply over the Output<string>. The
    // resulting Output<codeArchive> threads through to makeFromCodeAsset's
    // Archive.t / string args via Obj.magic — Pulumi's TS API accepts
    // Output<Archive.t> wherever it accepts Archive.t, and Pulumi.Input.make
    // is identity at runtime, so the Output unwraps correctly inside the
    // Lambda Function args.
    let bundleOutput =
      (context.pluginDefinitionJson, context.uiFragmentsJson)
      ->Pulumi.Output.all2
      ->Pulumi.Output.apply(((pluginDefinitionJson, uiFragmentsJson)) => {
        let extraStringAssets = Dict.make()
        extraStringAssets->Dict.set("pluginDefinition.json", pluginDefinitionJson)
        // target name → the env var holding that target's queue URL. The
        // indirection stays (the URLs are Outputs this builder must not resolve
        // in bulk); only the naming map moves out of HANDLER_CONFIG.
        let nameMap = (names: array<string>, prefix: string) => {
          let d = Dict.make()
          names
          ->Array.toSorted(String.compare)
          ->Array.forEach(n => d->Dict.set(n, JSON.Encode.string(`${prefix}_${n}_QUEUE_URL`)))
          JSON.Encode.object(d)
        }
        let queueUrlsDict = Dict.make()
        queueUrlsDict->Dict.set(
          "publishToAggregates",
          nameMap(context.publishToAggregates->Dict.keysToArray, "PTA"),
        )
        extraStringAssets->Dict.set(
          "queueUrls.json",
          JSON.Encode.object(queueUrlsDict)->JSON.stringify,
        )
        // The UI-fragment manifest no longer rides pluginDefinition — ship it as
        // its own asset ("null" for plugins without a UI) so the bundled Connect
        // extension can emit RegisterUiFragment in the handshake answer.
        extraStringAssets->Dict.set("uiFragments.json", uiFragmentsJson)
        Util_Bundle.buildCodeArchive(
          // Path string, not a module reference — a rename that misses this stays green
          // at build time and fails at bundle time or Lambda cold start.
          ~entryPointModule="@reventlessdev/reventless-aws/src/adapter/Runtime/EventCollectorEntryPoint.mjs",
          ~packageDirs,
          ~extraStringAssets,
        )
      })
    let codeOutput = bundleOutput->Pulumi.Output.apply(b => b.code)
    let sourceCodeHashOutput = bundleOutput->Pulumi.Output.apply(b => b.sourceCodeHash)

    let runtime = RuntimeEnvironment_Lambda.makeFromCodeAsset(
      ~name,
      ~unitKind=ReventlessCore.Monitoring.EventCollector,
      ~componentKind=ReventlessCore.ComponentType.EventCollector,
      ~code=codeOutput->Obj.magic,
      ~sourceCodeHash=sourceCodeHashOutput->Obj.magic,
      ~envVars,
      ~memorySize,
      ~timeout,
      ~opts,
    )
    let _connectResources = EventCollectorChannel.connect(
      ~name,
      ~channelSpecs=[
        {
          channel: eventCollector->ReventlessCore.EventCollector_Adapter.channel,
          eventTopics,
          resources,
        },
      ],
      ~runtime,
      ~opts,
    )

    // Not the resource, and not one of its identifiers: both are known before the
    // update lands, so either opens the gate while the collector is still serving
    // the previous bundle — and the re-detect that follows is answered with the
    // previous definition. `updateLanded` depends on the one property that cannot
    // be known early.
    eventCollectorReadyRef := runtime.parts.lambda->Util_Lambda.updateLanded

    // Admin-only cross-plugin SNS subscription permissions. The admin EC
    // Lambda's manageSubscriptions hook (Phase 3 Step 1) creates SNS
    // subscriptions at runtime as plugins connect/disconnect; that needs
    // sns:Subscribe / sns:Unsubscribe / sns:ListSubscriptionsByTopic on every
    // plugin's EP event topic. Detected via the same context lookup used to
    // synthesize the admin-flavoured handler config: no registered context
    // for this EventCollector name => admin path. Per-plugin EC Lambdas have
    // a registered context and stay on the narrow IAM perimeter from
    // EventCollectorChannel_Helpers.connectLambda.
    let isAdminEventCollector =
      ReventlessCore.Plugin_Helpers.eventCollectorContextRef.contents
      ->Dict.get(name)
      ->Option.isNone
    if isAdminEventCollector {
      let _ = PulumiAws.IAM.RolePolicy.make(
        ~name=`${name}-snsManageSubs`,
        ~args={
          policy: PulumiAws.PolicyDocument.make(
            ~id=`${name}SnsManageSubsPolicy`,
            ~statements=[
              {
                sid: "AllowAdminManageCrossPluginSnsSubscriptions",
                effect: Allow,
                actions: Actions([
                  "sns:Subscribe",
                  "sns:Unsubscribe",
                  "sns:ListSubscriptionsByTopic",
                  "sns:GetSubscriptionAttributes",
                ]),
                resources: AllResources,
              },
              // mkUpdateApiSchema runs on each Connect/Disconnect alongside
              // manageSubscriptions — pushes the stitched SDL to AppSync via
              // StartSchemaCreation. AppSync requires both the API-level
              // appsync:StartSchemaCreation and appsync:GetSchemaCreationStatus
              // permissions on the deployed API. GetIntrospectionSchema backs the
              // shrink-guard circuit breaker, which reads the live schema before
              // pushing to detect (and refuse) a catastrophic field-count drop.
              {
                sid: "AllowAdminStartSchemaCreation",
                effect: Allow,
                actions: Actions([
                  "appsync:StartSchemaCreation",
                  "appsync:GetSchemaCreationStatus",
                  "appsync:GetIntrospectionSchema",
                ]),
                resources: AllResources,
              },
            ],
          )
          ->PulumiAws.PolicyDocument.toJsonString
          ->Pulumi.Input.make,
          role: runtime.parts.lambdaRole.id->Pulumi.Output.asInput,
        },
      )

      // manageSubscriptions / reconcileSubscriptionsOnce / forwardCommand all
      // Scan the Plugin RM table to find connected peers + route forwarded
      // commands. The Plugin RM is owned by a separate ReadModel EC, so the
      // admin EC's default IAM policy does not include any DynamoDB perms on
      // it. Grant Scan only — the admin EC never writes here, projections
      // happen on the dedicated RM Lambda.
      switch config.pluginReadModelTableName {
      | Some(rmTableOutput) =>
        let policyJson = rmTableOutput->Pulumi.Output.apply(tableName =>
          PulumiAws.PolicyDocument.make(
            ~id=`${name}PluginRmScanPolicy`,
            ~statements=[
              {
                sid: "AllowAdminScanPluginRm",
                effect: Allow,
                actions: Actions(["dynamodb:Scan"]),
                resources: Resource("arn:aws:dynamodb:*:*:table/" ++ tableName),
              },
            ],
          )->PulumiAws.PolicyDocument.toJsonString
        )
        let _ = PulumiAws.IAM.RolePolicy.make(
          ~name=`${name}-pluginRmScan`,
          ~args={
            policy: policyJson->Pulumi.Output.asInput,
            role: runtime.parts.lambdaRole.id->Pulumi.Output.asInput,
          },
        )
      | None => ()
      }
    }

    // Plugin EC sqs:SendMessage grants on the aggregate / StateChangeSlice
    // command-topic queues that user extensions publish to. The default
    // AllowLambdaSendSQS only covers PlatformPluginExtPointCmdTopic (added because
    // the auto-included Connect extension publishes there), so without this
    // grant every cross-plugin extension's first command publish fails with
    // IAM AccessDenied (e.g. Catalog's Orders_Extension → RecordProductDemand).
    //
    // We deliberately walk context.extensions[].aggregateNames rather than
    // Dict.valuesToArray over context.publishToAggregates: the dict is
    // declared as dict<Output<string>> but Plugin_Builder.res:322 also writes
    // Output<publishJsons> (function values) under DCB slice names — the type
    // is a polite lie, and the function-valued entries make a blanket .apply
    // over the values blow up at preview with "queueUrlOutput.apply is not a
    // function". Iterating extensions limits us to the names extensions
    // actually target, which are always backed by real URL Outputs in the
    // dict (mergedAggregateUrls / aggregateQueueUrls — Plugin_Builder.res:629).
    let aggregateNameSet = Dict.make()
    context.extensions->Array.forEach(ext =>
      ext.aggregateNames->Array.forEach(aggName => aggregateNameSet->Dict.set(aggName, ()))
    )
    // One RolePolicy per extension target, each derived through a SINGLE
    // `.apply` on that target's queue-URL Output. `Pulumi.Output.all` is
    // deliberately NOT used here: the DCB slice's URL is an `.apply`-lifted
    // Output (Dcb_Builder reads the queue id via `operations.apply(_ =>
    // resources[0].id)`), and `Pulumi.Output.all` mis-resolves such lifted
    // Outputs to the `{BS_PRIVATE_NESTED_SOME_NONE: 0}` sentinel (both at
    // preview and up) while a direct `.apply` on the same Output resolves the
    // real URL — verified by deploying both variants. RolePolicy creation
    // happens at TOP LEVEL: calling `RolePolicy.make` inside a
    // `Pulumi.Output.apply` callback does not reliably register the resource
    // (the previous inside-apply variant existed on no collector role in the
    // account). Dict values are heterogeneous at runtime — plain resolved URL
    // strings for aggregate targets, Outputs for DCB-slice targets; anything
    // else is skipped. Inside the apply a non-string URL falls back to a
    // benign placeholder ARN so the policy document stays valid (IAM rejects
    // empty Resource entries with MalformedPolicyDocument).
    // See docs/analysis/ec-publish-to-aggregates-grant-broken.md.
    aggregateNameSet
    ->Dict.keysToArray
    ->Array.forEach(aggName => {
      let urlOutput = switch context.publishToAggregates->Dict.get(aggName) {
      | Some(o) if Pulumi.Output.isOutput(o) => Some(o)
      | Some(o) if typeof(o) === #string => Some(Pulumi.Output.make((o->Obj.magic: string)))
      | _ => None
      }
      switch urlOutput {
      | Some(urlOutput) =>
        let policyJson = urlOutput->Pulumi.Output.apply(url => {
          let arn = if typeof(url) === #string {
            // queue URL → ARN: https://sqs.<region>.amazonaws.com/<acct>/<name>
            //                → arn:aws:sqs:<region>:<acct>:<name>
            switch url->String.split("/") {
            | [_, _, host, acct, name] =>
              let region = host->String.split(".")->Array.get(1)->Option.getOr("eu-west-1")
              `arn:aws:sqs:${region}:${acct}:${name}`
            | _ => url
            }
          } else {
            "arn:aws:sqs:eu-west-1:000000000000:reventless-unresolved-cmd-topic"
          }
          PulumiAws.PolicyDocument.make(
            ~id=`${name}Pta${aggName}Policy`,
            ~statements=[
              {
                sid: "AllowEcPublishToAggregateCmdTopic",
                effect: Allow,
                actions: Action("sqs:SendMessage"),
                resources: Resource(arn),
              },
            ],
          )->PulumiAws.PolicyDocument.toJsonString
        })
        let _ = PulumiAws.IAM.RolePolicy.make(
          ~name=`${name}-pta-${aggName}`,
          ~args={
            policy: policyJson->Pulumi.Output.asInput,
            role: runtime.parts.lambdaRole.id->Pulumi.Output.asInput,
          },
        )
      | None => ()
      }
    })
  }

  let forPluginHeartbeat: ReventlessCore.Runtime.forComponent<
    ReventlessCore.Runtime.invocationHandler<unit, context, unit>,
    runtimeParts,
    ReventlessCore.Heartbeat.component,
  > = (~handler as _, ~connect, ~memorySize=1024, ~timeout=30, heartbeat) => {
    let hbConfig = heartbeatConfigRef.contents
    switch hbConfig.epQueueUrl {
    | None =>
      log.warn(~comp="PluginRuntime_Builder", "forPluginHeartbeat skipped (no EP queue URL)")
    | Some(epQueueUrl) =>
      let resource = heartbeat->ReventlessCore.Component.toPulumiResource
      let name =
        resource.name->ReventlessCore.ComponentType.nameOpt(ReventlessCore.Heartbeat.componentType)
      let opts = {Pulumi.ComponentResource.parent: resource}

      let envVars: dict<Pulumi.Input.t<string>> = Dict.make()
      envVars->Dict.set("EP_QUEUE_URL", epQueueUrl->Pulumi.Output.asInput)
      envVars->Dict.set("PLUGIN_ID", hbConfig.pluginId->Pulumi.Output.make->Pulumi.Output.asInput)
      envVars->Dict.set(
        "HEARTBEAT_TIMEOUT",
        hbConfig.heartbeatTimeout->Int.toString->Pulumi.Output.make->Pulumi.Output.asInput,
      )

      // Static re-export from Layer entry point — no esbuild, no user packages
      let {code, sourceCodeHash} = Util_Bundle.buildCodeArchive(
        ~entryPointModule="@reventlessdev/reventless-aws/src/adapter/Runtime/HeartbeatEntryPoint.res.mjs",
        ~packageDirs=Dict.make(),
        ~readsAppEvents=false,
      )

      let runtime = RuntimeEnvironment_Lambda.makeFromCodeAsset(
        ~name,
        ~unitKind=ReventlessCore.Monitoring.Scheduler,
        ~componentKind=ReventlessCore.ComponentType.Scheduler,
        ~code,
        ~sourceCodeHash,
        ~envVars,
        ~memorySize,
        ~timeout,
        ~opts,
      )
      connect(~runtime)
    }
  }

  // Thin delegator: supplies the registered slice paths + per-flavor config to
  // the build in StateChangeSliceRuntime_Builder_Single (kept as a named file so
  // it sits alongside StateViewSliceRuntime_Builder_Single, rather than buried
  // here). Merges slice module paths: auto-registered (from moduleUrl) + manually
  // registered (from registerDcbConfig).
  let forDcbCommandTopic: ReventlessCore.Runtime.forComponent<
    ReventlessCore.Runtime.effectInvocationHandler<'callbackEvent, context, unit, string>,
    runtimeParts,
    ReventlessCore.CommandTopic.component<'op>,
    // `~memorySize`/`~timeout` carry the per-component runtime floor (max across
    // this shared Lambda's StateChangeSlices' plugin.json overrides, 0 if none),
    // folded with the per-flavor commandHandlerConfig in the build below.
  > = (~handler as _, ~connect, ~memorySize=0, ~timeout=0, dcbCommandTopic) => {
    let dcbConfig = dcbConfigRef.contents
    let slicePaths =
      registeredSliceModulePaths
      ->Array.concat(dcbConfig.stateChangeSliceModulePaths)
      ->Array.map(({specPath, decisionPath}) => (specPath, decisionPath))
    // Drop registrations that never received their module paths (a bare
    // audit-table registration with no matching spec functor — shouldn't happen,
    // but keeps a half-registered slice out of HANDLER_CONFIG).
    let inboundSlices =
      registeredInboundSlices
      ->Dict.valuesToArray
      ->Array.filterMap(reg =>
        reg.specPath == ""
          ? None
          : Some(
              (
                {
                  StateChangeSliceRuntime_Builder_Single.specPath: reg.specPath,
                  translationPath: reg.translationPath,
                  auditTableName: reg.auditTableName,
                }: StateChangeSliceRuntime_Builder_Single.inboundSlicePaths
              ),
            )
      )
    // The stash follows a declaration: handed and granted only where a door says it
    // needs one, and the platform provisions it.
    let stashDeclared =
      stashProvisioned() &&
      registeredInboundSlices
      ->Dict.valuesToArray
      ->Array.some(reg => reg.capabilityNeeds->Array.includes(Stash))
    StateChangeSliceRuntime_Builder_Single.forDcbCommandTopic(
      ~slicePaths,
      ~inboundSlices,
      ~stashDeclared,
      ~stashTable=stashTable(),
      ~stashArn=stashArn(),
      ~doorEnv=capabilityEnv()->Array.filter(((name, _)) => doorSettings->Array.includes(name)),
      ~webhookSecrets=?webhookSlices->Array.length > 0 ? Some(webhookSecrets) : None,
      ~onWebhookUrl=url => webhookUrlRef := url,
      ~dcbTableName=dcbConfig.dcbTableName,
      ~pluginName=dcbConfig.pluginName,
      ~syncConfig=syncStateChangesConfigRef.contents,
      ~asyncConfig=asyncStateChangesConfigRef.contents,
      ~sliceMemoryFloor=memorySize,
      ~sliceTimeoutFloor=timeout,
      ~connect,
      dcbCommandTopic,
    )
  }

  let finish = () => ()
}
