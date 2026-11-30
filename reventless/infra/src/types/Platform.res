// Platform module type — abstract factory interface for platform-agnostic component assembly.
//
// Lives in reventless-infra so application plugin assembly code can depend on
// reventless-infra. The concrete implementation in reventless-aws satisfies this type.
//
// Usage pattern:
//
//   // app/MyPlugin.res — imports reventless-infra
//   module Make = (Platform: ReventlessInfra.Platform.T) => {
//     module MyAggregate = Platform.Aggregate.Make(MySpec, MyDecision, MyMappings)
//     module MyReadModel = Platform.ReadModel.Make(MyRmSpec, MyMappings)
//     // ...
//   }
//
//   // index.res — Composition Root; the only file that imports reventless-aws
//   module Platform = ReventlessAws.Platform.Make(Config)
//   module App = MyPlugin.Make(Platform)

// Type alias for admin extension points dict — defined at file scope so it
// remains accessible inside module type T even though T re-declares
// `module ExtensionPoint` with a different local type, which would otherwise
// shadow the package-level ExtensionPoint.outputs.
// Type alias so `deployPlugin` can reference `Plugin.outputs` inside module type T,
// where `module Plugin: Plugin.T` shadows the package-level Plugin module.
/**
Abstract factory interface for creating Reventless components without coupling
application code to a specific infrastructure provider.

Inject a `Platform.T` module (e.g. `ReventlessAws.Platform.Make(Config)`) at
the composition root, and use its nested `Make` functors everywhere else.

@example
```rescript
// CatalogPlugin.res — depends on reventless-infra
module Make = (Platform: Platform.T) => {
  module CategoryAggregate = Platform.Aggregate.Make(
    Category,
    CategoryDecision,
    NoEventMappings.Make(Category),
  )
  module CategoryReadModel = Platform.ReadModel.Make(CategoriesReadModel, CategoryMappings)
}

// index.res — the only file that imports reventless-aws
module Platform = ReventlessAws.Platform.Make(AwsConfig)
module App = CatalogPlugin.Make(Platform)
```
*/
type pluginOutputs = Plugin.outputs

// A storage bucket a deployment declares to be served read-only to the UI under
// a path prefix on the UI's own public origin, while the bucket stays private
// (CDN-only read). These four fields are the minimal handle any CDN front needs;
// the app owns the bucket's lifecycle and creation. Defined at file scope so it
// is a single shared nominal type across the concrete Platform implementations
// (AWS fronts it via CloudFront; in-memory ignores it).
type servedBucket = {
  // Stable stem for the CDN origin id and the per-bucket resource names. Distinct
  // from the prefixes because a bucket can serve several of them.
  id: string,
  // Every path prefix served from this bucket. A list rather than a single value
  // because a shared-layout stack puts several declared stores in one bucket, and
  // a bucket may carry only ONE bucket policy — a per-prefix policy would have
  // the second store silently overwrite the first store's CloudFront read grant,
  // which deploys green and 404s half the objects. One entry per bucket makes
  // that unrepresentable.
  prefixes: array<string>,
  bucketId: Pulumi.Input.t<string>,
  bucketArn: Pulumi.Input.t<string>,
  bucketRegionalDomainName: Pulumi.Input.t<string>,
}

// A provisioned object store, as returned by the framework's object-store
// capability helper. Carries every handle the platform needs to both write to
// the store (presigned PUTs against `bucketName`) and serve it read-only from
// the UI's origin — so the deployment hands over one value instead of restating
// the bucket three times in three shapes.
type objectStore = {
  bucketName: Pulumi.Input.t<string>,
  bucketId: Pulumi.Input.t<string>,
  bucketArn: Pulumi.Input.t<string>,
  bucketRegionalDomainName: Pulumi.Input.t<string>,
  // The prefix this store's object keys are rooted at, and therefore the path
  // it must be served under for a minted `/{key}` ref to resolve. Written once
  // here and read by both the mint side (the presign service) and the serve
  // side (the CDN behavior), so the two cannot disagree — the property the
  // single served prefix already had, now carried per store.
  //
  // Rooting keys at the store name in *every* layout is what keeps a stored ref
  // independent of whether the store got its own bucket or a prefix inside a
  // shared one. Refs live in an append-only log; one that encoded its bucket
  // layout would be unrewritable and environment-specific.
  keyPrefix: string,
}

