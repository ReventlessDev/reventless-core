# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Context

This is **reventless-core** - one of two split monorepos:
- **This repo (core)**: Framework core, AWS adapters, ReScript bindings (16 packages)
- **Related repo (UI)**: [reventless-ui](https://github.com/yourorg/reventless-ui) - React components (2 packages)

The UI repo depends on `rescript-moment` from this repo via file reference, requiring both repos to be co-located.

## Monorepo Folder Structure

This is a Lerna monorepo. Packages are organized by type — **always place new packages in the correct root folder**:

| Folder | Purpose | Examples |
|--------|---------|---------|
| `rescript/` | ReScript bindings for JS/npm libraries | `rescript-uuid`, `rescript-graphql-yoga` |
| `reventless/` | Reventless framework + extension packages | `reventless-spec`, `reventless-local` |
| `examples/` | Example applications | `examples/online-shop-aggregates/`, `examples/online-shop-dcb/`. |
| `traits/` | Domain traits — host contract + scaffold templates + conformance suite, grafted onto an example's aggregate | `traits/address-geocoding` |
| `values/` | Value-type families — types made with `Reventless.Value.Make`, their rules as data and their words; no host contract, nothing grafted | `values/energy` |
| `packages/` | Build tooling and documentation only | `doc` |

All six folders are Lerna workspaces (`lerna.json` packages) and pnpm workspaces (declared in `pnpm-workspace.yaml`).

## Build Commands

Use Node v24.22.2 (specified in `.node-version`) and pnpm 10 (enforced via `packageManager` + `corepack`). See [docs/guides/pnpm-guide.md](docs/guides/pnpm-guide.md) for an npm→pnpm reference.

### Monorepo-level commands
```bash
pnpm install                   # Install root dependencies
pnpm run build                 # Build all packages
pnpm test                      # Run tests in all packages
pnpm run clean                 # Clean all packages
```

### Per-package commands (run from the package directory, e.g. `reventless/local/`)
```bash
pnpm run build                 # rescript build
pnpm run start                 # rescript build -w (watch mode)
pnpm run rebuild               # clean + build with dependencies
pnpm test                      # jest
pnpm run dev                   # jest --watchAll
```

### Running a single test file
```bash
pnpm run test:file MessageTest           # from the repo root; arg is a path pattern
pnpm run test:file tests/message         # a directory works too
```

**Do not reach for a bare `pnpm exec jest`.** The tests are ESM, so Jest needs
`NODE_OPTIONS='--experimental-vm-modules'` to load them at all; every `test*`
script sets it and `pnpm exec` does not. Without it, *every* suite fails with
`SyntaxError: Cannot use import statement outside a module` — the run exits 1,
so CI is safe, but it is a confusing way to lose ten minutes. `test:file` is the
single-file form that carries the flag.

### Publishing
```bash
pnpm exec lerna publish        # Version and publish all changed packages
pnpm exec lerna version        # Version only without publishing
```

## Commit Message Conventions

This project uses [Conventional Commits](https://conventionalcommits.org) for automated versioning and changelog generation via Lerna.

### Dependency Updates

Categorize dependency updates based on their **impact** to determine changelog visibility:

**Include in changelog (`fix:` or `feat:`):**
```bash
# Security updates - ALWAYS include
fix(deps): update package-x to address CVE-2024-xxxxx

# Bug fixes via dependencies
fix(deps): update aws-sdk to fix S3 multipart upload issue

# Breaking changes (triggers major version bump)
feat(deps)!: upgrade rescript to v12 (breaking change)

# New features from dependencies
feat(deps): add new aws-sdk feature for improved performance
```

**Exclude from changelog (`chore:`):**
```bash
# Routine patch updates with no functional impact
chore(deps): update dev dependencies to latest patches

# Build tooling updates
chore(deps): update lerna to v8.2.5
```

**Key principle:** If a dependency change affects users, fixes a bug, adds a feature, or has security implications, use `fix:` or `feat:` so it appears in the CHANGELOG. Use `chore:` only for routine maintenance updates.

## Architecture

Reventless is an **event-sourced CQRS framework** for serverless infrastructure, written in **ReScript** (formerly ReasonML/BuckleScript).

### Package Hierarchy

1. **reventless-spec** - Type specifications and interfaces (defines aggregate, read model, plugin specs)
2. **reventless** - Core framework (provider-agnostic components and adapters)
3. **reventless-aws** - AWS-specific implementations (DynamoDB, Lambda, SQS, SNS, S3 adapters)
4. **rescript-*** - ReScript bindings for various JS libraries (aws-sdk, pulumi, uuid, etc.)

### Core Components (in `reventless/core/src/components/`)

- **Aggregate** - Event-sourced aggregate root with CommandTopic, EventLog, CommandGenerator
- **ReadModel** - Query-side projection consuming events via EventCollector
- **Plugin** - Deployable unit containing aggregates, read models, extension points
- **Platform_Admin** (in `src/admin/`) - Built-in platform components (Plugin aggregate, read model, extension point, cloner)

Component structure pattern (documented in `packages/doc/docs-framework/inner-workings/component-structure-pattern.md`):

**Core Files (Required):**
- `Component.res` - Type definitions and outputs
- `Component_Builder.res` - Factory for creating components using functors

**Optional Files:**
- `Component_Adapter.res` - Provider-agnostic adapter interface for infrastructure dependencies
- `Component_Operations.res` - Runtime business logic implementation (type-safe operations)
- `Component_Callback.res` - Runtime handlers (where applicable)

See the documentation for detailed explanations and examples using EventLog as a complete example.

### Plugin Composition Roots

Plugin packages (`examples/*/catalog/`, `examples/*/ordering/`, etc.) contain a **generated** composition root at `src/Plugin.res`. This file is produced by `generate-plugin` (from `reventless-spec`) before each build:

- `prebuild` script runs `generate-plugin src/` automatically before `rescript build`
- `src/plugin.json` (optional) sets the plugin name and heartbeat interval, and may list `slicesFrom`: packages whose slices the plugin composes as its own (aliased at the top of `Plugin.res`; a body opening `module Make = (` is applied to the module the entry's `with` names). Slices only — see `packages/doc/docs-app/components/plugin.md`
- The generator scans `src/` by folder name (e.g. `Aggregate/`, `StateChange/`) and wires all discovered components
- `src/Plugin.res` is committed to git — CI compiles it directly without re-running the generator

A second committed artifact sits beside it: `src/LifecycleModel.res`, what the plugin's own GWT scenarios say about each command's lifecycle edge (from-set, target, Collection-vs-Instance). `Plugin_Structure` prefers it to the spec's `commandTransition` switch where it says anything and falls back to the switch where it is silent, publishing which side answered as `commandDef.allowedStatesSource`. The exception is `Unrestricted`, whose from-set the model never narrows.

- Written by **`pnpm run check:lifecycle:update`**, not by `generate-plugin` — the sidecars it harvests are produced by the build the generator runs *before*, so a generator-written model would always be one build stale. The generator only *references* it, and only when the file is on disk.
- Refresh it in the commit that moves it, like the GraphQL goldens: `pnpm run check:lifecycle` fails on drift, and CI runs it.
- After a first harvest, re-run `generate-plugin` (`pnpm run generate` in the plugin) so `src/Plugin.res` picks up `~lifecycleModel=LifecycleModel.model`. The root `build` is a chain of `rescript build` invocations and does **not** fire per-package `prebuild`.

A third, `event-shapes.json` beside the plugin's `package.json`, records what each log stores: every event type's stored shape (pinned names, not names in the code), version, tag keys and partition, read off the compiled schemas (`EventShapes`). `pnpm run check:event-shapes` fails when it is stale and when a change would leave events a kept deployment holds unreadable, comparing with the file on the branch that feeds each kept deployment (`environments.yaml`; production only once its branch holds a file); `check:event-shapes:update` rewrites it. `generate-plugin` writes `tests/EventShapes_GWT.res` for every plugin that stores events, which fails on a stale file, and exports `aggregateEventSchemas` beside `dcbSliceSchemas`. Refresh it in the commit that moves it.

The generator also passes `~identities=[CategoryId.key, …]`: each `<Name>Id.res` in the plugin's own `src/` that calls `Id.Make(`. A field typed by one of these identities that no view lists is logged as information at start, not as a warning; an identity from a spec package keeps the warning, since its field needs an `@ref`.

Plugin modules are referenced from the platform as `<Namespace>.Plugin.Make(Platform)` (e.g. `CatalogPlugin.Plugin.Make(Platform)`).

**Convention:** Each `Extension/` file exposes its mapping as `module Mapping` (not a descriptively named variant). The generator references it as `ExtensionFile.Mapping`.

### Adapter Pattern

The framework separates **deploy-time** (Pulumi infrastructure) from **runtime** (Lambda handlers):
- `src/adapter/` - Deploy-time adapter interfaces
- `src/adapter/Runtime/` - Runtime builders for different deployment strategies (Single, PerAggregate, Micro)

AWS adapters in `reventless/aws/src/adapter/` implement:
- EventLog storage → DynamoDB
- CommandTopic/EventTopic channels → SQS (FIFO), SNS
- QueryDb → DynamoDB
- Task buckets → S3

### Key Patterns

**Builder pattern with module types**: Components use first-class modules for type-safe configuration
```rescript
module type T = {
  module Spec: Reventless.Aggregate.Spec
  let make: (~opts: Pulumi.ComponentResource.options=?) => component
}
```

**Pulumi.Output.t wrapping**: All infrastructure values are wrapped in `Pulumi.Output.t<'a>` for deploy-time/runtime separation

**sury-ppx**: Uses the `@schema` attribute for automatic JSON serialization via sury

### ReScript Configuration

Packages use `rescript.json` with:
- `sury-ppx/bin` PPX for schema generation
- `-open RescriptCore` flag
- CommonJS output with `.res.js` suffix

### ReScript LSP

A ReScript language server plugin is configured for Claude Code, providing type-aware code intelligence for `.res` and `.resi` files:
- **hover**: Full type signatures with expanded type definitions
- **goToDefinition**: Cross-file symbol resolution within the monorepo
- **findReferences**: Find all usages of a symbol
- **documentSymbol**: List all symbols in a file

Prerequisite: `pnpm add -g @rescript/language-server` (v1.72.0+). The plugin lives at `~/.claude/plugins/marketplaces/claude-code-lsps/rescript-lsp/`.

Not supported by the ReScript LSP: `workspaceSymbol`, `goToImplementation`, `callHierarchy`.

## Documentation

The `packages/doc/` directory contains a Docusaurus-based documentation site.

### Running the docs locally
```bash
pnpm --filter ./packages/doc install
pnpm --filter ./packages/doc run start   # Start dev server with hot reload
pnpm --filter ./packages/doc run build   # Build static site
pnpm --filter ./packages/doc run serve   # Serve built site
```

### Documentation Structure (`packages/doc/docs/`)

- **index.md** - Introduction to Reventless (methodology, programming model, framework overview)
- **get-started.md** - Getting started guide
- **advanced.md** - Advanced usage scenarios
- **rescript-syntax.md** - ReScript language reference
- **reventless-components-overview.md** - High-level component overview with diagrams
- **reventless-component-relations.md** - How components interact
- **reventless-components/** - Detailed docs for each component:
  - aggregate.md, readmodel.md, plugin.md, extensionpoint.md, extension.md, task.md, api.md
- **reventless-common-modules/** - Shared module docs (Id, config, counter)
- **inner-workings/** - Framework internals:
  - framework-inner-workings.md, messages.md, pulumi.md, aws-lambda.md, resources.md, serialization.md
- **troubleshooting/** - Common issues and solutions

## Code Smells to Avoid

From the codebase documentation:
- `...->ignore` in ReScript
- `...->Pulumi.Output.apply(_, ...)` - prefer piped version
- `option(Pulumi.Output.t('a))` - this type combination doesn't work correctly

## Packages in This Repo

**`reventless/` — Framework packages:**
- `reventless-spec` — type specifications and interfaces
- `reventless` — core framework (provider-agnostic)
- `reventless-aws` — AWS adapters (DynamoDB, Lambda, SQS, SNS, S3)
- `reventless-local` — local platform for dev and testing (in-memory or SQLite backend, selected via `Backend.Memory`/`Backend.Sqlite` or `REVENTLESS_LOCAL_BACKEND`)
- `reventless-interop` — JS interop helpers
- `reventless-seed` — reusable harness for seeding a platform through its public GraphQL command API (transport, deterministic randomness, view verification); domain adapters live in the consuming app
- `reventless-standin` — stand-ins for the things and services at an app's edge: one twin per row of the view that lists them, sending through the inbound translations' webhook doors at a speed. Its runtime suite starts `reventless/standin/fixture` (private, a small charging app) as a child process
- `reventless-registration` — self-registration as a library of slices (verify-then-create, admission per role); an app's plugin lists it in `slicesFrom` with `"with": "Admission"`, and its scenarios ship in its `conformance/` folder as suites over the app's table, which a plugin applies in one test file (`examples/online-shop-hybrid/registration` applies them under its own table and under one that admits staff by invitation). Local platform only until the AWS anonymous door exists
- `reventless-layer-builder` — Lambda layer builder (private)

**`rescript/` — ReScript bindings:**
- `rescript-aws-sdk`, `rescript-pulumi-pulumi`, `rescript-pulumi-aws`
- `rescript-uuid`, `rescript-fast-csv`, `rescript-hash-object`
- `rescript-node` — Node.js standard-library bindings (`NodeStreams`, `NodeZlib`, `NodeUtil.parseArgs`), `rescript-ssh2`
- `rescript-graphql-yoga` — bindings for graphql-yoga v5
- `rescript-jest` — shared Jest-global bindings (`JestGlobals`) with throwing `expect`; the single repo-wide Jest binding for hand-written tests (replaced `@glennsl/rescript-jest`). Its `Jest` module carries glennsl's API on the same behavior, so a glennsl suite moves over by swapping the dependency; new tests use `JestGlobals`. Its tests run fixture suites in a child Jest on 29 and on 30 (`@jest/core` aliased as `jest-core-30`; an alias of `jest` itself would take over the root `jest` bin)
- `rescript-moment` (shared with UI repo via file reference)

**`examples/` — Example applications:**
- `examples/online-shop-aggregates/` — aggregate-based plugin examples
- `examples/online-shop-dcb/` — DCB-based plugin examples

**`traits/` — Domain traits (framework packages never import one; only examples do):**
- `trait-address-geocoding` — host contract, emitter and conformance suite for grafting address geocoding onto an aggregate; specimen host is `examples/online-shop-hybrid/ordering` (`Customer`). Exports `capabilityNeeds`, which its host names on the outbound slice's spec so the deploy gate can check it.
- `trait-attachments` — the same shape for an ordered attachment set with a primary and captions on a StateChangeSlice; specimen hosts are the catalog's `ProductImages` and `CategoryImages`. Named for the *set*: `FileAttachment` is reserved for the unbuilt scanning-and-retention trait every analysis uses that name for.
- `pnpm run check:traits` packs each trait and builds its specimen host from the tarball (`scripts/check-trait-pack.mjs` lists the pairs). It does the same for `reventless-registration`, whose host it regenerates and tests from the tarball, and checks every file the package tracks is packed; `node scripts/check-trait-pack.mjs <dir>` checks one entry.
- **A reused package (registration, the traits) names the framework as peers, with a range**, so an app moves the framework and the package separately: each framework package it compiles against (`rescript.json`'s dependencies and PPXs, `sury`, `sury-ppx`) is a peer `workspace:^` and a dev dependency `workspace:*`, never under `dependencies`. `check:traits` reads the packed manifest for that and runs the chain at both ends of the range: the workspace's framework, and the published framework the lower end names (with the framework packages the host reaches that pin it). The lower end is the workspace's version as publishing writes it; to claim an older one write the peer as a plain `^<version>`, which only a green lower-end pass justifies, and raise it in the commit that makes the package use something newer.

**`values/` — Value-type families (not traits: no rules a host keeps, no contract, no conformance suite, no graft):**
- `values-energy` — `EvseId`, `ChargePointId` and `MeterReading` (with `MeterReading.delivered`), namespace `ValuesEnergy`; its tests are the jest project `values-energy`. `check:traits` does not check it.

**`packages/` — Build tooling and documentation:**
- `doc` — Docusaurus documentation site

**Packages in UI Repo (separate repository):**
- `reventless-ui`, `routes`

The UI repo references `rescript-moment` from this repo using: `"file:../../../reventless-core/rescript/moment"`

## Repo conventions

### Command-line tools

Every bin reads its arguments through `Reventless.CliArgs` (in `reventless-spec`), which wraps Node's `util.parseArgs` (bound as `NodeUtil` in `rescript-node`). A tool exports `cli: CliArgs.cli<args> = {bin, usage, parse}` — `usage` starting `Usage: <bin> …` — and `main = () => CliArgs.run(cli, args => …)`. That gives every tool the same behavior: `-h`/`--help` anywhere prints the usage to stdout and exits 0; a usage mistake prints `<bin>: <message>` and the usage to stderr and exits **2**; a run that failed exits 1. No top-level call: a `run-*.mjs` wrapper calls `main`, so a test can import the module, and `CliArgs.observe(cli, argv)` checks the command line without a process.

### `.res.mjs` tracking

Most ReScript packages here use `package-specs.in-source: true`, so compiled `.res.mjs` files land alongside `.res` sources. The convention is:

- **Tracked**: outputs under `src/`. Either a publish-surface deliverable, shared workspace state, or — for monorepo `examples/` apps — the entry point that Pulumi (`Main.res.mjs`) and `pnpm run run` (`Main.res.mjs` + transitive `Plugin.res.mjs` etc.) resolve at runtime. They must be what the current sources and PPX compile to: `pnpm run check:fresh-outputs` (CI, straight after the build) fails when a fresh build changes, deletes or adds one, so a PPX change that moves its output commits the recompiled files with it.
- **Not tracked**:
  - **Every package's `tests/**/*.res.mjs`** — regenerated in-source by every root `pnpm run build`, so never tracked. A single root `.gitignore` rule (`**/tests/**/*.res.mjs`) ignores them all. This closes the CI dark-coverage gap: `scripts/check-jest-projects.mjs` (`pnpm run test:projects`) fails if any declared jest project discovers 0 suites. The root `build` script is a **chain of `rescript build` invocations whose order matters** — under ReScript v12's rewatch, each build-root's clean step orphans the in-source `type: dev` test outputs of packages *in its dependency graph but outside the current root*, so the chain re-emits them last: (1) `rescript build` (framework + `local`/`aws`/`gwt` tests); (2) the three `examples/*/platform-local` builds (example plugins); (3) the three `examples/*/platform-aws` builds (regenerate the tracked deploy `Main.res.mjs` — a warm root build otherwise drops them; these must precede step 4 because they orphan `spec`); (3b) `examples/online-shop-hybrid/seed-data`, the only example package with `type: dev` tests, which compile only when it is a build root, then `reventless/standin/fixture`, the stand-in runtime's test app, whose graph holds the framework — both before step 4, which re-emits the framework tests they orphan; (4) `reventless/core` → `reventless/interop` → `reventless/spec`, **in that dependency order** (`core` depends on `interop`+`spec`, so building `core` first then the leaves last leaves all three emitted); (5) `reventless/standin` → `reventless/seed-aws` → `reventless/seed`, again in dependency order, because the `platform-aws` builds in step 3 carry the seed packages in their graph and orphan their test outputs, and `standin` depends on `seed`; (5b) `rescript/effect`, whose `type: dev` tests compile only when it is a build root; it depends on `rescript/jest`, so it orphans that package's tests and must precede step 6; (6) `rescript/jest`, last so that no root carrying it in its graph orphans its test outputs afterwards; it depends on nothing, so building it orphans nothing. Reordering or dropping a step silently drops a package's coverage or deletes a tracked entry point.
  - Outputs under `rescript/*/src/example/` and `rescript/*/src/examples/` — inline usage demos inside ReScript binding packages (e.g. `rescript-aws-sdk/src/example`, `rescript-uuid/src/examples`). Not part of any publish surface or deploy path.

Do **not** add per-package `.gitignore` rules for `tests/` outputs — the root rule covers every package.
