// Applies pairing rules to discovered files.
// - Aggregates: pairs Foo + Foo_Decision; finds Foo_EventMappings if present
// - ReadModels: pairs FooReadModel + FooProjections; extracts mapping module names from projections file
// - Slices (Plan 02): pair X + X_<Kind> where Kind is the implementation
//   suffix matching the slice's folder. The slice arrays carry only spec
//   stems; the corresponding impl stem is `<stem>_<implSuffix>`.
//     * StateChangeSlice / StateViewSlice  → Decision / Projection
//     * AutomationSlice                    → Automation
//     * In/OutboundTranslationSlice        → Translation
// - ExtensionPoints: groups by epGroup, counts mappings, selects Make variant

// Implementation-file suffix per slice kind. Used to filter impl files out
// of the slice arrays (they're paired with their spec stems via this
// suffix at codegen time) and to compute the impl module reference.
let implSuffixForStateChange = "_Decision"
let implSuffixForStateView = "_Projection"
let implSuffixForAutomation = "_Automation"
let implSuffixForTranslation = "_Translation"
// Plan 04: AutomationSlice splits source-side concerns into a `_Mappings`
// sibling. Treated as an impl file so it doesn't surface as a slice spec.
let mappingsSuffixForAutomation = "_Mappings"

let isImplStem = (stem: string): bool =>
  stem->String.endsWith(implSuffixForStateChange) ||
  stem->String.endsWith(implSuffixForStateView) ||
  stem->String.endsWith(implSuffixForAutomation) ||
  stem->String.endsWith(implSuffixForTranslation) ||
  stem->String.endsWith(mappingsSuffixForAutomation)

type aggregateDef = {spec: string, decision: string, eventMappings?: string, isAsync: bool}
// readModelDef pairs a ReadModel spec with its sibling `_Projections.res`
// file. Codegen emits `Platform.ReadModel.Make(<spec>, <projections>)` and
// expects the projections file to declare `let mappings` via
// `@@reventless.mappings`. `stream: true` (the `ReadModelStream/` folder) flips
// the emitted factory to `Platform.ReadModelStream.Make` — a DynamoDB-Stream-
// backed QueryDb that drives AppSync Events (Source B) live updates. Stream and
// non-stream read models are otherwise identical downstream (resolvers, AutoUI
// manifest, pluginStructure, query field).
type readModelDef = {
  readModel: string,
  projections: string,
  stream: bool,
}
type extensionPointDef = {group?: string, mappings: array<string>}

type resolved = {
  stateChangeSlices: array<string>,
  stateViewSlices: array<string>,
  stateViewSlicesStream: array<string>,
  automationSlices: array<string>,
  inboundTranslationSlices: array<string>,
  outboundTranslationSlices: array<string>,
  // stem → declared targetName (None = not declared or explicitly None)
  automationSliceTargets: Dict.t<option<string>>,
  inboundTranslationSliceTargets: Dict.t<option<string>>,
  outboundTranslationSliceTargets: Dict.t<option<string>>,
  // AutomationSlice stem → the view it works through (`module Rows = <View>`)
  automationRows: Dict.t<string>,
  // StateChangeSlice stems carrying `@@reventless.async` — codegen emits
  // `Platform.StateChangeSlice.MakeAsync` for these (CommandPending response).
  asyncStateChangeSlices: Dict.t<bool>,
  // Spec names of StateChangeSlices / StateViewSlices (incl. Stream) carrying
  // `@@reventless.systemCallable` — codegen threads them as
  // `~systemCallableComponents` on `Platform.Plugin.make` so the AWS provider
  // emits the dual-auth `@aws_cognito_user_pools(...) @aws_iam` directive on
  // their GraphQL fields (deploy-time SigV4 system callers). Sorted.
  systemCallableComponents: array<string>,
  aggregates: array<aggregateDef>,
  readModels: array<readModelDef>,
  tasks: array<string>,
  extensionPoints: array<extensionPointDef>,
  extensions: array<string>,
}

