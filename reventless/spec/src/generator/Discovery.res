// Directory scanner: walks src/, classifies .res files by parent folder name.

// Re-export the single-source `ComponentKind.t` (same constructors, so the bare
// pattern matches in `Pairing` keep resolving via type inference) and derive the
// folder classifier from it — one vocabulary shared with the gwt discovery.
type componentType = ComponentKind.t =
  | @as("StateChange") StateChangeSlice
  | @as("StateView") StateViewSlice
  | @as("StateViewStream") StateViewSliceStream
  | @as("Automation") AutomationSlice
  | @as("InboundTranslation") InboundTranslationSlice
  | @as("OutboundTranslation") OutboundTranslationSlice
  | Aggregate
  | ReadModel
  | ReadModelStream
  | Task
  | ExtensionPoint
  | Extension

/** Where a file listed from an installed package lives: the package's ReScript
    namespace, which the generated aliases qualify by, and its source directory,
    which `relPath` is relative to. */
type origin = {package: string, namespace: string, srcDir: string}

// relPath: path relative to srcDir (e.g. "ReadModel/ProductsProjections.res"),
// or to the package's source directory when the file has an origin.
type discoveredFile = {
  stem: string,
  componentType: componentType,
  epGroup?: string,
  relPath: string,
  origin?: origin,
}

/** The file on disk: under the plugin's `srcDir`, or under its package's. */
let pathOf = (d: discoveredFile, ~srcDir: string): string =>
  switch d.origin {
  | Some({srcDir: packageSrc}) => NodePath.join([packageSrc, d.relPath])
  | None => NodePath.join([srcDir, d.relPath])
  }

let folderToComponentType = ComponentKind.folderToKind

// The intra-plugin grouping band ("chapter") a file belongs to, derived from its
// path relative to `src/`: the first directory segment that is not a recognized
// kind-folder. `src/<Chapter>/<Kind>/<Component>.res` → `Some("<Chapter>")`; a file
// directly under a kind-folder (`src/<Kind>/<Component>.res`) or at the src root →
// `None`. Uses the single-source `ComponentKind.isKindFolder`, so a chapter read
// here (build time, disk) agrees with the authoring tool's identical heuristic and
// with a chapter reflected off the deployed plugin structure. See
// docs/plans/done/deployed-chapter-grouping.md.
let chapterOf = (relPath: string): option<string> => {
  let segments = relPath->String.split("/")

  // Need at least one directory segment before the filename.
  if segments->Array.length < 2 {
    None
  } else {
    switch segments->Array.get(0) {
    | Some(first) if !ComponentKind.isKindFolder(first) => Some(first)
    | _ => None
    }
  }
}

// Deduplicated (stem → chapter) pairs across the discovered files, sorted by stem
// for deterministic codegen. Only files that carry a chapter are included; stems are
// unique within a plugin (validated), so keying by stem cannot collide. Body files
// (`_Decision`, `_Projections`, …) share their component's chapter but are never
// looked up by `Spec.name`, so their presence is harmless.
let chaptersByStem = (discovered: array<discoveredFile>): array<(string, string)> => {
  let byStem: Dict.t<string> = Dict.make()
  discovered->Array.forEach(d =>
    switch chapterOf(d.relPath) {
    | Some(ch) => byStem->Dict.set(d.stem, ch)
    | None => ()
    }
  )
  byStem
  ->Dict.toArray
  ->Array.toSorted(((a, _), (b, _)) =>
    if a < b {
      -1.0
    } else if a > b {
      1.0
    } else {
      0.0
    }
  )
}

let isAlwaysExcludedDir = (name: string): bool =>
  name === "Plugin" || name === "tests" || name === "lib"

// Simple glob matching: supports exact match, `/**` prefix, and `/*` single level.
let matchesGlob = (path: string, pattern: string): bool =>
  if pattern === "**" {
    true
  } else if !(pattern->String.includes("*")) {
    // Exact file match or directory prefix
    path === pattern || path->String.startsWith(pattern ++ "/")
  } else if pattern->String.endsWith("/**") {
    let prefix = pattern->String.slice(~start=0, ~end=pattern->String.length - 3)
    path === prefix || path->String.startsWith(prefix ++ "/")
  } else if pattern->String.endsWith("/*") {
    let prefix = pattern->String.slice(~start=0, ~end=pattern->String.length - 2)
    path->String.startsWith(prefix ++ "/") &&
      !(
        path
        ->String.slice(~start=prefix->String.length + 1, ~end=path->String.length)
        ->String.includes("/")
      )
  } else {
    path === pattern
  }

