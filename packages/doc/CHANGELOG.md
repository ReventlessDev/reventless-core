# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 1.0.0-alpha.78 (2026-08-09)

### Features

* **ppx,spec,core:** [@live](https://github.com/live) on state declarations → top-level x-reventless-live schema key ([0f38f38](https://github.com/ReventlessDev/reventless-core/commit/0f38f38dc83c38da2fde6615b89a98cd7fda6fed))


# 1.0.0-alpha.77 (2026-08-09)

### Features

* **core,aws:** bundle a runtime extension's companion packages, guard imports at deploy ([e975175](https://github.com/ReventlessDev/reventless-core/commit/e9751758f51582a8e46db362219f725bb5f1bcde))


# 1.0.0-alpha.76 (2026-08-08)

### Bug Fixes

* **aws:** create a Lambda's log group before the function that writes to it ([8d1e459](https://github.com/ReventlessDev/reventless-core/commit/8d1e4591127489d2ae8e84e7ade3843a1a859eb6))
### Features

* **aws:** adopt an existing AppSync log group instead of failing on it ([ebed6c1](https://github.com/ReventlessDev/reventless-core/commit/ebed6c1ceb77b8deebff10a9c45715c107861f04))
* **core:** let an extension switch query interception on, and provision it ([4523b10](https://github.com/ReventlessDev/reventless-core/commit/4523b10597f1a028eedccc42391b250b25a6ddd3))


# 1.0.0-alpha.75 (2026-08-08)

### Features

* **core:** add a runtime hook for command outcomes ([f2092a8](https://github.com/ReventlessDev/reventless-core/commit/f2092a8f9a8d8d7feee4f3de19bea7297a250cbd))


# 1.0.0-alpha.74 (2026-08-08)

### Features

* **core,aws,local:** add the RuntimeExtension cold-start seam ([143e30e](https://github.com/ReventlessDev/reventless-core/commit/143e30eeded6232ce7f0fcc18328939b2917bb31))


# 1.0.0-alpha.73 (2026-08-05)

### Features

* **local,aws:** carry the changed row in the live-update descriptor ([9272e2e](https://github.com/ReventlessDev/reventless-core/commit/9272e2e18e9e1d740f9a2c5aa83eccbcb41feff7))


# 1.0.0-alpha.72 (2026-08-03)

### Features

* **aws:** let a deployment hand its plugins a geocoder ([143bf41](https://github.com/ReventlessDev/reventless-core/commit/143bf4137765362ce07dd42db0f4a57057da9f13))
* **platform:** let a deployment choose what the host shell does ([ae0aec3](https://github.com/ReventlessDev/reventless-core/commit/ae0aec33dcf641f02187e8d6a3f3594c506820b6))


# 1.0.0-alpha.71 (2026-08-02)

### Features

* **ppx:** add [@offload](https://github.com/offload) field shorthand with per-field threshold ([3d5e3b5](https://github.com/ReventlessDev/reventless-core/commit/3d5e3b5da5010547ce0eaf7d94d660daec67feed))


# 1.0.0-alpha.70 (2026-08-02)

### Features

* **aws,core,doc:** environment-tiered CloudWatch log retention and levels ([8032023](https://github.com/ReventlessDev/reventless-core/commit/803202305a7d352484b8df5e58df03c92ca58b5f))


# 1.0.0-alpha.69 (2026-08-01)

**Note:** Version bump only for package doc





# 1.0.0-alpha.68 (2026-07-31)

* feat(rescript)!: one Node bindings package, not two ([1258d8c](https://github.com/ReventlessDev/reventless-core/commit/1258d8c2b2ff2636b36a849fc5bdf9005c6fb0eb))

### BREAKING CHANGES

* `@reventlessdev/rescript-node-streams` and
`@reventlessdev/rescript-node-zlib` are replaced by
`@reventlessdev/rescript-node`. Module names are unchanged.



# 1.0.0-alpha.67 (2026-07-28)

### Features

* **rescript-web:** web-globals bindings + E2E verifier for client publish ([c3613fd](https://github.com/ReventlessDev/reventless-core/commit/c3613fd7ef75b18f1c6bfb2c7905a6d493eec6f2))


# 1.0.0-alpha.66 (2026-07-27)

### Features

* **seed:** guarded AWS store reset (seed:reset) with per-project scope selection ([8446172](https://github.com/ReventlessDev/reventless-core/commit/8446172cbb53776a58f53220d19e96d96ce94508))


# 1.0.0-alpha.65 (2026-07-26)

### Features

* **seed:** per-provider seed scripts, shared machinery, exportable data sets ([ba43e9e](https://github.com/ReventlessDev/reventless-core/commit/ba43e9efab84dd2955b6dafd1e187fd4aad699ad))


# 1.0.0-alpha.64 (2026-07-26)

* feat(examples)!: gate hybrid auto-shipping on a shipping method ([d620e12](https://github.com/ReventlessDev/reventless-core/commit/d620e1292db1b470670654588d04cc51b34d2ab9))
### Features

* **seed:** add a reusable GraphQL seeding harness ([e8c2230](https://github.com/ReventlessDev/reventless-core/commit/e8c2230f25d59e7f93518bff2b2a55997395fb2c))

### BREAKING CHANGES

* PlaceOrder and OrderPlaced gain a required shippingMethod
field; the RefundOrder slice and its IssueRefund command are removed.



# 1.0.0-alpha.63 (2026-07-22)

### Bug Fixes

* **aws:** keep an empty DCB tag value from breaking the append ([1c0ab40](https://github.com/ReventlessDev/reventless-core/commit/1c0ab40f25b596702a81f42686d77c5e423e9b44))


# 1.0.0-alpha.62 (2026-07-22)

* refactor!: retire the stale "core" vocabulary for platform things ([34e7480](https://github.com/ReventlessDev/reventless-core/commit/34e7480992bd58906a250b0a1ce6ff2c5ba45260))

### BREAKING CHANGES

* the built-in extension point is renamed Core.Plugin ->
Platform.Plugin. This replaces the CorePluginExtPointCmdTopic SQS queue
with PlatformPluginExtPointCmdTopic (a replacement, not an update) and
breaks every already-deployed plugin's connection until redeployed.
Wipe the alpha stack and redeploy fresh rather than migrating.

Build clean; 1349 tests green (interop 50, core 518, local 501, aws 280).



# 1.0.0-alpha.61 (2026-07-17)

**Note:** Version bump only for package doc





# 1.0.0-alpha.60 (2026-07-16)

**Note:** Version bump only for package doc





# 1.0.0-alpha.59 (2026-07-11)

**Note:** Version bump only for package doc





# 1.0.0-alpha.58 (2026-07-10)

**Note:** Version bump only for package doc





# 1.0.0-alpha.57 (2026-07-07)

### Bug Fixes

* **reventless-aws:** fence composite-partition DCB slices on one composite key ([e5f2d95](https://github.com/ReventlessDev/reventless-core/commit/e5f2d95652d795e4dea60e28548f96100a997e78))


# 1.0.0-alpha.56 (2026-07-06)

**Note:** Version bump only for package doc





# 1.0.0-alpha.55 (2026-07-04)

### Features

* **examples,docs:** enable aggregate snapshots on the Product example + document the feature (aggregate-snapshotting plan, steps 6-7, COMPLETE) ([fdda793](https://github.com/ReventlessDev/reventless-core/commit/fdda793e7bba0cd7482b4ba3ac1c73572f75a3c0))


# 1.0.0-alpha.54 (2026-06-29)

### Bug Fixes

* **docs:** derive D2 image linkPath from baseUrl so diagrams resolve per version ([ec24e9f](https://github.com/ReventlessDev/reventless-core/commit/ec24e9f0cba04dca04ea269dbdc7edde5b625b0a))


# 1.0.0-alpha.53 (2026-06-27)

### Bug Fixes

* **docs:** convert lone Mermaid diagram to D2 in appsync-events-live-updates ([317381a](https://github.com/ReventlessDev/reventless-core/commit/317381a64bc44629eb09a6eab44207b88bb6620b))
### Features

* **doc:** adopt V16e brand logo, self-host Geist webfont ([a56b319](https://github.com/ReventlessDev/reventless-core/commit/a56b319eac58dc4feafa0731c08063ef2dada8f5))
* verify category exists in AddProduct via cross-partition DCB read ([074d4fa](https://github.com/ReventlessDev/reventless-core/commit/074d4faecf694164f2e0c789c4d94cae402b03e1))


# 1.0.0-alpha.52 (2026-06-23)

### Bug Fixes

* **dcb:** scope DynamoDB consistency fences per event type ([a20646f](https://github.com/ReventlessDev/reventless-core/commit/a20646f31a33041871f123cf66e65dd8dff429c3))


# 1.0.0-alpha.51 (2026-06-22)

**Note:** Version bump only for package doc





# 1.0.0-alpha.50 (2026-06-21)

### Features

* **dcb:** cross-partition secondary-tag reads (Phase 7) ([9e1f8b3](https://github.com/ReventlessDev/reventless-core/commit/9e1f8b3595004b92148dd053aae380078baa42a3))


# 1.0.0-alpha.49 (2026-06-20)

### Features

* **dcb:** narrow query clauses to types that can carry each tag (Issue 14) ([6bceae6](https://github.com/ReventlessDev/reventless-core/commit/6bceae675b91154b5a1abf73a6aaca56533cbbe8))


# 1.0.0-alpha.48 (2026-06-18)

**Note:** Version bump only for package doc





# 1.0.0-alpha.47 (2026-06-18)

**Note:** Version bump only for package doc





# 1.0.0-alpha.46 (2026-06-18)

**Note:** Version bump only for package doc





# 1.0.0-alpha.45 (2026-06-18)

### Features

* **aws:** deploy-time synthetic heartbeat for zero-downtime plugin handover ([347b14f](https://github.com/ReventlessDev/reventless-core/commit/347b14fc702f5ddb690ee9624519abf36d9a93b8))


# 1.0.0-alpha.44 (2026-06-17)

* feat(example)!: type the directive channel in the hybrid example ([7ee7527](https://github.com/ReventlessDev/reventless-core/commit/7ee75275a01808c83df3e5c4f309c1be851bcffb))
* feat!: harmonize plugin make() across aggregate/DCB/hybrid; AutoUI default-on ([6f3b95e](https://github.com/ReventlessDev/reventless-core/commit/6f3b95e6aa8a136c6e837346c41a3a4dff0f9405))

### BREAKING CHANGES

* `Products_ExtensionPoint.directive` and
`Orders_ExtensionPoint.directive` are no longer `unit`. Out-of-tree
consumers that declared `type directive = unit` and then referenced it
in code need a one-line rename. In-repo callers are updated.
* makeAutoUIManifest signature dropped ~aggregates and
~readModels; replaced with ~pluginStructure. Hand-written Plugin.res files
that pass ~uiBundleUrl to plugin.make must drop the arg and rely on the
generator-emitted env var read.



# 1.0.0-alpha.43 (2026-06-12)

**Note:** Version bump only for package doc





# 1.0.0-alpha.42 (2026-06-10)

### Bug Fixes

* **aws:** repair StateTopic channel format so admin Plugins list live-updates ([de444b7](https://github.com/ReventlessDev/reventless-core/commit/de444b7d5a9cf6192a6880109ab77de12c07191c))
* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([f36e17c](https://github.com/ReventlessDev/reventless-core/commit/f36e17c407714ab9740393fac96865d6a5c143c9))
### Features

* **reventless-vscode:** component/test explorer surfaces + watch controls ([b229e69](https://github.com/ReventlessDev/reventless-core/commit/b229e69fb69f9346b7d5420b08c4ccbbaa207f8a))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 1.0.0-alpha.41 (2026-06-09)

**Note:** Version bump only for package doc





# 1.0.0-alpha.40 (2026-06-08)

**Note:** Version bump only for package doc





# 1.0.0-alpha.39 (2026-06-07)

**Note:** Version bump only for package doc





# 1.0.0-alpha.38 (2026-06-06)

* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([966855f](https://github.com/ReventlessDev/reventless-core/commit/966855fd31e518d56a381bf40204735809cead15))
### Features

* **reventless-vscode:** component/test explorer surfaces + watch controls ([ec9aefa](https://github.com/ReventlessDev/reventless-core/commit/ec9aefa63a5da64952a0bb2b1e8312a454e3efa8))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 1.0.0-alpha.37 (2026-06-04)

### Bug Fixes

* **aws:** repair StateTopic channel format so admin Plugins list live-updates ([7aaa563](https://github.com/ReventlessDev/reventless-core/commit/7aaa563246c647a913da440bd382c20c953231ab))


# 1.0.0-alpha.36 (2026-05-25)

**Note:** Version bump only for package doc





# 1.0.0-alpha.35 (2026-05-25)

### Bug Fixes

* **docs:** make the navbar responsive ([c2c7215](https://github.com/ReventlessDev/reventless-core/commit/c2c7215c0390a5a39da1a13a96ac3be828fbf645))
* **docs:** published-version-aware version selector + working search ([547cae7](https://github.com/ReventlessDev/reventless-core/commit/547cae7a9acd9fb06b23d950c386b74e7afbd0b9))
### Features

* **site:** brand logo (Variant 2a icon + wordmark) with responsive navbar ([720262e](https://github.com/ReventlessDev/reventless-core/commit/720262e02a47a4bf7a30c96046624fa704579add)), closes [#1a1a2](https://github.com/ReventlessDev/reventless-core/issues/1a1a2) [#e8e8f0](https://github.com/ReventlessDev/reventless-core/issues/e8e8f0)


# 1.0.0-alpha.34 (2026-05-19)

* refactor(aws)!: rename DCB Lambdas to <Plugin>StateChanges[Async] ([f2b20ca](https://github.com/ReventlessDev/reventless-core/commit/f2b20ca86c66cfd88d87696d89b745d70c5f156b))
### Features

* @[@reventless](https://github.com/reventless).async opt-in; sync command dispatch as default ([85885c8](https://github.com/ReventlessDev/reventless-core/commit/85885c80a70cfcbf4e1ac068c7115e6b6cfa8400))
* **platform:** commandHandlerConfig for per-flavor Lambda tuning ([4154061](https://github.com/ReventlessDev/reventless-core/commit/4154061d9343f90ce61955992d9119d0f7a251e1))

### BREAKING CHANGES

* this is a Pulumi resource rename without `aliases`,
so `pulumi up` will destroy and recreate the DCB Lambda, its SQS
queue(s), the AppSync DataSource and resolvers, and associated IAM.
In-flight FIFO messages on async StateChangeSlices are lost. Plan a
maintenance window for stacks with sustained async DCB traffic.



# 1.0.0-alpha.33 (2026-05-16)

### Features

* **ppx:** add @[@reventless](https://github.com/reventless).visibility to hide components from AutoUI ([bd302cf](https://github.com/ReventlessDev/reventless-core/commit/bd302cfc5bd5d4dfe50c8e1bf8596ab67e36c74e))


# 1.0.0-alpha.32 (2026-05-14)

**Note:** Version bump only for package doc





# 1.0.0-alpha.31 (2026-05-13)

* feat(spec)!: standardise event/command envelope (StoredEvent, optional meta, position, persisted DCB meta, causation) ([7ef3176](https://github.com/ReventlessDev/reventless-core/commit/7ef3176c6330810c817f43a52b881b5a0efee30e))

### BREAKING CHANGES

* meta.ip / meta.user go from required `string` to optional
record fields (`?: string`). Code that did `meta.user == "unknown"` to
detect system messages must check for field absence. Storage tables built
before this change are not migrated (greenfield — recreate the EventLog /
DcbEventLog tables; DynamoDB range key renamed from `seq` to `position`,
SQLite dcb_event gains meta and recorded_at columns).



# 1.0.0-alpha.30 (2026-05-10)

### Bug Fixes

* **aggregate:** atomic multi-event append via TransactWriteItems ([ef077f4](https://github.com/ReventlessDev/reventless-core/commit/ef077f4ddf7f5467d12ac8a8de4723016632db7c))
* **aggregate:** cap appendWithCondition at 100 events up front ([7079401](https://github.com/ReventlessDev/reventless-core/commit/70794017b47272ffaae4242d476e7c2406d334e9))
* **aggregate:** propagate decide-errors as Rejected outcomes ([7eb1d59](https://github.com/ReventlessDev/reventless-core/commit/7eb1d599dd7d02791bffa915c19c40479ce6e9da))


# 1.0.0-alpha.29 (2026-05-05)

### Features

* **extension:** add PublishStateChangeSliceCommand for slice delegates ([0500b79](https://github.com/ReventlessDev/reventless-core/commit/0500b79d80632611e52ff0565e3e04472330a51e))


# 1.0.0-alpha.28 (2026-05-03)

* feat(ppx,codegen)!: retire @reventless.projections; add spec-stem-uniqueness lint ([a6fa11f](https://github.com/ReventlessDev/reventless-core/commit/a6fa11fa26086fd356e16b01b6f15b819630534e))

### BREAKING CHANGES

* any user code applying @reventless.projections to
an inline wrapper module inside Plugin.res fails to compile with a
clear migration message. Move the per-source Mapping.Make modules
and the let mappings array into the slice-local
<Plural>_Projections.res file (in ReadModel/) and add
@@reventless.mappings at the top. Auto-generated Plugin.res then
references the projections module directly.



# 1.0.0-alpha.27 (2026-04-26)

* feat!: mixed-source AutomationSlice — Plan 04 ([fae3fbf](https://github.com/ReventlessDev/reventless-core/commit/fae3fbf93b12ecf62d0883fe7335ed73c6f52d67))

### BREAKING CHANGES

* AutomationSlice.Spec drops consumedEvent;
AutomationSlice_Builder.Make takes Mappings as 3rd arg; make signature
swaps ~dcbEventLog for ~allEventTopics + ~context; Plugin_Builder.Spec
gains platformName. Existing slices need a sibling _Mappings.res file
and updated Plugin.res (regenerate via prebuild hook).

Tests: 362/362 pass. Build clean, zero warnings.

Plan: docs/plans/done/mixed-source-automationslice.md
Guide: docs/guides/mixed-source-automationslice.md



# 1.0.0-alpha.26 (2026-04-18)

**Note:** Version bump only for package doc





# 1.0.0-alpha.25 (2026-04-12)

### Features

* **commands:** end-to-end CommandResult — synchronous business-rule errors reach the GraphQL client ([c241d74](https://github.com/ReventlessDev/reventless-core/commit/c241d7418205799bdc79472ebbd04f40b392f870))
* **commands:** extend CommandAccepted with entityId and eventCount ([747b85d](https://github.com/ReventlessDev/reventless-core/commit/747b85dc50042124f360627c5489321eea0d26e4))
* **platform:** MakeAsync opt-in for aggregates and DCB slices ([6970d88](https://github.com/ReventlessDev/reventless-core/commit/6970d889fa05e738dbda5d8e450a1dcf927b23b7))


# 1.0.0-alpha.24 (2026-04-09)

### Features

* **ppx:** implement [@no](https://github.com/no)Api to exclude commands from GraphQL/MCP exposure ([079b686](https://github.com/ReventlessDev/reventless-core/commit/079b68693976a53f8094f1233ebf8b67a86a65c0))


# 1.0.0-alpha.23 (2026-04-07)

### Features

* **ppx+querydb:** annotation-driven key design and sort key queries ([dee6de8](https://github.com/ReventlessDev/reventless-core/commit/dee6de84c2d2de5431d064f18ac7132bc8c23110))
* **ppx:** auto-inject open Reventless.Projection for StateViewSlice files ([ad15b25](https://github.com/ReventlessDev/reventless-core/commit/ad15b253f2645ff2fa790d557734c3ccacb33936))


# 1.0.0-alpha.22 (2026-04-06)

**Note:** Version bump only for package doc





# 1.0.0-alpha.21 (2026-04-06)

**Note:** Version bump only for package doc





# 1.0.0-alpha.20 (2026-04-05)

**Note:** Version bump only for package doc





# 1.0.0-alpha.19 (2026-04-04)

### Features

* reventless-ppx — [@partition](https://github.com/partition)Tag, [@no](https://github.com/no)Tag, [@dcb](https://github.com/dcb)Tag field annotations ([64646b8](https://github.com/ReventlessDev/reventless-core/commit/64646b8813ba8c55febb3383bc40a78c5b09147e))


# 1.0.0-alpha.18 (2026-03-31)

### Features

* add reventless-skills AI plugin with 7 skills, 3 commands, 2 agents ([46f6534](https://github.com/ReventlessDev/reventless-core/commit/46f6534fa031bcc24696c365e450e8d11fa1a366))


# [1.0.0-alpha.17](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.15...doc@1.0.0-alpha.17) (2026-03-28)

**Note:** Version bump only for package doc





# [1.0.0-alpha.16](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.15...doc@1.0.0-alpha.16) (2026-03-27)

**Note:** Version bump only for package doc





# [1.0.0-alpha.15](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.12...doc@1.0.0-alpha.15) (2026-03-27)

* feat!: remove resolverConfig from Behavior module type ([6f54015](https://github.com/ReventlessDev/reventless-core/commit/6f54015e3abc1c5c05472c8f54645723a0f5ed28))
* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* Behavior.T no longer requires resolverConfig. Remove it
from all Behavior implementations.
* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [1.0.0-alpha.14](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.12...doc@1.0.0-alpha.14) (2026-03-26)

* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [1.0.0-alpha.13](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.12...doc@1.0.0-alpha.13) (2026-03-26)

* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [1.0.0-alpha.12](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.11...doc@1.0.0-alpha.12) (2026-03-23)

* refactor!: streamline component function naming to unified two-function pattern ([06814fd](https://github.com/ReventlessDev/reventless-core/commit/06814fd8589cf05ce8a9f9654552e7d5cd9c6bf2))

### BREAKING CHANGES

* All component function signatures changed. Behavior.decide
now returns result<array<event>, error> instead of using errorHandler callback.
StateChangeSlice type decisionModel renamed to state. Projection.Mapping.map
renamed to project. StateViewSlice.project takes one argument instead of two.
# [1.0.0-alpha.11](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.10...doc@1.0.0-alpha.11) (2026-03-16)

* feat!: replace Core component with Platform_Admin, rename schema prefix Core_ → Admin_ ([940263d](https://github.com/ReventlessDev/reventless-core/commit/940263d8b39e28f4c874af3b0335ae81444928c4))
### Features

* internalize scheduler, Core, and setup in Platform.makePlatform ([ce3e1b6](https://github.com/ReventlessDev/reventless-core/commit/ce3e1b60e8ffdbab1a6b5cd08d73f5e907726481))

### BREAKING CHANGES

* GraphQL/MCP field names change from Core_ to Admin_
prefix (e.g. Core_Plugin → Admin_Plugin). makePlatform no longer accepts
~extensionPoints, ~aggregates, ~readModels, ~dcbSpec parameters.
# [1.0.0-alpha.10](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.9...doc@1.0.0-alpha.10) (2026-03-14)

### Features

* implement hybrid API/MCP schema split (core vs plugins) ([4f84866](https://github.com/ReventlessDev/reventless-core/commit/4f848667c0814533b2f3a294350c4310c61d9fc7))
# [1.0.0-alpha.9](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.8...doc@1.0.0-alpha.9) (2026-03-08)

### Features

* replace explicit queryMode with automatic schema-driven DCB query construction ([8df4350](https://github.com/ReventlessDev/reventless-core/commit/8df4350c37f1f15678f4796f229647eaeb3e8222))
# [1.0.0-alpha.8](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.7...doc@1.0.0-alpha.8) (2026-03-08)

### Bug Fixes

* **deps:** add missing mermaid architecture diagram dependencies ([25cbd74](https://github.com/ReventlessDev/reventless-core/commit/25cbd74abd0ac758a0bd4cfa8d9692acc22084ed))
### Features

* add MCP server layer for AI-native access to Reventless ([4b288bc](https://github.com/ReventlessDev/reventless-core/commit/4b288bce2fc17c28c32c6778028becb0cde4c544))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* auto-generate GraphQL mutations for InboundTranslationSlice ([7011fd2](https://github.com/ReventlessDev/reventless-core/commit/7011fd29f3029f001aa94fa78eb4f6b34d45451e))
* **examples:** add AutomationSlice, InboundTranslationSlice, and OutboundTranslationSlice to DCB online shop ([6e2da0a](https://github.com/ReventlessDev/reventless-core/commit/6e2da0a2629085750bdd707feb961e4e65c2c70c))
* **examples:** add EventMapper, SideEffectHandler, and Task to aggregates online shop ([b8c3237](https://github.com/ReventlessDev/reventless-core/commit/b8c3237f4608f5b85d175ede89d8a335d10afbeb))
* restructure DCB example into online-shop-dcb with spec packages ([0ee5a10](https://github.com/ReventlessDev/reventless-core/commit/0ee5a10c55248c8e27087f69cdce61a24f98027f))
# [1.0.0-alpha.7](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.6...doc@1.0.0-alpha.7) (2026-03-02)

**Note:** Version bump only for package doc

# [1.0.0-alpha.6](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.5...doc@1.0.0-alpha.6) (2026-03-01)

### Bug Fixes

* **doc:** align Docusaurus packages to 3.9.2 and fix React version mismatch ([6a2d660](https://github.com/ReventlessDev/reventless-core/commit/6a2d6604e6bf45935fb8be9d09fe9bc5e9410070))
* **docs:** resolve Mermaid ColorModeProvider error and add remark-d2 support ([2f948e5](https://github.com/ReventlessDev/reventless-core/commit/2f948e5d3ad778c19da0064b563d0e026da30aa1))
* feat(reventless-spec)!: swap namespaces — spec→Reventless, core→ReventlessCore ([0fcf24e](https://github.com/ReventlessDev/reventless-core/commit/0fcf24e3fc1dcc88e9ee741dc99eb7bd726f9fd7))
### Features

* **doc:** add Online Shop Example docs site with Catalog and Ordering contexts ([b4a99d4](https://github.com/ReventlessDev/reventless-core/commit/b4a99d4285a7b1b1d6f0e522c959af2069fdc564))
* **reventless-interop:** implement versioned cross-plugin contract package ([24ce205](https://github.com/ReventlessDev/reventless-core/commit/24ce205e5b7e0780069fec6bf696170f90cd648c))
* **reventless-spec:** migrate platform types to spec package ([d9d39d9](https://github.com/ReventlessDev/reventless-core/commit/d9d39d9287557633f3f0c1cd03344f09a446f99b))
* **test:** add unified root-level test runner with compact reporter ([71fee3d](https://github.com/ReventlessDev/reventless-core/commit/71fee3d4563f07e2fe6a5985f68dff990bef61d2))

### BREAKING CHANGES

* ReventlessSpec namespace renamed to Reventless; the reventless-core
package namespace renamed from Reventless to ReventlessCore.
All usages of ReventlessSpec.* must be updated to Reventless.*;
all usages of Reventless.* (core) in dependent packages must be updated to ReventlessCore.*
# [1.0.0-alpha.5](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.4...doc@1.0.0-alpha.5) (2026-02-18)

### Features

* implement StateViewSlice component ([d9a9a99](https://github.com/ReventlessDev/reventless-core/commit/d9a9a996729405d0e282502571b4e8a148e9980c))
# [1.0.0-alpha.4](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.3...doc@1.0.0-alpha.4) (2026-02-18)

**Note:** Version bump only for package doc

# [1.0.0-alpha.3](https://github.com/ReventlessDev/reventless-core/compare/doc@1.0.0-alpha.2...doc@1.0.0-alpha.3) (2026-02-13)

### Bug Fixes

* **doc:** resolve broken anchor links in documentation ([e02529d](https://github.com/ReventlessDev/reventless-core/commit/e02529d63fb1402cab455f87aa2c20c4668cd55a))
### Features

* **doc:** add local search functionality to documentation ([6f33cd2](https://github.com/ReventlessDev/reventless-core/commit/6f33cd21029fd67efac2795ffc5034efa3c0c2c7))
# 1.0.0-alpha.2 (2026-02-12)
### Bug Fixes

* exclude private packages from versioning and automate doc CHANGELOG updates ([7581d78](https://github.com/ReventlessDev/reventless-core/commit/7581d78e9825fa6d837da8a136b361dee821660f))
* Update sury GitHub repository URLs (qa-requested) ([57a8bd8](https://github.com/ReventlessDev/reventless-core/commit/57a8bd86862c579e1dbc055f668389c186fc2c03))
### Code Refactoring

* rename Behaviour to Behavior (British to American spelling) ([6575f44](https://github.com/ReventlessDev/reventless-core/commit/6575f4415fa0fb27472f3520038f158dd624da03))
### Features

* add GitHub Pages deployment with multi-version documentation ([3e9ccfd](https://github.com/ReventlessDev/reventless-core/commit/3e9ccfd4726ed99c518cbfa42c35aeb71e4eb53d))
### BREAKING CHANGES

* All references to Behaviour module must be updated to Behavior

# Documentation Changes

This file tracks changes to the documentation. Since the doc package is not versioned or released, changes are listed sequentially without version sections.

**Note:** This CHANGELOG is automatically updated by CI when changes are pushed to main, beta, or alpha branches. The CI extracts commits affecting `packages/doc/**` and adds them here with commit links.

## Changes

### 2027-01-01
- feat(spec): the DCB scope check is a typed tool any app can run ([168574e](https://github.com/ReventlessDev/reventless-core/commit/168574e08e98a07717f912aac9d9fed3c370342a))
### 2027-01-01
- fix(spec): a shape record with a case that has fields matches itself, so a second deploy is not refused, and a first upcast passes where production's branch does not have the plugin ([26647e4](https://github.com/ReventlessDev/reventless-core/commit/26647e469169c693eedfc056633e71a115d7b89c))
### 2026-12-31
- fix(aws): a function that reads no app event no longer carries every plugin's versions packages, and the versions loader counts a linked package as one the archive carries ([9905bb2](https://github.com/ReventlessDev/reventless-core/commit/9905bb25d2af741c7f1a1f5be3c1ace91c769f9c))
- docs: the stored-event versioning page says what an app on AWS does, the aggregates example names its one deployment, and a function's start is measured with a versions module ([103a917](https://github.com/ReventlessDev/reventless-core/commit/103a9178e33288c98b6078e4efeda549f811db0e))
- fix(aws): an AWS deploy refuses a plugin whose events have old versions until its functions read them, and the shape check refuses a first upcast while production's branch holds no record ([2ba1500](https://github.com/ReventlessDev/reventless-core/commit/2ba1500c04274e720494d5b513858e68118edaa0))
- feat(spec): versions production never held can be given up on purpose, recorded in the shape file and accepted only where a deployment other than production stored them ([e15aad3](https://github.com/ReventlessDev/reventless-core/commit/e15aad32e7707043af46fb1f464cf22047ec6d01))
- feat(examples): two online-shop examples change a stored event through a versions file, and a documentation page tells an app developer how to change an event that is already stored ([a58d40a](https://github.com/ReventlessDev/reventless-core/commit/a58d40ae46b87458efcc1b02ab9bcbe85408f722))
- feat(ppx): a <Spec>_Versions.res file holds an event's old versions, and the generated Plugin.res lists and registers every one of them ([908f2bd](https://github.com/ReventlessDev/reventless-core/commit/908f2bdfd1eaf46b28ff8a2bf4a424d5cf164278))
- feat(ppx): a pinned stored name (@as) is the name the PPX's passes judge a field by: a field pinned to an id name is tagged, a pinned list takes its key and a @pii subject its name from the stored name ([12c04b8](https://github.com/ReventlessDev/reventless-core/commit/12c04b8ef213e7abaf65796686505ca70e9e1ad3))
- feat(core)!: a command that does not fit the code that receives it is refused, not run with invented values: a missing field or one the code does not know answers UnfitCommand with the new cause VERSION, and a queued one is tried again ([f5f915b](https://github.com/ReventlessDev/reventless-core/commit/f5f915b3991078347914260abf691f4250df3385))
- feat(core)!: a stored event that does not fit is no longer read with invented values: a slice's decision and an aggregate's replay stop at it, naming the event type and the field, and a view skips it with a warning ([e2b4a76](https://github.com/ReventlessDev/reventless-core/commit/e2b4a76311b0ad18d4f4dccbe0c21aede6927329))
- feat(core)!: an event's schemaVersion is a whole number that belongs to that event alone: a derived message no longer inherits it ([d315cb0](https://github.com/ReventlessDev/reventless-core/commit/d315cb0386a176fa4241d0097e2feffdd16b41d0))
### 2026-12-26
- feat(gwt): a flow's automation is handed the rows of the view it works through ([8fb411a](https://github.com/ReventlessDev/reventless-core/commit/8fb411a6ad8ce5f0857c34b4027039b82bf00a6d))

### 2026-12-24
- docs(notification): push is prepared, and sent by no platform yet ([412b7c3](https://github.com/ReventlessDev/reventless-core/commit/412b7c320cf46b9cd92fcf34baa473d5f1590959))
- docs(notification): an app that wants a digest brings what gathers it ([2aee0d0](https://github.com/ReventlessDev/reventless-core/commit/2aee0d01699b0e20ee8324d22f3dab1e54e2dc6f))
- fix(local): two plugins may each have an automation of the same name ([e671a16](https://github.com/ReventlessDev/reventless-core/commit/e671a16bc85af8597d42dffeb63d4078bd96ee43))
- fix(local): unfinished outgoing calls survive a restart and are retried ([bfb718b](https://github.com/ReventlessDev/reventless-core/commit/bfb718b15a73658fbf13dbc8c93be453e2babcfa))
- fix(local): an automation's waiting items survive a restart ([2e48fbf](https://github.com/ReventlessDev/reventless-core/commit/2e48fbfb6c49f7612de613b5a2eb21b858c666ad))
- feat(examples): the online shop keeps order updates in the app ([29a4652](https://github.com/ReventlessDev/reventless-core/commit/29a46521835e3af6c61789a4700542792bab9216))
- feat(notification): a held notice is released when its time is up ([42f6d84](https://github.com/ReventlessDev/reventless-core/commit/42f6d849180efce789db23f39d499a75200eb4b3))
- feat(notification): a notice can wait, and is dropped when it was seen ([d56d39f](https://github.com/ReventlessDev/reventless-core/commit/d56d39fe8d447e7a72c7ad7ecc496dcd9caaaa29))
- feat(notification): push reaches every device a person has ([b9df0e7](https://github.com/ReventlessDev/reventless-core/commit/b9df0e71d3a574b106338f7ffaff302bf1b6528a))

### 2026-12-23
- feat(notification): a recipient reads their notices in the app ([05c5bcf](https://github.com/ReventlessDev/reventless-core/commit/05c5bcf87f44c87deeca10c16c44f47885ddd459))
### 2026-12-10
- Build an automation's rows from its scenario's events ([bf01d01](https://github.com/ReventlessDev/reventless-core/commit/bf01d016a37525728678b5490e06b8b3a008a593))

### 2026-12-09
- docs(site): the new logo in the header and favicon, and the home page's title ([b07d77e](https://github.com/ReventlessDev/reventless-core/commit/b07d77efca688fc1519c1b00ecc66fabd8455242))
### 2026-12-08
- feat(automation): an automation works through a view's rows while a time lasts ([e95920c](https://github.com/ReventlessDev/reventless-core/commit/e95920c73d5c1e25851780f14b7e3c8958ad80e4))
### 2026-12-07
- docs(local): a read model's table is named by its system and its name ([ea42951](https://github.com/ReventlessDev/reventless-core/commit/ea429511f2abe6a166e30ed93a4d67ceaf855f1a))
### 2026-12-07
- feat(standin): timers and sessions are switched apart, sessions start switched off, and each twin keeps its last send ([fc66609](https://github.com/ReventlessDev/reventless-core/commit/fc666099707277a73cac235d0b8943fd0576d5a1))
### 2026-12-06
- feat(core): one inbound translation takes several messages ([c4cfd53](https://github.com/ReventlessDev/reventless-core/commit/c4cfd5324af1317f2ae79ba858f753e794d0de1d))
### 2026-12-06
- docs(guide): the value types' words page compiles again ([90382b7](https://github.com/ReventlessDev/reventless-core/commit/90382b78d3d1df173e692f90777b43194b32aa18))
- feat(spec): money takes a percent and splits by ratio, each with its rounding said ([d168c56](https://github.com/ReventlessDev/reventless-core/commit/d168c5688934d9024a19e9c0dca0dddfbcc347d3))
### 2026-12-03
- feat(registration): the package ships an invitation door ([7815182](https://github.com/ReventlessDev/reventless-core/commit/78151829a096798082c13790ad8fdbc7f5a03557))
### 2026-12-02
- feat(spec): a command knows when, and in which language, it was sent ([b35abdb](https://github.com/ReventlessDev/reventless-core/commit/b35abdb885d479a1cfcda0cd6213d2643164b8e6))
- feat(spec): a command keeps where its request came from ([0e99e79](https://github.com/ReventlessDev/reventless-core/commit/0e99e7913a4f26d42c91e2ac8508ed7f6ec03cf4))
### 2026-11-30
- feat(values): a value type's words in code are English, other languages are catalogues ([30ce800](https://github.com/ReventlessDev/reventless-core/commit/30ce800ae9d0f2fb9292f01ebd75812a6e4795c4))
### 2026-11-29
- docs(gwt): name a rule id that exists in the refusal examples ([42b7b70](https://github.com/ReventlessDev/reventless-core/commit/42b7b707d2a59e656b5c794204972e901fa3d802))
- feat(gwt): a decision test sends a command through its schema ([327e403](https://github.com/ReventlessDev/reventless-core/commit/327e403a031644623fac647ed3f8c4acdeb49d5f))

### 2026-11-28
- docs(registration): an adopting app is told how to run the package's scenarios against its table ([2ef9086](https://github.com/ReventlessDev/reventless-core/commit/2ef9086ce41c07d180a5adc0901e9cd951b0b7c1))

### 2026-11-27
- docs(d2): decisions are drawn yellow, apart from the orange of events ([6307561](https://github.com/ReventlessDev/reventless-core/commit/63075614d16c64dd980aad9cb05ff15ac1949833))
### 2026-11-27
- feat(dcb): a decision reads a small kind of event whole ([ec618b4](https://github.com/ReventlessDev/reventless-core/commit/ec618b47f185f72a202391bb7a0c2e4d48a5c932))
### 2026-11-25
- feat(core): a read model's schema lists the fields the server orders the whole list by ([6bc98ca](https://github.com/ReventlessDev/reventless-core/commit/6bc98ca69d64c90d57e61b443e09d5a9eb16f1d1))
- feat(core): an ordered list pages by value and id, rows without a value last ([458f2cb](https://github.com/ReventlessDev/reventless-core/commit/458f2cbc1358dea47427323f5b5623907bbf9534))
- feat(core): a store says how it orders, and a read model sorts by every plain field where it can ([f1fd83b](https://github.com/ReventlessDev/reventless-core/commit/f1fd83b13665419a51d7142f9220d39877faee40))
### 2026-11-24
- feat(spec): a reference code is made by the platform and found by its value ([41c8e83](https://github.com/ReventlessDev/reventless-core/commit/41c8e83b507e9cd5222394472cfee360d836a49b))
- docs(plan): a reference code is made by the platform and found by its value ([f71c3f8](https://github.com/ReventlessDev/reventless-core/commit/f71c3f8befd89fa94b947029068d33d31460d54a))
### 2026-11-23
- feat(spec): energy is power held over time ([a3a0f54](https://github.com/ReventlessDev/reventless-core/commit/a3a0f54a729db884bbdeecd4371ed7b4be1b821c))
### 2026-11-23
- feat(core)!: a door open to visitors keeps no audit log ([1ff2c23](https://github.com/ReventlessDev/reventless-core/commit/1ff2c23fca3b66479d76e2d4e92b24ad6f45e94a))
- feat(core): a plugin with doors for visitors counts their requests in a view its operators read ([a8e7612](https://github.com/ReventlessDev/reventless-core/commit/a8e76126ed5d3476c09fdd3f2b4a51cc2288f6e0))
- feat(local): the local platform limits visitors only where a limit is set ([c05ba3d](https://github.com/ReventlessDev/reventless-core/commit/c05ba3d79ab3088a87ee4a4de9d60e3c20fa159f))
- feat(aws): a view for visitors has a limit of its own, and a door allows 20 an hour ([3eeef52](https://github.com/ReventlessDev/reventless-core/commit/3eeef52292be1c8f19598e84654cf59ca5389136))
### 2026-11-23
- fix(live): a live update carries a trail's dates as a read returns them ([83e857f](https://github.com/ReventlessDev/reventless-core/commit/83e857fb5fae64c869f7b4e973e47439b6b739a3))
### 2026-11-22
- fix(aws): a fingerprint key too short to use is refused at the platform's deploy ([09d2e8a](https://github.com/ReventlessDev/reventless-core/commit/09d2e8a54dd6074d93a0212d834f52f46d4727d9))
- docs(guide): what a public sign-up needs on AWS, and how to make it real ([fb18d5d](https://github.com/ReventlessDev/reventless-core/commit/fb18d5ded42d7a1f8d83d42ceee3b1cf41b6d909))
- docs: the packages reference lists registration, standin and rescript-dom ([77422ad](https://github.com/ReventlessDev/reventless-core/commit/77422ad3b0f43c19f88c32024938d285fe84c9c9))
- docs: the stash is provisioned on AWS, as a table of the platform stack ([ba4413c](https://github.com/ReventlessDev/reventless-core/commit/ba4413c22412c7c393bf9a122f87de2f13275651))
### 2026-11-22
- feat(registration): a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))
- docs: a trail's derived dates, @trail and the backfill on the state view page ([ad2e384](https://github.com/ReventlessDev/reventless-core/commit/ad2e3849d3914d5ca51c7f2cd2f4d0ae64759cb1))
### 2026-11-21
- feat(gwt): a system's boundary is tested without a test written, and a flow reaches every part ([9475f85](https://github.com/ReventlessDev/reventless-core/commit/9475f858027b55a819b5132b25b9d2e186ade934))
- feat(gwt): a flow says who acts, reacts once, and starts after another ([1cae4fc](https://github.com/ReventlessDev/reventless-core/commit/1cae4fcc3d0a3c2743efaba0ea876ff3e02664ec))
- feat(gwt): a flow runs what was sent, states rows and acceptance, and keeps time ([0d418c9](https://github.com/ReventlessDev/reventless-core/commit/0d418c9f890a4255d5b906f1246ccb705d3a9a6a))
- feat(gwt): a plugin's flow steps come ready-made, and a failure names its step ([861bb08](https://github.com/ReventlessDev/reventless-core/commit/861bb08cea20b006fd44f08b6c10c51774487faf))
- refactor(gwt): one naming for a flow's steps ([02dc41f](https://github.com/ReventlessDev/reventless-core/commit/02dc41fd9fae6d50939fe2d8b42c724b43df19a3))
- feat(examples): the shop's Order action names the states it is offered in, and the withdrawal round trip has a flow test ([4a3207d](https://github.com/ReventlessDev/reventless-core/commit/4a3207d7314a02583ec61bda6912370d5e362d90))
### 2026-11-20
- docs(standin): a page for stand-ins, and a fresh app publishes its doors' secrets ([3a7ce8c](https://github.com/ReventlessDev/reventless-core/commit/3a7ce8cf960d66196597e11a880949427337aa9f))
- feat(spec): a translation tells one thing something through a devices capability ([548f28b](https://github.com/ReventlessDev/reventless-core/commit/548f28bcff1caa6f40273619826a387f0bcf9b70))
- feat(local): the webhook doors listen over HTTP with secrets of their own, and a schedule fires now ([87672f2](https://github.com/ReventlessDev/reventless-core/commit/87672f27a4b6817100f5efe5ccdd2cb170adfe74))
### 2026-11-19
- feat(spec): a field holds a quantity in its unit, and a price per unit is money ([b35c911](https://github.com/ReventlessDev/reventless-core/commit/b35c911b5c18e5c973e18494887e19a1dcd622d3))

### 2026-11-17
- feat(aws): a fence first written after the backfill is trusted from its first event ([555dd09](https://github.com/ReventlessDev/reventless-core/commit/555dd09acd41a69347d95284062a9e39793862cb))
- feat(dcb): a pair's writers keep a fence of the reader's, and the reader checks it ([a347a14](https://github.com/ReventlessDev/reventless-core/commit/a347a1412da4db3ecbf2c68cfb8dc1377f9a5bc2))
- fix(aws): an outbound translation's row is claimed before it is translated ([8c4390f](https://github.com/ReventlessDev/reventless-core/commit/8c4390f8433e326166329005322c81eab9c0faf9))
### 2026-11-15
- refactor: a closed set is held as a variant, its words derived from one list ([03fb588](https://github.com/ReventlessDev/reventless-core/commit/03fb588701ca27a569e58d5b51b86bcee759b937))
### 2026-11-11
- feat(local): a person can set the language their account reads in ([b6a37f4](https://github.com/ReventlessDev/reventless-core/commit/b6a37f47f0d602911b56a3265e7b0c2ff94974bb))
- feat(ppx): @singular names a view's singular where the English rule is wrong ([1f114a4](https://github.com/ReventlessDev/reventless-core/commit/1f114a4a5d8857596f61e009e24718fb59c9c23d))
- feat(registration): a visitor's mails are written in the language they asked in ([b677e08](https://github.com/ReventlessDev/reventless-core/commit/b677e08cafe11af28cf917270f9ae8fafb2425da))

### 2026-11-10
- feat(local): a mail is written in the language of the account it goes to ([71cfabc](https://github.com/ReventlessDev/reventless-core/commit/71cfabc26bcb2ad94e53d9d99c949e7755e0753a))
- feat(spec): a server's messages are written in the recipient's language ([31bbf5f](https://github.com/ReventlessDev/reventless-core/commit/31bbf5f0a613131113d6f3e8a569578d29c439af))
- feat(ppx): @plural names a view's plural and an uploadable field's store ([a6a0fb0](https://github.com/ReventlessDev/reventless-core/commit/a6a0fb085ca528afafafd78b23fbb84c6823fcd1))
### 2026-11-08
- feat(aws): an automation on AWS hears its command's outcome from the DCB command Lambda ([c9e7edf](https://github.com/ReventlessDev/reventless-core/commit/c9e7edf1c4906238d3a499403335b56f34f6cfd4))
- feat(core): an inbound caller hears the target's refusal, and an unheard refusal is a warning ([3ed23f9](https://github.com/ReventlessDev/reventless-core/commit/3ed23f963fd3abf79d573aa6b0722cfd3e028a74))
- feat(core)!: an automation or outbound translation hears that its command was refused ([8c9b4b6](https://github.com/ReventlessDev/reventless-core/commit/8c9b4b6c643a5a9e95c85f823fbc333638224346))
### 2026-11-06
- feat(deps)!: upgrade effect to v4 ([800430a](https://github.com/ReventlessDev/reventless-core/commit/800430a82897d747626528c24d50cda33e2a6aa0))
### 2026-11-03
- feat: the API's line names the door a command came through ([e1f707f](https://github.com/ReventlessDev/reventless-core/commit/e1f707f2bff6e6fe29c43557e294b86a07c075fc))
- feat: each command's outcome is written as a line of its own ([84e5e3f](https://github.com/ReventlessDev/reventless-core/commit/84e5e3fa4d77e629c6f72d9079a8f82f6b26a5ac))
- feat(local): the command outcomes can be read by the flows they started ([e43819d](https://github.com/ReventlessDev/reventless-core/commit/e43819da448ab09ea39a39636a0ef065e3f0c34b))
### 2026-11-02
- feat(local): the local platform keeps every command outcome ([252ed2e](https://github.com/ReventlessDev/reventless-core/commit/252ed2ea46f2634b86851aea402e94af7c371f10))
- feat: a view row knows its last change, and the local platform keeps every change ([1a1fd71](https://github.com/ReventlessDev/reventless-core/commit/1a1fd7117d9837696a7c0080dcd6f0983e57780c))
### 2026-10-30
- feat(spec): an aggregate keyed by its owner's id refuses other callers ([e05f287](https://github.com/ReventlessDev/reventless-core/commit/e05f287eee959d26190af494691c4fa472797cad))
### 2026-10-29
- feat(core)!: the caller's IP address leaves the messages a request causes ([aa9e8c7](https://github.com/ReventlessDev/reventless-core/commit/aa9e8c79c0360528a5cfeda2bb88d1da52f28674))
- feat(upload): an upload's path carries nothing a person typed ([456c88c](https://github.com/ReventlessDev/reventless-core/commit/456c88c4ccee6a50943e3a71011a2e78aef0d770))
### 2026-10-29
- feat(core): a handler drops a command it has already handled ([605862b](https://github.com/ReventlessDev/reventless-core/commit/605862bba765b1501eb19d08f3924bf619159e21))
- feat(infra): a message a mapping derives gets a stable id and names its parent ([a72a08f](https://github.com/ReventlessDev/reventless-core/commit/a72a08f9af4440eff5fa36e9a364a426bc70918c))
- refactor!: a read model hears another plugin only through an Extension and a slice ([15c7cae](https://github.com/ReventlessDev/reventless-core/commit/15c7cae214d5aa04404779fcd87a8429aad1965c))
### 2026-10-25
- refactor(accounts): the accounts file and the store that reads it are called accounts ([9462c95](https://github.com/ReventlessDev/reventless-core/commit/9462c951b562bee8c4c82219feaaa4dedaec989b))
### 2026-10-25
- feat(admission): the open-roles view marks itself, and the shell's key names its query ([4b91015](https://github.com/ReventlessDev/reventless-core/commit/4b910153c3c477b6830ce4636b93ed5b4dfde482))
### 2026-10-25
- feat!: an inbound translation is handed its caller ([e7e9902](https://github.com/ReventlessDev/reventless-core/commit/e7e990282d47941cf7c1934b4e240f73f48026b3))
- feat(spec): a plugin composes slices an installed package provides ([521d77a](https://github.com/ReventlessDev/reventless-core/commit/521d77aa01def679aab41f09c079850d6fe43e64))
- feat: a plugin declares per role how a person is admitted, and the local platform honors the self-service and provisioned halves ([9c37bf5](https://github.com/ReventlessDev/reventless-core/commit/9c37bf50f15cac1703bf2c351713518121a56211))

### 2026-10-24
- feat: a door open to anonymous callers is limited per source address, and answers Throttled past the limit ([259a671](https://github.com/ReventlessDev/reventless-core/commit/259a671969dd25579d26227a8fe80cba3194f0aa))
- feat: a stash capability holds a value for minutes outside the log and hands it over once ([627f285](https://github.com/ReventlessDev/reventless-core/commit/627f28529ead2d2d31bdd091c9f42e7faca40f6f))
- feat!: an inbound translation is async and handed the platform's capabilities, and its audit row withholds sensitive fields ([dae6049](https://github.com/ReventlessDev/reventless-core/commit/dae6049e084f81408a494a2cd2011ec564dda65c))
### 2026-10-22
- feat(aws): a new account gets a domain user id, carried as a token claim from a pool-scoped identity store ([ccfc90c](https://github.com/ReventlessDev/reventless-core/commit/ccfc90ced0c211cab23843864a2b4e580001b3ae))
### 2026-10-22
- feat(aws)!: the host shell's config.json names the identity provider under the neutral keys only ([6ce24ba](https://github.com/ReventlessDev/reventless-core/commit/6ce24ba7dde27da02f76f7f9f6284ad09a48f15a))
### 2026-10-22
- fix(core): a typed id links to the view in its own chapter ([5420e30](https://github.com/ReventlessDev/reventless-core/commit/5420e302b835e11f6b85293239869776068120da))
### 2026-10-21
- feat(aws): a UI bundle uploads as one resource, putting only the files that changed ([9e28682](https://github.com/ReventlessDev/reventless-core/commit/9e286829817c6679aace100b3f17195a777a4cf4))
### 2026-10-21
- docs: the API guide says what a client does with each rejection cause, and which codes the platform reserves ([2257948](https://github.com/ReventlessDev/reventless-core/commit/225794886f1103c8f9434b2e86b555d99cf9d2ae))
### 2026-10-21
- docs: a state view's row key is module Id in the docs and rules ([e863360](https://github.com/ReventlessDev/reventless-core/commit/e8633601dcb9ecf8a4ad21293b8e81d698e19a2f))
- docs: a component's definition is a read-side or write-side def in the docs, as in the code ([432522f](https://github.com/ReventlessDev/reventless-core/commit/432522f2884ad547bc447a1211c16a9156467bb6))
### 2026-10-21
- docs: the decision is the docs' word for a write-side component's logic file ([38ae6d8](https://github.com/ReventlessDev/reventless-core/commit/38ae6d827cb4908c601df925576f79fa6aa09319))
- docs: prose and comments spell American, and check:spelling lists any British spelling left ([3899604](https://github.com/ReventlessDev/reventless-core/commit/389960431a8900520a6c5a6549d76cdcbdd733d5))
- docs: the glossary defines chapter, section, view, error, rejection, delegate and row, and what the UI draws from a view is a page ([56c6f6a](https://github.com/ReventlessDev/reventless-core/commit/56c6f6a6a4a3d2c3cd5490b72ad8eb57f9b2cda9))
- docs: multi-source is the word for a view fed from more than one log, and extension pages name the component, not a port ([2cd64d0](https://github.com/ReventlessDev/reventless-core/commit/2cd64d06cb6ecd5f9ddaf06fdcb902350dec6038))
### 2026-10-19
- style(doc): arrows leaving an event are its orange, a lighter one ([0ec61ab](https://github.com/ReventlessDev/reventless-core/commit/0ec61ab385a7a1a7ea35b67d8da5366823716061))
### 2026-10-18
- feat(spec,aws,local): tell the host shell which environment it runs in, and write local host UI files into a chosen assetsDir ([4f896d1](https://github.com/ReventlessDev/reventless-core/commit/4f896d13ae9ec0d211c33dbd9271e7197cfebc41))
### 2026-10-17
- refactor(spec): remove the slices' unused heartbeatInterval ([2893b12](https://github.com/ReventlessDev/reventless-core/commit/2893b1209a457559a779edd188825630639776bb))
### 2026-10-16
- feat!(inbound): a translation slice can declare a signed webhook URL ([0ad6994](https://github.com/ReventlessDev/reventless-core/commit/0ad69949fcc91c2756c60ca8cb120dd468841d8b))
### 2026-10-16
- fix(auth)!: only operators read the framework's own stores ([a2fd202](https://github.com/ReventlessDev/reventless-core/commit/a2fd2022b6876dae855b185df7f8263353fc971d))
### 2026-10-16
- docs(automation): running on a time, in the guide and the shop ([82d1630](https://github.com/ReventlessDev/reventless-core/commit/82d1630ce75e6597321f9a5f0bd2e01ba5385865))
### 2026-10-16
- feat!: an automation's process takes ~now, and collect the event's recorded time ([8c8f3f5](https://github.com/ReventlessDev/reventless-core/commit/8c8f3f570474b1658b605b726077debc7d6a1dc7))
- feat(local): sweep pending automation items, as AWS does ([96acec0](https://github.com/ReventlessDev/reventless-core/commit/96acec0ba226ee560790bd14b6fd38e44328a47c))
- feat!: schedules take a Schedule.time, run on EventBridge Scheduler on AWS ([2d74557](https://github.com/ReventlessDev/reventless-core/commit/2d74557a6304917ded8f2b9f4107af9298c91ac0))
### 2026-10-10
- feat!: a command's rule is looked up by its name, without a cast ([5f02c40](https://github.com/ReventlessDev/reventless-core/commit/5f02c4081d077bf4a6951d8c9b2b16553a8ca87b))
### 2026-10-09
- fix: an inbound translation is gated alike on every door, and encodes its commands by schema ([6ec3ce6](https://github.com/ReventlessDev/reventless-core/commit/6ec3ce672e53e2c162c64a90d103be691391be5e))
- feat(gwt): automation and translation tests take the slice as written, and the sidecars read them ([93a0919](https://github.com/ReventlessDev/reventless-core/commit/93a0919a0d66730cf9bf89144ad8fba3cb025332))
### 2026-10-05
- feat(deploy): a caller's private registry and its own change detection ([1675b64](https://github.com/ReventlessDev/reventless-core/commit/1675b645c5f3cd5fb9e9a425efedfb7ea7730e1e))
### 2026-10-05
- feat(deploy): a plugin names its own region, and can stay out of review environments ([7edd318](https://github.com/ReventlessDev/reventless-core/commit/7edd3187f51f74e57c331b1cb417b17de8067b58))
- fix(deploy): a review stack deploys against its own stacks, not its base's ([a581331](https://github.com/ReventlessDev/reventless-core/commit/a581331c87f9565a5d20f1f8da12ac21d4b9b995))
- feat(deploy): the deploy workflow names its state backend ([a370346](https://github.com/ReventlessDev/reventless-core/commit/a3703461bae9dc22c098315a09bbabcf0c5816b1))
### 2026-10-01
- fix: check a plugin's roles against the user pool's groups ([ddb3c42](https://github.com/ReventlessDev/reventless-core/commit/ddb3c422b7226a19800e781abd5f03af18867007))
- docs: automation and translation slices no longer decide Aggregate vs DCB ([bf0cd2e](https://github.com/ReventlessDev/reventless-core/commit/bf0cd2e93a2f26f90f5f7499283647ed6d6ed821))
### 2026-10-01
- feat!: roles a plugin declares, groups a platform provides ([43daace](https://github.com/ReventlessDev/reventless-core/commit/43daace6ca588afe22562d079af1e6f1da81942e))
- docs: what an operator is, and how it relates to the admin role ([991c6e4](https://github.com/ReventlessDev/reventless-core/commit/991c6e4d031c8c914d906123056a2820020c4df8))
### 2026-10-01
- feat(spec, core, gwt, ppx): a command acts only on what its caller owns ([2636f0e](https://github.com/ReventlessDev/reventless-core/commit/2636f0ee44797ee2c0b0c40a7107cf306113173f))
### 2026-09-27
- feat(gwt): a view's failing scenario points at project, not evolve ([1cb5cd3](https://github.com/ReventlessDev/reventless-core/commit/1cb5cd3651ec9830abac2676142a40d311d0b77c))
### 2026-09-25
- fix(core): an identity is published as a string, not a UUID ([f3781ba](https://github.com/ReventlessDev/reventless-core/commit/f3781ba5cae75f156175f649d51f32c3ca053907))
### 2026-09-24
- docs: commandTransition replaces @allowedStates in the PPX guide ([6f7ba20](https://github.com/ReventlessDev/reventless-core/commit/6f7ba20146d181a9999f1dd2cd62ab26a051a3b7))
- feat(ppx): the reader prints every attribute the PPX reads ([012f999](https://github.com/ReventlessDev/reventless-core/commit/012f9990d8151651a7384d2fc39377792de9e8a8))
### 2026-09-24
- feat(dcb): a command reference no decision reads by stays out of the query ([3ae149a](https://github.com/ReventlessDev/reventless-core/commit/3ae149ae91ebab63413be57df5827c5fd4390160))
### 2026-09-23
- refactor(tests): the plugin's example file takes the companion suffix too ([9eef47b](https://github.com/ReventlessDev/reventless-core/commit/9eef47b16a705a507d0f7e9e9bdc60cd356dca70))
- docs(gwt): the guide teaches example files, and its links resolve again ([f9beaaf](https://github.com/ReventlessDev/reventless-core/commit/f9beaaf280dc150f7e98732bea4d12feb219279c))
### 2026-09-21
- fix(deps): update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))
### 2026-09-21
- feat(examples): the hybrid example types its ids ([e7a88a9](https://github.com/ReventlessDev/reventless-core/commit/e7a88a9883e04f41ff39c7fb5f709a14e9005772))
### 2026-09-21
- feat(examples): the DCB example types its ids ([2efb86f](https://github.com/ReventlessDev/reventless-core/commit/2efb86f0cf53c804c55fd930ecc897eea60c91e3))
### 2026-09-16
- feat(core): fail the build when an extension cannot find its slice's partition key ([cf2b093](https://github.com/ReventlessDev/reventless-core/commit/cf2b093dd5dc7cf9425cdac919cd3910fc4aeefd))
- docs: deploy and test the online shop with shop:up, shop:seed and shop:down ([460c555](https://github.com/ReventlessDev/reventless-core/commit/460c55542ab6ec2f3efc6e6e9e0093b15a813a6a))
- fix(examples): read deployed stacks from the current Pulumi login ([2c639c6](https://github.com/ReventlessDev/reventless-core/commit/2c639c6771f829ece2f71aef4143230a81fbe2bc))
- feat(aws): let a stack declare itself disposable ([a8a8f29](https://github.com/ReventlessDev/reventless-core/commit/a8a8f29bccb7ed9994dea11aefb059953be4b095))
- fix(aws): stop a plugin stack that does not name its platform ([8ba09da](https://github.com/ReventlessDev/reventless-core/commit/8ba09da55b72d06b19ca6b78dd9abbc744a9b167))
- feat(aws): bake the component manifest with a command, in CI and by hand ([4b0dccc](https://github.com/ReventlessDev/reventless-core/commit/4b0dccc8fc3b99874108c82db282d73cc93a48e9))
- fix(aws): make the demo accounts work on a pool that signs in by email ([97b036f](https://github.com/ReventlessDev/reventless-core/commit/97b036f86979ba55dbbf93d460fe8076c35abf1a))
- fix(aws)!: stop a deploy that finds no Lambda layer ([62957f4](https://github.com/ReventlessDev/reventless-core/commit/62957f444ab2120f672b9ac0564f786d64090864))
- feat(spec): let a slice's chapter break a partition-key tie ([2b9ae77](https://github.com/ReventlessDev/reventless-core/commit/2b9ae77e98eb42177d2bdd4977bc62bb7c7911aa))
- feat(spec)!: infer the DCB partition key per slice, and drop @partitionTag where inference agrees ([6c10161](https://github.com/ReventlessDev/reventless-core/commit/6c101611d438beea4bc9175ae8ea0ea1f6f7493b))
- docs: a new account publishes its own Lambda layer, and needs no registry token ([04d7a71](https://github.com/ReventlessDev/reventless-core/commit/04d7a71a8345852d87579a4ab36359be533a5e3b))
### 2026-09-10
- feat(spec): preparing a manifest is not an AWS errand ([bd7f8e2](https://github.com/ReventlessDev/reventless-core/commit/bd7f8e2f6132c0cacac2ab839165f21fe91eaf6c))
- feat(aws): the rest of the cast is a file, not a comment ([aa23581](https://github.com/ReventlessDev/reventless-core/commit/aa23581f09948a47fb451ec2ecf2fc2bdd8e6ee6))
- feat(aws): the first administrator is one command, not the console ([5f1a846](https://github.com/ReventlessDev/reventless-core/commit/5f1a84603b21a9feb691a08a148751c6c6e8eca8))
### 2026-09-10
- feat(spec)!: a push channel is not one provider ([a778832](https://github.com/ReventlessDev/reventless-core/commit/a778832b1abee2449faa62db9e42520f5e3a7212))
### 2026-09-09
- fix(aws): the archive asks what the layer holds, not what resolves ([fca352f](https://github.com/ReventlessDev/reventless-core/commit/fca352f7a19f0518a84944d4efd23eb98285f6bf))
### 2026-09-08
- feat(spec): a field declares the value a form opens it on ([1d541fe](https://github.com/ReventlessDev/reventless-core/commit/1d541fe497e1df2ff48b72e26a06a1b8fd3c9e06))
### 2026-09-08
- feat(core): a state view records when it reached each state ([5216f71](https://github.com/ReventlessDev/reventless-core/commit/5216f71b8dcafcb2f0c991923ebcf2438b27e347))

### 2026-09-07
- feat: a slice folder is named for its kind, without the Slice ([a400555](https://github.com/ReventlessDev/reventless-core/commit/a400555121b023823983ebe846e99cda27063c1f))
### 2026-09-07
- docs: a StateViewSlice denormalizes what its projection can maintain ([43847c2](https://github.com/ReventlessDev/reventless-core/commit/43847c22f4ca9f198af9adf7d193189bfaa29405))
### 2026-09-07
- docs: the undeclared slots path answers 200, not 404 ([7134c55](https://github.com/ReventlessDev/reventless-core/commit/7134c55df8262f429495cbae31bde17d0bcf0d79))

### 2026-09-06
- feat(ppx)!: a spec that says nothing is not a spec claiming everything ([5b18cc9](https://github.com/ReventlessDev/reventless-core/commit/5b18cc9c8c6344f6813acd1f6498f5a9c0a0b130))
- feat(dcb)!: a record inside an array is still a reference and a key ([bcb9b13](https://github.com/ReventlessDev/reventless-core/commit/bcb9b13958323d8319d7fcf25c055800e84150f3))
- refactor(traits)!: consumed facts are grouped, not suffixed ([a844b7a](https://github.com/ReventlessDev/reventless-core/commit/a844b7a99349ca20633d68cf32b95cb7677d02a4))
- feat(example): the shop draws its own tiles, faces and captions ([641f9ee](https://github.com/ReventlessDev/reventless-core/commit/641f9ee5d627c186e8c7ab60a937f31978af6154))

### 2026-09-05
- fix(ui): a declared slot module is named, not only written ([de000ba](https://github.com/ReventlessDev/reventless-core/commit/de000baf428249f64cfc719ed52df3760198b82a))
- feat(ui): a deployment can name the module that draws its own surfaces ([b43828c](https://github.com/ReventlessDev/reventless-core/commit/b43828ca50cddd31f7aefae016669fcb7c059838))
### 2026-09-03
- docs: four words that all sound alike, told apart in the glossary ([c196527](https://github.com/ReventlessDev/reventless-core/commit/c196527c395426cb9130be22d59873c8c774bcbd))
- docs: the capabilities a plugin can declare are written down, and the list says it will grow ([764e7a2](https://github.com/ReventlessDev/reventless-core/commit/764e7a27029105d3c5c164fa19cdf686d393a68e))
### 2026-09-02
- feat(aws)!: the messaging sender is configuration, and a stack can choose to only log ([23b8b4b](https://github.com/ReventlessDev/reventless-core/commit/23b8b4bfe9c70555de4d74266ca686cb427485ca))
### 2026-09-02
- refactor(spec): a command's lifecycle edge is declared one way ([dbf4a97](https://github.com/ReventlessDev/reventless-core/commit/dbf4a97194c9445cbf92fedbf0ea629a7e266ebf))
### 2026-09-01
- feat(spec): a command declares its lifecycle edge as a value ([40eee9f](https://github.com/ReventlessDev/reventless-core/commit/40eee9f7723dc05e418be680528f01967d074da4))
- feat(plugin): refuse two DCB slices that declare one command name ([8c6ec39](https://github.com/ReventlessDev/reventless-core/commit/8c6ec39cb3c6768446f46d0fc6dc04c256e2e9d9))
- feat(traits): package the notification competency ([480993b](https://github.com/ReventlessDev/reventless-core/commit/480993b007ed4cb7fc1c98feeb750655df9f9f16))
- docs(traits): how a graft arrives, and how to extract one ([8e9aac4](https://github.com/ReventlessDev/reventless-core/commit/8e9aac47fa84f63e2a11acbd55894cc5956d4a9b))

### 2026-08-31
- docs(traits): retitle the trait scaffolds as spec fragments and publish the domain-traits page ([989787f](https://github.com/ReventlessDev/reventless-core/commit/989787f93a3499ff4c299a27e19752e36ddbec65))

### 2026-08-30
- feat(example)!: model product and category images as attachment sets ([6ae18d8](https://github.com/ReventlessDev/reventless-core/commit/6ae18d896215b448177ba0516e74bfda5f88d2db))

### 2026-08-31
- docs: stop styling TODO statuses as though they were components ([ff448cf](https://github.com/ReventlessDev/reventless-core/commit/ff448cfc0b9f4b753d736a8eb6f1d6dbf804d5d8))
### 2026-08-31
- docs: correct the inbound translation slice's transport story ([04ff975](https://github.com/ReventlessDev/reventless-core/commit/04ff9756042bc1a0c9f35ada5cb1be0765baf5ee))

### 2026-08-30
- fix(example): give the catalog's demand feature its own chapter ([8fbff92](https://github.com/ReventlessDev/reventless-core/commit/8fbff92874902faa3df2bff6c595344a0ee17fb1))
### 2026-08-27
- feat(spec)!: read the port's translation table off the mapping's arms ([956348a](https://github.com/ReventlessDev/reventless-core/commit/956348a9fcb256cfff9db51809bdc27d73360e6c))
### 2026-08-23
- docs(querydb): correct when a derived @owner index needs a backfill ([b5bb586](https://github.com/ReventlessDev/reventless-core/commit/b5bb586323d0063dadbc97c16108b1b272170d1b))
### 2026-08-23
- feat(querydb): serve owner-scoped lists from an index instead of a filtered Scan ([ad26c28](https://github.com/ReventlessDev/reventless-core/commit/ad26c284b4b0650fa3f3b6109ed33bbfe8608f6d))
### 2026-08-23
- chore(ci): stop requiring an npm token to install ([523db07](https://github.com/ReventlessDev/reventless-core/commit/523db07e5030410d24742b9dffd856538c6b2263))
- fix(aws): make the identity provisioning script reachable and legible ([a5e7059](https://github.com/ReventlessDev/reventless-core/commit/a5e7059044cf8ab65a1dea92b0d70cbd6d306717))

### 2026-08-22
- feat(aws): publish identity names alongside the cognito ones ([e240d4f](https://github.com/ReventlessDev/reventless-core/commit/e240d4f01fbda20b71edf822596e634b0d4cdbc0))
- feat(aws)!: scope the active-role store to the identity provider ([08e287d](https://github.com/ReventlessDev/reventless-core/commit/08e287db9721977b818bad76671ec4c62be6f9af))
### 2026-08-22
- feat(core)!: a slice that has given up says so ([f5559ab](https://github.com/ReventlessDev/reventless-core/commit/f5559abede3a9cf2c9a48aadc69a666c46cc75bf))
### 2026-08-22
- chore(deps): pin the example host shells to alpha.82 ([852a9b9](https://github.com/ReventlessDev/reventless-core/commit/852a9b92b8ffda4d03dae117910b0ef09919ec82))

### 2026-08-21
- fix(core): make @resolves/@resolvesMany work end to end ([4c52957](https://github.com/ReventlessDev/reventless-core/commit/4c5295759dcb4b3eda4f0f4f2c1bc387fed88fcb))
### 2026-08-20
- feat(seed): choose the login from the platform's users.yaml ([74e61de](https://github.com/ReventlessDev/reventless-core/commit/74e61de8fba3ee4cc62b368ff12010f162d49db7))
### 2026-08-20
- feat(spec): type a geocoder's answer as one Geolocation value ([157be7a](https://github.com/ReventlessDev/reventless-core/commit/157be7aca4806ae19dba1f58979af13b88dc1821))
### 2026-08-20
- feat(api): emit a tagged-union state field as a GraphQL union ([3a380c0](https://github.com/ReventlessDev/reventless-core/commit/3a380c0ab055b87048d90a852ec1664f6aab6b00))
- docs: correct the lifecycle example and document @retired's constructor form ([5ec8e6d](https://github.com/ReventlessDev/reventless-core/commit/5ec8e6dd51fc11e279bfff3f89cdb598e7888429))
### 2026-08-18
- fix(api): make the by-index door answer, and let an elevated caller widen it ([0fe0c6f](https://github.com/ReventlessDev/reventless-core/commit/0fe0c6f8dec6228ecaba39577e28d780b4f79c83))

### 2026-08-17
- feat(core): let a reference name a retired row, and let an elevated caller open one ([9e2623a](https://github.com/ReventlessDev/reventless-core/commit/9e2623a4b22487561607fcc0ca19d51726069ee4))
- fix(doc): repair the site header, footer, and vertical rhythm ([9359196](https://github.com/ReventlessDev/reventless-core/commit/93591960be317f1a6095483218f6aa67d5a656e6))
### 2026-08-16
- docs: show the decision logic on the recommended path, close out the plan ([303cf8c](https://github.com/ReventlessDev/reventless-core/commit/303cf8cb2093ececdd34555a3b62946183682996))
- docs: rewrite the AWS getting-started, state the MCP position, trim repeats ([76e68f2](https://github.com/ReventlessDev/reventless-core/commit/76e68f25b6864b21d57034c961425477c0612c2b))
- docs: reconcile the guide's contradictions, retire duplicate pages, add ops ([0f764bb](https://github.com/ReventlessDev/reventless-core/commit/0f764bb37458400fcb31ec4adcb29662751dea74))
- docs: explain DCB before using its vocabulary, and state the Postgres position ([95f7590](https://github.com/ReventlessDev/reventless-core/commit/95f75900943b700810ac6f5308b70dec9f82e898))
- docs: add an authorization guide, repair the glossary, sweep the mechanics ([4b447f6](https://github.com/ReventlessDev/reventless-core/commit/4b447f6333501ffe0c0f530aa6bec51fc12d8e65))
- docs: replace APIs that no longer exist with the ones that do ([1ba3ce4](https://github.com/ReventlessDev/reventless-core/commit/1ba3ce4e31d968627477d24578c119f6a21d222a))
- docs: correct entry-path facts and remove references readers cannot follow ([e9a45b2](https://github.com/ReventlessDev/reventless-core/commit/e9a45b2f53e7b0a49a25c756127706b6b56705b5))
- docs: put provider-authoring and framework-internals pages in the right section ([73ccecf](https://github.com/ReventlessDev/reventless-core/commit/73ccecfbc92420a71fbd06216b41bcb8e550d2eb))
- docs: split the App Guide into a spine you follow and a reference you consult ([1af4ff7](https://github.com/ReventlessDev/reventless-core/commit/1af4ff7def88e2741b1128163bc007554c3239cd))
- docs: make running the example a path of its own, and correct what it claims ([4ec4e4b](https://github.com/ReventlessDev/reventless-core/commit/4ec4e4b2f4607185ae5be178d4fe7412d80c2c3b))
- docs: add an evaluator section and reframe the site around four audiences ([d77c2e4](https://github.com/ReventlessDev/reventless-core/commit/d77c2e44099bbd41787827573c7dac42b7948d4e))
### 2026-08-16
- feat(core): let @retired name a lifecycle state, not only a boolean ([6bb346b](https://github.com/ReventlessDev/reventless-core/commit/6bb346b4f6a5f33826fc24537953482a76067177))

### 2026-08-15
- refactor(core): rename the lifecycle annotation and the field it fills ([28eb3af](https://github.com/ReventlessDev/reventless-core/commit/28eb3afc6c6052b5043e1ab869b1c262683555d3))
- docs(core): document @retired and refresh the contracts it moved ([c5dcb01](https://github.com/ReventlessDev/reventless-core/commit/c5dcb015c0c7113ce3051d0ffe4587b6a41716e5))
### 2026-08-15
- feat(aws): serve one baked manifest per journey ([16d6307](https://github.com/ReventlessDev/reventless-core/commit/16d63071f059cf1fc7025f9be9206dda51f71053))
### 2026-08-15
- feat(examples): make products queryable by category ([2a132e0](https://github.com/ReventlessDev/reventless-core/commit/2a132e0b88e6bd310c81749c1c452e469dc78b2a))
- feat(examples): give a category an image ([ad1b741](https://github.com/ReventlessDev/reventless-core/commit/ad1b7416ea6a4392dada097bc45f707e24bdbd2a))
- docs(app): write the UI configuration guide for app developers ([01b0151](https://github.com/ReventlessDev/reventless-core/commit/01b01516e868db688458870abd6648e08a703a0e))

### 2026-08-14
- docs(app): document how to configure the generated UI ([235a034](https://github.com/ReventlessDev/reventless-core/commit/235a034a0b3c64cbdc8a341453aa03d2d977c859))
### 2026-08-13
- feat(aws): narrow the token to the role a caller chose to act as ([194332f](https://github.com/ReventlessDev/reventless-core/commit/194332fa0af8e13417f72d57904e2ed469747dde))
### 2026-08-12
- feat(ppx): let a field say @owner instead of spelling out its schema ([3bb0a4b](https://github.com/ReventlessDev/reventless-core/commit/3bb0a4bf3e5823fa929815fbe6f47203ba7958d7))
### 2026-02-12
- feat: add GitHub Pages deployment with multi-version documentation ([3e9ccfd](https://github.com/ReventlessDev/reventless-core/commit/3e9ccfd4726ed99c518cbfa42c35aeb71e4eb53d))
- **Breaking Change**: rename Behaviour to Behavior (British to American spelling) - all references to Behaviour module must be updated to Behavior ([6575f44](https://github.com/ReventlessDev/reventless-core/commit/6575f4415fa0fb27472f3520038f158dd624da03))
- fix: update sury GitHub repository URLs (qa-requested) ([57a8bd8](https://github.com/ReventlessDev/reventless-core/commit/57a8bd86862c579e1dbc055f668389c186fc2c03))