// Scan srcDir recursively for `<Agg>_EventMappings.res` and `<Agg>_Mappings.res`
// files and collect {AggName → mappingStem} dict. Supports the legacy flat
// layout (`srcDir/EventMappings/`), the per-entity layout
// (`srcDir/<Agg>/Aggregate/<Agg>_EventMappings.res`), AND the Phase-3-2
// post-rename form (`<Agg>_Mappings.res`). `Plugin/`, `tests/`, `lib/` are
// skipped. The new `_Mappings.res` form is only matched inside an
// `Aggregate/` (or `EventMappings/`) folder so AutomationSlice's own
// `_Mappings.res` siblings don't get scooped up.
let findEventMappings = (~srcDir: string): Dict.t<string> => {
  let dict = Dict.make()
  let parentDirIsAggregate = (relSegments: array<string>): bool =>
    switch relSegments->Array.length {
    | 0 => false
    | n =>
      let parent = relSegments->Array.getUnsafe(n - 1)
      parent === "Aggregate" || parent === "EventMappings"
    }
  let rec walk = (dir: string, segments: array<string>) =>
    Generator_Node.readDir(dir)->Array.forEach(entry => {
      let name = entry->NodeFs.direntName
      if entry->NodeFs.isDirectory {
        if name !== "Plugin" && name !== "tests" && name !== "lib" {
          walk(NodePath.join([dir, name]), Array.concat(segments, [name]))
        }
      } else if entry->NodeFs.isFile {
        if name->String.endsWith("_Mappings.res") && parentDirIsAggregate(segments) {
          let stem = name->String.slice(~start=0, ~end=name->String.length - 4)
          // "_Mappings" = 9 chars
          let aggName = stem->String.slice(~start=0, ~end=stem->String.length - 9)
          Dict.set(dict, aggName, stem)
        } else if name->String.endsWith("_EventMappings.res") {
          let stem = name->String.slice(~start=0, ~end=name->String.length - 4)
          // "_EventMappings" = 14 chars
          let aggName = stem->String.slice(~start=0, ~end=stem->String.length - 14)
          // Don't overwrite a `_Mappings.res` discovered earlier.
          switch Dict.get(dict, aggName) {
          | Some(_) => ()
          | None => Dict.set(dict, aggName, stem)
          }
        }
      }
    })
  if NodeFs.existsSync(srcDir) {
    walk(srcDir, [])
  }
  dict
}

let sortedStems = (stems: array<string>): array<string> =>
  stems->Array.toSorted((a, b) =>
    if a < b {
      -1.0
    } else if a > b {
      1.0
    } else {
      0.0
    }
  )

/** The code on a source line, without a trailing `//` comment: a quote in the
    comment is not part of the value. A `//` inside a string literal is kept. */
let codeOf = (line: string): string => {
  let rec scan = (i, inString) =>
    if i >= line->String.length - 1 {
      line
    } else {
      switch (line->String.charAt(i), inString) {
      | ("\\", true) => scan(i + 2, true)
      | ("\"", _) => scan(i + 1, !inString)
      | ("/", false) if line->String.charAt(i + 1) == "/" =>
        line->String.slice(~start=0, ~end=i)->String.trimEnd
      | _ => scan(i + 1, inString)
      }
    }
  scan(0, false)
}

// Read a slice spec file and extract the value of `let targetName = ...`.
// Returns Some(name) for string literals (including inside Some("...")),
// or None for `let targetName = None` or when the line is absent.
let extractTargetName = (filePath: string): option<string> => {
  try {
    let content = NodeFs.readFileSync(filePath)
    let result = ref(None)
    content
    ->String.split("\n")
    ->Array.forEach(line => {
      let trimmed = line->codeOf->String.trimStart
      if trimmed->String.startsWith("let targetName = ") {
        let firstQuote = trimmed->String.indexOf("\"")
        let lastQuote = trimmed->String.lastIndexOf("\"")
        if firstQuote >= 0 && lastQuote > firstQuote {
          result := Some(trimmed->String.slice(~start=firstQuote + 1, ~end=lastQuote))
        }
        // `let targetName = None` → no quotes found → result stays None
      }
    })
    result.contents
  } catch {
  | _ => None
  }
}