let isExcluded = (relPath: string, excludePatterns: array<string>): bool =>
  excludePatterns->Array.some(p => matchesGlob(relPath, p))

let stemOf = (filename: string): option<string> =>
  if filename->String.endsWith(".res") {
    Some(filename->String.slice(~start=0, ~end=filename->String.length - 4))
  } else {
    None
  }

let isSkipped = (stem: string): bool =>
  stem->String.endsWith("Test") ||
  stem->String.endsWith("Fixtures") ||
  // `_EventMappings` and `_Mappings` files in per-entity Aggregate/ folders
  // are picked up by the dedicated [Pairing.findEventMappings] walker;
  // treating them as Aggregate specs would hunt for a non-existent
  // `_EventMappings_Decision` / `_Mappings_Decision`.
  stem->String.endsWith("_EventMappings") ||
  stem->String.endsWith("_Mappings") ||
  // A `_Versions` file holds an event's old versions, not a component; `scanVersions`
  // finds it.
  stem->String.endsWith("_Versions")

// Collect .res files directly in dir (non-recursive) into acc.
let collectFiles = (
  ~dir: string,
  ~relDir: string,
  ~componentType: componentType,
  ~epGroup: option<string>,
  ~exclude: array<string>,
  ~acc: array<discoveredFile>,
): unit =>
  Generator_Node.readDir(dir)->Array.forEach(entry => {
    if entry->NodeFs.isFile {
      let filename = entry->NodeFs.direntName
      let relPath = if relDir === "" {
        filename
      } else {
        relDir ++ "/" ++ filename
      }
      if !isExcluded(relPath, exclude) {
        switch stemOf(filename) {
        | Some(stem) if !isSkipped(stem) =>
          acc->Array.push({stem, componentType, ?epGroup, relPath})
        | _ => ()
        }
      }
    }
  })

// Recursively walk srcDir, classifying files into acc.
let rec walkDir = (
  ~dir: string,
  ~relDir: string,
  ~parentComponentType: option<componentType>,
  ~epGroup: option<string>,
  ~exclude: array<string>,
  ~acc: array<discoveredFile>,
): unit =>
  Generator_Node.readDir(dir)->Array.forEach(entry => {
    let entryName = entry->NodeFs.direntName
    let relPath = if relDir === "" {
      entryName
    } else {
      relDir ++ "/" ++ entryName
    }

    if isExcluded(relPath, exclude) {
      ()
    } else if entry->NodeFs.isDirectory {
      if isAlwaysExcludedDir(entryName) {
        ()
      } else {
        switch folderToComponentType(entryName) {
        | Some(ExtensionPoint) =>
          let epDir = NodePath.join([dir, entryName])
          let children = Generator_Node.readDir(epDir)
          let hasSubDirs = children->Array.some(e => e->NodeFs.isDirectory)
          if hasSubDirs {
            // Each subfolder is a named EP group
            children->Array.forEach(child => {
              if child->NodeFs.isDirectory {
                let groupName = child->NodeFs.direntName
                let groupDir = NodePath.join([epDir, groupName])
                let groupRelDir = relPath ++ "/" ++ groupName
                collectFiles(
                  ~dir=groupDir,
                  ~relDir=groupRelDir,
                  ~componentType=ExtensionPoint,
                  ~epGroup=Some(groupName),
                  ~exclude,
                  ~acc,
                )
              }
            })
          } else {
            // Flat EP folder — all .res files are for one extension point
            collectFiles(
              ~dir=epDir,
              ~relDir=relPath,
              ~componentType=ExtensionPoint,
              ~epGroup=None,
              ~exclude,
              ~acc,
            )
          }
        | Some(ct) =>
          // Recurse into component type folder, collecting files at any depth
          walkDir(
            ~dir=NodePath.join([dir, entryName]),
            ~relDir=relPath,
            ~parentComponentType=Some(ct),
            ~epGroup=None,
            ~exclude,
            ~acc,
          )
        | None =>
          // Chapter folder or other — recurse inheriting parent context
          walkDir(
            ~dir=NodePath.join([dir, entryName]),
            ~relDir=relPath,
            ~parentComponentType,
            ~epGroup,
            ~exclude,
            ~acc,
          )
        }
      }
    } else if entry->NodeFs.isFile {
      switch parentComponentType {
      | None => ()
      | Some(ct) =>
        let filename = entryName
        if !isExcluded(relPath, exclude) {
          switch stemOf(filename) {
          | Some(stem) if !isSkipped(stem) =>
            acc->Array.push({stem, componentType: ct, ?epGroup, relPath})
          | _ => ()
          }
        }
      }
    }
  })