/**
A capability a deployment declares it needs.

A real variant rather than a string pair so the platform and the plugin stacks
reference one nominal type, and so the compiler finds every consumer when the
set grows.

`ObjectStore`'s identity is `(plugin, store)`: two plugins that happen to pick
the same store name get two stores. That mirrors how a field's declaration is
read — an unqualified `@storageRef("productImages")` means *this* plugin's
store, and reaching another plugin's store is the qualified form.
*/
type capability =
  | ObjectStore({plugin: string, store: string})
  | Geocoding
  | Messaging
  | IdentityProvider
  | Stash
  | PersonCheck

// A provisioned geocoding place index, as returned by the framework's geocoding
// capability helper. A record rather than a bare name so the handle can grow
// (ARN, data source) without moving every call site.
/** One plugin's slice of the baked manifest. `views` / `commands` / `derived`
    unset ⇒ every public component of that kind; set ⇒ exactly the named ones.
    An include-list rather than an exclude-list, so a component added later
    has to be opted in and cannot silently widen a curated shell's surface.
    A name that matches nothing fails the deploy naming it — a silent no-op
    here produces a missing page no log explains.

    `derived` curates the pages a shell builds ACROSS a plugin's views rather
    than from any one of them — the dashboard, the lifecycle diagrams, the
    canvases, the schedulers. They belong here for the reason the views do:
    they are surfaces an audience either has or does not, and a deployment that
    curated the views a lifecycle page is drawn from and still got the page
    would have curated nothing. Kinds rather than page names, because what a
    canvas is CALLED is resolved in the browser from the hints and the modes
    that deployment registered, and a server validating names it cannot know
    would fail deploys over a spelling only the shell can check.

    The vocabulary is `Platform_BakedManifest.derivedKinds`. */
type bakedManifestSelection = {
  plugin: string,
  views?: array<string>,
  commands?: array<string>,
  derived?: array<string>,
}

/** Declaration for the baked component manifest — the static JSON a shell
    reads instead of calling the admin-gated `Platform_ComponentDefinitions`.
    The deployment declares WHAT TO INCLUDE, not what to write: the content is
    derived from the registered plugins' structures, which only the framework
    knows.

    Unset ⇒ no file written ⇒ a shell configured for it 404s and any existing
    deployment is byte-identical to today. This is curation (what exists for
    this deployment's audience), never authorization (what this caller may
    do) — the server-side gate on every query and mutation is untouched. */
/** One audience's surface, selected the same way the default one is.

    A deployment serving several audiences from one domain curates each of them
    separately rather than publishing the union and leaning on server-side
    authorization to make the extra entries merely useless. `group` is the
    caller group this journey serves; the shell picks by the role the caller is
    acting as. */
/** The languages a deployment offers its viewers and where its catalogues come from.

    `sources` are directories holding one `<lang>.json` per language: core's `i18n/` (the
    `reventless-spec` package's, its value types' words), each extension's, each plugin's, then
    the app's own overrides, a later source winning a key over an earlier one. A language a
    source has no file for is skipped in that source. */
type i18n = {
  /** The language a viewer reads when nothing of theirs matches; joins `offered` if missing. */
  default: string,
  offered: array<string>,
  /** How German addresses the reader: `"Sie"` (the default) or `"du"`. */
  register?: string,
  sources: array<string>,
}

type bakedJourney = {
  group: string,
  /** What a switcher calls this journey. Defaults to the group's own name. */
  label?: string,
  components: array<bakedManifestSelection>,
  /** Defaults to a per-group file name beside `config.json`. */
  key?: string,
}

type bakedManifest = {
  /** The default journey — what a caller matching no declared `journeys` entry
      gets. Not only backward compatibility: the in-memory platform's no-bearer
      identity carries a group no deployment declares, so without a default a
      local dev session without a login would match nothing and render an empty
      shell. */
  components: array<bakedManifestSelection>,
  /** Defaults to `component-manifest.json`, written beside `config.json`. */
  key?: string,
  /** Per-audience surfaces beside the default one. Unset ⇒ one file, exactly as
      before. Curation, never authorization: leaving a component out of a journey
      keeps it out of that role's menu and makes it no less callable. */
  journeys?: array<bakedJourney>,
}