// The view an automation file works through: the name `module Rows = <View>`
// gives. None when it declares none.
let extractRows = (filePath: string): option<string> =>
  switch NodeFs.readFileSync(filePath) {
  | content =>
    content
    ->String.split("\n")
    ->Array.findMap(line => {
      let trimmed = line->codeOf->String.trim
      trimmed->String.startsWith("module Rows = ")
        ? Some(trimmed->String.slice(~start=String.length("module Rows = "))->String.trim)
        : None
    })
  | exception _ => None
  }

// Returns true if the spec file declares the given file-level attribute
// (e.g. `@@reventless.async`, `@@reventless.systemCallable`). Falls back to
// false on read errors so a transient FS failure can't flip a component
// into the opt-in behavior — the safe default is the attribute being absent.
let hasFileAttribute = (filePath: string, ~attr: string): bool => {
  try {
    let content = NodeFs.readFileSync(filePath)
    let found = ref(false)
    content
    ->String.split("\n")
    ->Array.forEach(line => {
      let trimmed = line->String.trimStart

      // Match the bare attribute and tolerate a payload arg in the future.
      if (
        trimmed->String.startsWith(attr ++ " ") ||
        trimmed->String.startsWith(attr ++ "(") ||
        trimmed === attr
      ) {
        found := true
      }
    })
    found.contents
  } catch {
  | _ => false
  }
}

// `@@reventless.async` — Aggregate or StateChangeSlice opt-in to async
// command dispatch (CommandPending response).
let hasAsyncAttribute = (filePath: string): bool =>
  hasFileAttribute(filePath, ~attr="@@reventless.async")

// `@@reventless.systemCallable` — StateChangeSlice / StateViewSlice opt-in to
// deploy-time IAM (SigV4) invocation of the component's GraphQL fields.
let hasSystemCallableAttribute = (filePath: string): bool =>
  hasFileAttribute(filePath, ~attr="@@reventless.systemCallable")

// The effective spec name of a file: the explicit `@@reventless.spec("Name")`
// payload when present, the filename stem otherwise (mirroring the PPX's name
// derivation). Needed because `systemCallableComponents` is matched against
// `Spec.name` at deploy time — a stem-only value would silently miss specs
// with an explicit name override.
let effectiveSpecName = (filePath: string, ~stem: string): string => {
  try {
    let content = NodeFs.readFileSync(filePath)
    let name = ref(None)
    content
    ->String.split("\n")
    ->Array.forEach(line => {
      let trimmed = line->codeOf->String.trimStart
      if trimmed->String.startsWith("@@reventless.spec(") {
        let firstQuote = trimmed->String.indexOf("\"")
        let lastQuote = trimmed->String.lastIndexOf("\"")
        if firstQuote >= 0 && lastQuote > firstQuote {
          name := Some(trimmed->String.slice(~start=firstQuote + 1, ~end=lastQuote))
        }
      }
    })
    name.contents->Option.getOr(stem)
  } catch {
  | _ => stem
  }
}