let scan = (~srcDir: string, ~exclude: array<string>): array<discoveredFile> => {
  let acc: array<discoveredFile> = []
  walkDir(~dir=srcDir, ~relDir="", ~parentComponentType=None, ~epGroup=None, ~exclude, ~acc)
  acc
}

/** The slices that say which part they play in admission: an
    `InboundTranslation/` spec, the `StateView/` spec of the open roles, or the
    `StateChange/` spec of the policy, or the `OutboundTranslation/` spec that mails
    the addresses visitors name, whose source binds `admissionDoor`. Named by stem, so the generated call reads the
    part off the compiled module (`SignUp.admissionDoor`) and the compiler checks
    it. Sorted, so the generated file is stable. */
let scanAdmissionDoors = (~srcDir: string, discovered: array<discoveredFile>): array<string> =>
  discovered
  ->Array.filter(d =>
    switch d.componentType {
    | InboundTranslationSlice => !(d.stem->String.endsWith("_Translation"))
    | StateViewSlice | StateViewSliceStream => !(d.stem->String.endsWith("_Projection"))
    | StateChangeSlice => !(d.stem->String.endsWith("_Decision"))
    | OutboundTranslationSlice => !(d.stem->String.endsWith("_Translation"))
    | _ => false
    } &&
    d->pathOf(~srcDir)->NodeFs.readFileSync->String.includes("let admissionDoor")
  )
  ->Array.map(d => d.stem)
  ->Array.toSorted(String.compare)

/** The identity modules the plugin declares in its own `src/`: a `<Name>Id.res`
    whose source calls `Id.Make(`. Named by module, so the generated call reads
    each key off the compiled module (`CategoryId.key`) rather than parsing it
    out of a string. Sorted, so the generated file is stable. */
let scanIdentities = (~srcDir: string, ~exclude: array<string>): array<string> => {
  let found = []
  let rec walk = (~dir, ~relDir) =>
    Generator_Node.readDir(dir)->Array.forEach(entry => {
      let name = entry->NodeFs.direntName
      let relPath = relDir === "" ? name : relDir ++ "/" ++ name
      let path = NodePath.join([dir, name])
      if isExcluded(relPath, exclude) {
        ()
      } else if entry->NodeFs.isDirectory {
        if !isAlwaysExcludedDir(name) {
          walk(~dir=path, ~relDir=relPath)
        }
      } else {
        switch stemOf(name) {
        | Some(stem)
          if stem->String.endsWith("Id") &&
            path->NodeFs.readFileSync->String.includes("Id.Make(") =>
          found->Array.push(stem)
        | _ => ()
        }
      }
    })
  walk(~dir=srcDir, ~relDir="")
  found->Array.toSorted(String.compare)
}

/** A `<Stem>_Versions.res` file: an event's old versions, beside its slice or aggregate. */
type versionsFile = {stem: string, relPath: string}

/** Every versions file under `srcDir`, sorted by path. */
let scanVersions = (~srcDir: string, ~exclude: array<string>): array<versionsFile> => {
  let acc = []
  let rec walk = (~dir, ~relDir) =>
    Generator_Node.readDir(dir)->Array.forEach(entry => {
      let name = entry->NodeFs.direntName
      let relPath = relDir === "" ? name : relDir ++ "/" ++ name
      if isExcluded(relPath, exclude) {
        ()
      } else if entry->NodeFs.isDirectory {
        if !isAlwaysExcludedDir(name) {
          walk(~dir=NodePath.join([dir, name]), ~relDir=relPath)
        }
      } else if name->String.endsWith("_Versions.res") {
        acc->Array.push({stem: name->String.slice(~start=0, ~end=name->String.length - 4), relPath})
      }
    })
  walk(~dir=srcDir, ~relDir="")
  acc->Array.toSorted((a, b) => String.compare(a.relPath, b.relPath))
}

/** The event types a versions file holds old versions of: its top-level modules. */
let versionedEvents = (path: string): array<string> =>
  switch NodeFs.readFileSync(path) {
  | text =>
    text
    ->String.split("\n")
    ->Array.filterMap(line =>
      switch line->String.match(/^module ([A-Z][A-Za-z0-9_]*) = \{/) {
      | Some([_, Some(name)]) => Some(name)
      | _ => None
      }
    )
  | exception _ => []
  }

/** Whether a versions file, by its path relative to the plugin's sources, sits under an
    `Aggregate/` folder (an aggregate's events, a log of its own). */
let versionsInAggregate = (relPath: string): bool =>
  relPath
  ->String.split("/")
  ->Array.some(segment => segment == "Aggregate" || segment == "Aggregates")