type geocoderIndex = {indexName: Pulumi.Input.t<string>}

/**
A provisioned messaging sender, as returned by the framework's messaging
capability helper.

`emailSender` is the verified address messages are sent *from* — a provider-side
identity, not something an application picks per message, which is why it is a
deploy-time handle rather than a field on `Messaging.message`. Absent when the
deployment provisions no email channel. It carries the whole `From:` header, so
a deployment that configured a display name has it here rather than at the send.

The channel set is derived from which senders are present rather than declared
beside them, so a handle carrying no sender at all cannot claim a channel.

`smsSender` is the origination number or sender id, on the same terms — with the
difference that **no transport reads it yet**. It is carried so a stack can state
the number where the other senders live, and so the field exists before the
backend that needs it; the SMS channel appears when that backend does, not when
this is set. A channel claimed ahead of its transport would collect preferences
that silently deliver nothing, which is the failure the derived channel set above
exists to prevent.

`emailProvider` names the transport behind the email sender — the value a runtime
reads to decide which backend to build. Per channel, like the senders themselves:
an SMS transport is a separate choice, and one key for both would make choosing a
mail sink also choose how texts go out. On the handle rather than resolved separately at
each end, so the address and the thing that will send it are provisioned as one
answer: a platform that read the choice from config itself could disagree with
the helper that read the address.
*/
type messagingSender = {
  emailSender?: Pulumi.Input.t<string>,
  smsSender?: Pulumi.Input.t<string>,
  emailProvider?: Pulumi.Input.t<string>,
}

// Options for the shell's map view mode. Written to config.json flat, beside
// `viewModes`, because that is where the shell reads them; carried on the arm
// here so a style set with the map off is unrepresentable.
type mapOptions = {
  // Map style URL. Unset ⇒ the mode's built-in demo tiles, which is the honest
  // default for an example; a real style is an account and a bill.
  style?: string,
}

// Options for the shell's graph view mode. Flat on the wire for the same reason
// as `mapOptions`.
type graphOptions = {
  // Graph layout algorithm. Unset ⇒ the mode's default.
  layout?: string,
}

/**
An optional view mode the deployed shell loads at boot.

A closed variant rather than the wire's `array<string>` because a mode is looked
up by name in the shell's registry: a misspelled or renamed mode type-checks,
deploys, and yields an app with the feature silently absent. The cost is real
and accepted — a mode that ships in the UI repo cannot be turned on until this
variant grows an arm and core releases.

`Map` turns on *both* halves of the map feature: the map view mode and the
map-backed geo-point command input are registered by the same `init`.
*/
type viewMode =
  | Map(mapOptions)
  | Graph(graphOptions)

// The wire spelling of a mode, owned in one place so the variant and the string
// the shell matches on cannot drift apart.
let viewModeToString = (mode: viewMode) =>
  switch mode {
  | Map(_) => "map"
  | Graph(_) => "graph"
  }

// Module type alias so StateViewSliceStream can reference the component T
// without being confused by the `module StateViewSlice` declaration inside T.
module type StateViewSliceComponentT = StateViewSlice.T

// Same trick for ReadModelStream: the nested `module ReadModel` declaration
// inside T shadows the package-level ReadModel for later declarations, so
// reference its component T through this file-scope alias.
module type ReadModelComponentT = ReadModel.T

module type T = {
  /** Platform-specific API type (e.g. `Types.AppSync.api` for AWS, `unit` for in-memory). */
  type api

  /** Platform-specific role type (e.g. `Types.AppSync.role` for AWS, `unit` for in-memory). */
  type role

  /** The platform's API instance — used by bundled DCB slice builders that need
      to create QueryDb resolvers inside the Platform functor. */
  let api: api

  /** The platform's API role instance — used alongside `api` for QueryDb resolvers. */
  let apiRole: role

  /** Factory for event-sourced aggregate components. */
  module Aggregate: {
    module Make: (
      Spec: Reventless.Aggregate.Spec,
      Decision: Reventless.Decision.T with module Spec := Spec,
      EventMappings: EventMapper.Mappings with module Target := Spec,
    ) => (Aggregate.T with type api = api)
    /** Async variant — uses FIFO channel, returns `CommandPending`. */
    module MakeAsync: (
      Spec: Reventless.Aggregate.Spec,
      Decision: Reventless.Decision.T with module Spec := Spec,
      EventMappings: EventMapper.Mappings with module Target := Spec,
    ) => (Aggregate.T with type api = api)
  }