// Partition the ExtensionPoint mapping files into flat (ungrouped) and grouped
// `extensionPointDef`s: every mapping sharing an `epGroup` collects into one
// grouped entry; the ungrouped ones share a single flat (`group: None`) entry.
// Pure (no I/O) so the grouping is unit-testable — in particular the A8 fix:
// `Option.getOr`'s eager default previously re-created the group's array every
// iteration, so a group with ≥2 mappings collapsed to `[]` and the generator
// emitted a `Plugin.res` referencing a never-generated module.
let groupExtensionPoints = (epFiles: array<Discovery.discoveredFile>): array<extensionPointDef> => {
  let epByGroup: Dict.t<array<string>> = Dict.make()
  let flatEpMappings: array<string> = []

  epFiles->Array.forEach(({stem, ?epGroup}) =>
    switch epGroup {
    | None => flatEpMappings->Array.push(stem)
    | Some(g) =>
      switch Dict.get(epByGroup, g) {
      | Some(arr) => arr->Array.push(stem)
      | None => Dict.set(epByGroup, g, [stem])
      }
    }
  )

  let extensionPoints: array<extensionPointDef> = []
  if flatEpMappings->Array.length > 0 {
    extensionPoints->Array.push({mappings: flatEpMappings->sortedStems})
  }
  Dict.toArray(epByGroup)->Array.forEach(((group, mappings)) =>
    extensionPoints->Array.push({group, mappings: mappings->sortedStems})
  )
  extensionPoints
}

// The logic file's former name. One beside its spec is refused rather than
// read as a component of its own.
let retiredSuffix = "_Behavior"

let retiredBehaviorFile = (discovered: array<Discovery.discoveredFile>): option<
  Discovery.discoveredFile,
> => {
  let stems = discovered->Array.map(({stem}) => stem)
  discovered->Array.find(({stem}) =>
    stem->String.endsWith(retiredSuffix) ||
      (stem->String.endsWith("Behavior") &&
        stems->Array.includes(stem->String.slice(~start=0, ~end=String.length(stem) - 8)))
  )
}

let refuseBehaviorFiles = (discovered: array<Discovery.discoveredFile>) =>
  switch retiredBehaviorFile(discovered) {
  | None => ()
  | Some({stem, relPath}) =>
    let spec =
      stem->String.endsWith(retiredSuffix)
        ? stem->String.slice(~start=0, ~end=String.length(stem) - 9)
        : stem->String.slice(~start=0, ~end=String.length(stem) - 8)
    JsError.throwWithMessage(
      `Generator: ${relPath} uses the former name. The logic file is now ` ++
      `${spec}_Decision.res, annotated @@reventless.decision: rename it ` ++ `(or run reventless-rename-to-decision).`,
    )
  }