  /** Factory for read model (query-side projection) components. */
  module ReadModel: {
    module Make: (
      Spec: Reventless.ReadModel.Spec,
      Mappings: Reventless.Projection.Mappings with module Target := Spec,
    ) => (ReadModel.T with module Spec = Spec and type api = api and type role = role)
  }

  /** Factory for stream-enabled read model components — identical to `ReadModel`
      but the QueryDb table has a DynamoDB Stream so the platform wires a
      `StateTopic` Lambda that pushes row changes to the AppSync Events API
      (Source B subscriptions / AutoUI live updates). In-memory: same as
      `ReadModel` (no streams). */
  module ReadModelStream: {
    module Make: (
      Spec: Reventless.ReadModel.Spec,
      Mappings: Reventless.Projection.Mappings with module Target := Spec,
    ) => (ReadModelComponentT with module Spec = Spec and type api = api and type role = role)
  }

  /** Factory for extension point components (single mapping). */
  module ExtensionPoint: {
    module Make: (Mapping: ExtensionPointMapping.Mapping) => ExtensionPoint.T

    /** Two-mapping variant — merges per-slice EP mappings. */
    module Make2: (
      Mapping1: ExtensionPointMapping.Mapping,
      Mapping2: ExtensionPointMapping.Mapping with module ExtensionPoint = Mapping1.ExtensionPoint,
    ) => ExtensionPoint.T

    /** Three-mapping variant — merges per-slice EP mappings. */
    module Make3: (
      Mapping1: ExtensionPointMapping.Mapping,
      Mapping2: ExtensionPointMapping.Mapping with module ExtensionPoint = Mapping1.ExtensionPoint,
      Mapping3: ExtensionPointMapping.Mapping with module ExtensionPoint = Mapping1.ExtensionPoint,
    ) => ExtensionPoint.T

    /** Multi-mapping variant with full control over name and mappings array. */
    module MakeMulti: (
      Spec: ExtensionPointMapping.Spec,
      Mappings: ExtensionPoint.Mappings with module Spec := Spec,
    ) => ExtensionPoint.T
  }

  /** Factory for extension blueprints (single mapping).
      Returns a blueprint — not a built component. `Plugin.make` builds it,
      using the plugin name for the extension's component name and auto-merging
      blueprints that target the same extension point. */
  module Extension: {
    module Make: (Mapping: ExtensionMapping.Mapping) => Extension.Blueprint
  }

  /** Factory for task (background job / S3 trigger) components. */
  module Task: {
    module Make: (Spec: Task.Spec) => (Task.T with module Spec = Spec)
  }

  /** Ready-to-use counter component (no Make required). */
  module Counter: Counter.T

  /** Factory for DCB write-side state-change slice components. */
  module StateChangeSlice: {
    module Make: (
      Spec: Reventless.StateChangeSlice.Spec,
      Decision: Reventless.StateChangeSlice.Decision with module Spec := Spec,
    ) => (StateChangeSlice.T with module Spec = Spec)
    /** Async variant — uses FIFO channel, returns `CommandPending`. */
    module MakeAsync: (
      Spec: Reventless.StateChangeSlice.Spec,
      Decision: Reventless.StateChangeSlice.Decision with module Spec := Spec,
    ) => (StateChangeSlice.T with module Spec = Spec)
  }

  /** Factory for DCB read-side state-view slice components. */
  module StateViewSlice: {
    module Make: (
      Spec: Reventless.StateViewSlice.Spec,
      Projection: Reventless.StateViewSlice.Projection with module Spec := Spec,
    ) => (StateViewSlice.T with module Spec = Spec)
  }

  /** Factory for stream-enabled state-view slice components (enables Source B subscriptions). */
  module StateViewSliceStream: {
    module Make: (
      Spec: Reventless.StateViewSlice.Spec,
      Projection: Reventless.StateViewSlice.Projection with module Spec := Spec,
    ) => (StateViewSliceComponentT with module Spec = Spec)
  }

  /** Factory for DCB automation slice components (TODO list pattern). */
  module AutomationSlice: {
    module Make: (
      Spec: Reventless.AutomationSlice.Spec,
      Automation: Reventless.AutomationSlice.Automation with module Spec := Spec,
    ) => (AutomationSlice.T with module Spec = Spec)
  }

  /** Factory for DCB outbound translation slice components (tracked external calls). */
  module OutboundTranslationSlice: {
    module Make: (
      Spec: Reventless.OutboundTranslationSlice.Spec,
      Translation: Reventless.OutboundTranslationSlice.Translation with module Spec := Spec,
    ) => (OutboundTranslationSlice.T with module Spec = Spec)
  }

  /** Factory for DCB inbound translation slice components (external input to commands). */
  module InboundTranslationSlice: {
    module Make: (
      Spec: Reventless.InboundTranslationSlice.Spec,
      Translation: Reventless.InboundTranslationSlice.Translation with module Spec := Spec,
    ) => (InboundTranslationSlice.T with module Spec = Spec)
  }

  /** Whether this platform supports MCP (Model Context Protocol) for AI agent access.
      In-memory: starts an MCP server alongside GraphQL in makePlatform.
      AWS: deploys a Lambda Function URL with Streamable HTTP transport. */
  type mcpSupported = | @as(true) McpSupported | @as(false) McpNotSupported
  let mcpSupported: mcpSupported

  /** Which AppSync API a plugin's resolvers and schema are deployed to.
      Domain — the application-facing API (default, backwards-compatible).
      Platform — the admin/Platform_Sync* API (for framework-internal plugins). */
  type apiTarget = Domain | Platform

  /** Factory for plugin deployment units. */
  module Plugin: Plugin.T with type api = api and type role = role

  /** Module type for plugin assembly — matches the `make` function produced by
      every plugin's `Make` functor. Pass first-class modules to `makePlatform`. */
  module type PluginMaker = {
    let make: unit => Plugin.component
  }

  /** Optional host UI shell bundle. When set, the platform hosts the static
      shell (e.g. reventless-ui's host-shell `dist/`) on its own CDN and writes
      a `config.json` next to `index.html` so the shell discovers the API
      endpoint at boot. In-memory platforms typically ignore this — the shell
      is served by `vite dev` against the running in-process GraphQL server. */
  type hostUiBundleConfig = {
    // Directory holding the built shell bundle. Defaults to the resolved
    // `@reventlessdev/reventless-host-shell` dist, which is what every
    // deployment wants; set it only to host a different bundle.
    assetsDir?: string,
    // Defaults to the `~version` passed to `deployPlatform`.
    bundleVersion?: string,
    // Optional path to a static AutoUI `ui-hints.json`, read and written
    // verbatim as a BucketObject beside `config.json` at deploy time. Unset ⇒
    // no file written and the shell boots unchanged. In-memory platforms serve
    // it too, out of the host-shell package's own dist/, and watch it so an
    // edit is a browser refresh.
    uiHintsFile?: string,
    // Optional path to an ES module registering AutoUI slot renderers, read and
    // written verbatim beside `config.json` at deploy time. Unset ⇒ no file
    // written and every mode draws its own regions. Served and watched
    // in-memory exactly as `uiHintsFile` is.
    //
    // Absent does not mean 404: the bundle's SPA fallback answers any missing
    // path with index.html under a 200, so a reader of either file has to judge
    // it by content type. Observed on alpha, not hypothetical.
    //
    // Verbatim, and for the same reason: this is a deployment's own source, and
    // a build step over it would make the local watch a lie and put a bundler
    // between an author and their own file.
    uiSlotsFile?: string,
    // Optional catalogues of the app's own words. When set, one merged
    // `i18n/<lang>.json` per offered language is written beside `config.json`,
    // and `config.json` names the languages. Unset ⇒ no file written and the
    // shell reads only its own words.
    i18n?: i18n,
    // Optional baked component manifest. When set, the curated manifest is
    // written beside `config.json` at deploy time; the shell reads it through
    // its `manifestUrl` config key and never calls the platform's admin API.
    // Unset ⇒ no file written, and the deployment behaves as it does today.
    bakedManifest?: bakedManifest,
    // Optional geocoding place index. When set, the deploy provisions the
    // capability's client door — a Cognito-authenticated `Query.geocode` resolver
    // on the platform API — and exports the index name for the unattended slice
    // path. Unset ⇒ no resolver, no export. In-memory platforms ignore this.
    geocoderPlaceIndex?: geocoderIndex,
    // Optional messaging sender. When set, the deploy exports the verified
    // sender address for the unattended slice path and grants those Lambdas the
    // right to send from it. No client door — a browser has no business sending
    // from the deployment's identity. Unset ⇒ no export, no grant. In-memory
    // platforms ignore this.
    messagingSender?: messagingSender,
    // Optional identity provider for the unattended slice path: making,
    // grouping and unmaking principals. A provider that runs in the platform's
    // own process, so only the in-memory platform reads it
    // (`Capability_IdentityProvider_AccountStore.make()`, over the accounts file
    // its login reads). The AWS deploy ignores it: its pool always exists, and a
    // plugin declaring the need is handed a provider over that pool.
    identityProvider?: Reventless.IdentityProvider.t,
    // Optional object store for direct-to-store uploads. When set, the deploy
    // provisions a presign service against it, threads that service's URL into
    // config.json as `uploadEndpoint`, and serves the store read-only from the
    // UI's own origin under the presign service's prefix.
    //
    // The prefix is written once, by the framework, and consumed by both sides:
    // a deployment cannot mint refs under one prefix and serve another.
    // In-memory platforms ignore this.
    uploadBucket?: objectStore,
    // Optional view modes the shell loads at boot, written to config.json as
    // `viewModes` with each mode's options flattened beside it. Unset ⇒ the key
    // is omitted and no optional mode loads: every mode is a separate
    // dynamically-imported chunk, so a deployment that names none downloads
    // none. In-memory platforms ignore this.
    viewModes?: array<viewMode>,
    // Shell-owned config.json keys the framework has no opinion about
    // (`accessTiers`, `platformName`, `assetOrigins`, `uiHintsUrl`, …), merged
    // in verbatim under the keys the deploy computes. Untyped on purpose: these
    // belong to the shell's schema, and re-declaring them here would mean a
    // lockstep core release every time the UI adds a knob. A key that collides
    // with a computed one fails the deploy naming it, rather than quietly
    // pointing the app somewhere else. In-memory platforms ignore this.
    shellConfig?: dict<JSON.t>,
  }