let resolve = (discovered: array<Discovery.discoveredFile>, ~srcDir: string): resolved => {
  refuseBehaviorFiles(discovered)
  let eventMappings = findEventMappings(~srcDir)

  let stateChangeSlices = []
  let stateViewSlices = []
  let stateViewSlicesStream = []
  let automationSlices = []
  let inboundTranslationSlices = []
  let outboundTranslationSlices = []
  // Spec file paths, for the slices whose source the generator reads
  let automationSlicePaths: Dict.t<string> = Dict.make()
  let automationRows: Dict.t<string> = Dict.make()
  let inboundTranslationSlicePaths: Dict.t<string> = Dict.make()
  let outboundTranslationSlicePaths: Dict.t<string> = Dict.make()
  let aggregateSpecs: array<string> = []
  let aggregateSpecPaths: Dict.t<string> = Dict.make()
  let stateChangeSlicePaths: Dict.t<string> = Dict.make()
  // Shared by StateViewSlice and StateViewSliceStream (stems are unique).
  let stateViewSlicePaths: Dict.t<string> = Dict.make()
  let aggregateDecisions: array<string> = []
  let readModelStems: array<string> = []
  // Stream-enabled read model spec stems (the `ReadModelStream/` folder).
  let readModelStreamStems: array<string> = []
  // projectionsByRelPath: stem → relPath mapping for projections files (shared
  // by ReadModel and ReadModelStream — the projection file shape is identical).
  let projectionsByRelPath: Dict.t<string> = Dict.make()
  let tasks = []
  let epFiles: array<Discovery.discoveredFile> = []
  let extensions = []

  // Classify discovered files by component type. For the five slice
  // families, impl files (X_Decision / X_Projection / X_Automation /
  // X_Translation) are filtered out: they're paired with their spec stems
  // at codegen time via the `_<ImplKind>` suffix convention.
  discovered->Array.forEach(d => {
    let {stem, componentType, relPath} = d
    // Read from where the file is, so a slice listed from a package is read
    // from the package.
    let path = d->Discovery.pathOf(~srcDir)
    switch componentType {
    | StateChangeSlice =>
      if !isImplStem(stem) {
        stateChangeSlices->Array.push(stem)
        stateChangeSlicePaths->Dict.set(stem, path)
      }
    | StateViewSlice =>
      if !isImplStem(stem) {
        stateViewSlices->Array.push(stem)
        stateViewSlicePaths->Dict.set(stem, path)
      }
    | StateViewSliceStream =>
      if !isImplStem(stem) {
        stateViewSlicesStream->Array.push(stem)
        stateViewSlicePaths->Dict.set(stem, path)
      }
    | AutomationSlice =>
      if !isImplStem(stem) {
        automationSlices->Array.push(stem)
        automationSlicePaths->Dict.set(stem, path)
      } else if stem->String.endsWith(implSuffixForAutomation) {
        extractRows(path)->Option.forEach(view =>
          automationRows->Dict.set(
            stem->String.slice(
              ~start=0,
              ~end=stem->String.length - implSuffixForAutomation->String.length,
            ),
            view,
          )
        )
      }
    | InboundTranslationSlice =>
      if !isImplStem(stem) {
        inboundTranslationSlices->Array.push(stem)
        inboundTranslationSlicePaths->Dict.set(stem, path)
      }
    | OutboundTranslationSlice =>
      if !isImplStem(stem) {
        outboundTranslationSlices->Array.push(stem)
        outboundTranslationSlicePaths->Dict.set(stem, path)
      }
    | Aggregate =>
      if stem->String.endsWith("Decision") {
        aggregateDecisions->Array.push(stem)
      } else {
        aggregateSpecs->Array.push(stem)
        aggregateSpecPaths->Dict.set(stem, path)
      }
    | ReadModel =>
      if stem->String.endsWith("Projections") {
        Dict.set(projectionsByRelPath, stem, relPath)
      } else {
        readModelStems->Array.push(stem)
      }
    | ReadModelStream =>
      if stem->String.endsWith("Projections") {
        Dict.set(projectionsByRelPath, stem, relPath)
      } else {
        readModelStreamStems->Array.push(stem)
      }
    | Task => tasks->Array.push(stem)
    | ExtensionPoint => epFiles->Array.push(d)
    | Extension => extensions->Array.push(stem)
    }
  })

  // ── Aggregate pairing ──────────────────────────────────────────────────────
  // Tries `<Spec>_Decision` first, then `<Spec>Decision` (no underscore).
  let aggregates =
    aggregateSpecs
    ->sortedStems
    ->Array.filterMap(spec => {
      let underscored = spec ++ "_Decision"
      let bare = spec ++ "Decision"
      let decisionStem = if aggregateDecisions->Array.includes(underscored) {
        Some(underscored)
      } else if aggregateDecisions->Array.includes(bare) {
        Some(bare)
      } else {
        None
      }
      switch decisionStem {
      | Some(decision) =>
        let isAsync = switch Dict.get(aggregateSpecPaths, spec) {
        | None => false
        | Some(path) => hasAsyncAttribute(path)
        }
        Some({
          spec,
          decision,
          eventMappings: ?Dict.get(eventMappings, spec),
          isAsync,
        })
      | None =>
        Console.warn(
          "Generator: Aggregate spec `" ++
          spec ++
          "` has no matching `" ++
          underscored ++
          "` or `" ++
          bare ++ "` — skipping",
        )
        None
      }
    })

  // ── ReadModel pairing ──────────────────────────────────────────────────────
  // Pairs spec `<Plural>` with impl `<Plural>_Projections.res`. The legacy
  // unpaired forms (`<Plural>ReadModel.res` / `<Plural>Projections.res`) are
  // no longer recognized — see PR3-5 of the close-ppx-gaps-and-unify-naming
  // plan for the migration; downstream codebases should rename to the
  // underscored form.
  let pairReadModel = (~stream: bool, rm: string): option<readModelDef> => {
    // Strip optional ReadModel suffix to get the base plural name.
    let baseName = if rm->String.endsWith("ReadModel") {
      rm->String.slice(~start=0, ~end=rm->String.length - 9)
    } else {
      rm
    }
    let underscoredProj = baseName ++ "_Projections"
    switch Dict.get(projectionsByRelPath, underscoredProj) {
    | None =>
      Console.warn(
        "Generator: ReadModel `" ++
        rm ++
        "` has no matching `" ++
        underscoredProj ++ ".res` — skipping",
      )
      None
    | Some(_) => Some({readModel: rm, projections: underscoredProj, stream})
    }
  }
  let readModels = Array.concat(
    readModelStems->sortedStems->Array.filterMap(rm => pairReadModel(~stream=false, rm)),
    readModelStreamStems->sortedStems->Array.filterMap(rm => pairReadModel(~stream=true, rm)),
  )

  // ── ExtensionPoint grouping ────────────────────────────────────────────────
  let extensionPoints = groupExtensionPoints(epFiles)

  // ── targetName extraction ──────────────────────────────────────────────────
  let buildTargets = (stems: array<string>, paths: Dict.t<string>): Dict.t<option<string>> => {
    let dict = Dict.make()
    stems->Array.forEach(stem => {
      let target = switch Dict.get(paths, stem) {
      | None => None
      | Some(path) => extractTargetName(path)
      }
      dict->Dict.set(stem, target)
    })
    dict
  }

  {
    stateChangeSlices: stateChangeSlices->sortedStems,
    stateViewSlices: stateViewSlices->sortedStems,
    stateViewSlicesStream: stateViewSlicesStream->sortedStems,
    automationSlices: automationSlices->sortedStems,
    inboundTranslationSlices: inboundTranslationSlices->sortedStems,
    outboundTranslationSlices: outboundTranslationSlices->sortedStems,
    automationSliceTargets: buildTargets(automationSlices, automationSlicePaths),
    automationRows,
    inboundTranslationSliceTargets: buildTargets(
      inboundTranslationSlices,
      inboundTranslationSlicePaths,
    ),
    outboundTranslationSliceTargets: buildTargets(
      outboundTranslationSlices,
      outboundTranslationSlicePaths,
    ),
    asyncStateChangeSlices: {
      let d = Dict.make()
      stateChangeSlices->Array.forEach(stem => {
        switch Dict.get(stateChangeSlicePaths, stem) {
        | None => ()
        | Some(path) =>
          if hasAsyncAttribute(path) {
            d->Dict.set(stem, true)
          }
        }
      })
      d
    },
    systemCallableComponents: {
      let names = []
      let collect = (stems: array<string>, paths: Dict.t<string>) =>
        stems->Array.forEach(stem => {
          switch Dict.get(paths, stem) {
          | None => ()
          | Some(filePath) =>
            if hasSystemCallableAttribute(filePath) {
              names->Array.push(effectiveSpecName(filePath, ~stem))
            }
          }
        })
      collect(stateChangeSlices, stateChangeSlicePaths)
      collect(stateViewSlices, stateViewSlicePaths)
      collect(stateViewSlicesStream, stateViewSlicePaths)
      names->sortedStems
    },
    aggregates,
    readModels,
    tasks: tasks->sortedStems,
    extensionPoints,
    extensions: extensions->sortedStems,
  }
}