  /** Deploy a complete platform: creates the scheduler, builds each plugin,
      creates admin components internally, and wires everything (schema stitching + stack exports).
      Pass `~hostUiBundle` to declare host-shell assets this path owns — in-memory
      that is where `bakedManifest` is declared, since a local platform has no
      deploy step to hang it off. */
  let makePlatform: (
    ~version: string,
    ~plugins: array<module(PluginMaker)>,
    ~hostUiBundle: hostUiBundleConfig=?,
  ) => unit

  /** Deploy only the platform (admin components, scheduler, shared API).
      No plugins are deployed — each plugin deploys independently via `deployPlugin`.
      Pass `~hostUiBundle` to also host a static host-shell SPA from this stack.
      Pass `~capabilities` to provision the stores the plugins' fields declare;
      the store a field declares is the store that gets provisioned, named after
      it and attributed to the plugin that owns it.
      Returns the Pulumi stack outputs dict for use as the ESM `default` export. */
  let deployPlatform: (
    ~version: string,
    ~hostUiBundle: hostUiBundleConfig=?,
    ~capabilities: array<capability>=?,
  ) => dict<Pulumi.Output.t<JSON.t>>

  /** Deploy a single plugin as an independent stack.
      Creates its own scheduler and exports stack outputs for cross-stack consumption.
      Pass `~apiTarget=Platform` to route the plugin's resolvers and schema to the Platform API.
      Defaults to `Domain`.
      Returns the Pulumi stack outputs dict for use as the ESM `default` export. */
  let deployPlugin: (
    ~plugin: module(PluginMaker),
    ~apiTarget: apiTarget=?,
  ) => dict<Pulumi.Output.t<JSON.t>>

  /** Start all servers after all makePlatform/deployPlugin calls are complete.
      In split in-memory mode, servers are deferred until this is called so all
      plugins (domain and platform) can register their schema before serving requests.
      In AWS and unified in-memory mode this is a no-op — server lifecycle is managed
      by Pulumi / existing inline start() calls. */
  let startServers: unit => unit
}
