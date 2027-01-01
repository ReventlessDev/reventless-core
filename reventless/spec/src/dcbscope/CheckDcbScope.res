/***
`check-dcb-scope`: whether each plugin's DCB boundary resolves, and to what.

One slice whose partition does not resolve drops the inferred cross-partition reads of
every slice beside it, which then rejects valid commands without an error. That is a
property of the set, so no slice's own test holds it. What a boundary resolves to is kept
in `schema/dcb-scope.json`, so a change to slices nobody edited shows as a diff.
*/

let fileName = "dcb-scope.json"

type args = {update: bool, roots: array<string>}

let usage = `Usage: check-dcb-scope [--root <dir>]... [--update]

  --root <dir>   an app whose plugins are checked; repeatable.
                 Without one, every directory under ./examples
  --update       rewrite each app's schema/dcb-scope.json instead of comparing it

A slice whose partition does not resolve, an annotation the inference contradicts or
already derives, an id typed as another identity, a stale file and an unreadable plugin
exit 1.`

let parseArgs = (argv: array<string>): result<args, string> =>
  CliArgs.parse(~bools=["update"], ~lists=["root"], argv)
  ->Result.flatMap(CliArgs.noPositionals)
  ->Result.map(a => {update: a->CliArgs.bool("update"), roots: a->CliArgs.strings("root")})

let cli: CliArgs.cli<args> = {bin: "check-dcb-scope", usage, parse: parseArgs}

// ── What only the source says ───────────────────────────────────────────────

/** The key an identity file declares: `Id.Make({let key = "orderId"})`. */
let identityKeyIn = (source: string): option<string> =>
  source
  ->String.match(/Id\.Make\(\s*\{\s*let\s+key\s*=\s*"([^"]+)"/)
  ->Option.flatMap(m => m->RegExp.Result.matches->Array.get(0))
  ->Option.flatMap(key => key)

/** The chapter folder each identity is declared in (`src/Order/OrderId.res`), by key.
    Nothing at runtime knows which file an identity came from. */
let identityChapters = (pluginDir: string): dict<string> => {
  let src = NodePath.join([pluginDir, "src"])
  let found = Dict.make()
  NodeFs.readdirSync(src, {withFileTypes: true})
  ->Array.filter(e => e->NodeFs.isDirectory && !(e->NodeFs.direntName->ComponentKind.isKindFolder))
  ->Array.forEach(e => {
    let chapter = e->NodeFs.direntName
    NodeFs.readdirSyncNames(NodePath.join([src, chapter]), {})
    ->Array.filter(file => file->String.endsWith(".res"))
    ->Array.forEach(file =>
      NodeFs.readFileSync(NodePath.join([src, chapter, file]))
      ->identityKeyIn
      ->Option.forEach(key => found->Dict.set(key, chapter))
    )
  })
  found
}

/** The fields of a spec's `type command` written with `@noDcbTag`. The PPX consumes the
    attribute, so the schema cannot say. */
let suppressedFieldsIn = (source: string): array<string> =>
  switch source->String.search(/\btype command\b/) {
  | -1 => []
  | start =>
    let rest = source->String.slice(~start)
    let block = switch rest
    ->String.slice(~start=1)
    ->String.search(/\n(@schema|type |let |module )/) {
    | -1 => rest
    | end => rest->String.slice(~start=0, ~end=end + 1)
    }
    let marker = /@noDcbTag\b[^:]*?(\w+)\s*\??:/g
    let fields = []
    let rec collect = () =>
      switch marker->RegExp.exec(block) {
      | None => ()
      | Some(m) =>
        m
        ->RegExp.Result.matches
        ->Array.get(0)
        ->Option.flatMap(field => field)
        ->Option.forEach(field => fields->Array.push(field))
        collect()
      }
    collect()
    fields
  }

let suppressedCommandFields = (slice: DcbTag.sliceSchemas, ~pluginDir: string): array<string> =>
  switch slice.moduleUrl->Option.flatMap(url => url->String.split("/src/")->Array.get(1)) {
  | None => []
  | Some(compiled) =>
    let file = NodePath.join([pluginDir, "src", compiled->String.replace(".res.mjs", ".res")])
    file->NodeFs.existsSync ? NodeFs.readFileSync(file)->suppressedFieldsIn : []
  }

// ── One boundary ────────────────────────────────────────────────────────────

/** What a boundary resolved to, as the committed file keeps it. */
type scope = {
  partitionBySlice: dict<string>,
  crossPartitionTagKeys: array<string>,
  crossPartitionPairs: array<DcbScopeInference.pair>,
  wholeEventTypes?: array<string>,
  /** The one key of a boundary declared with `@compositePartitionTag`. */
  compositePartition?: DcbTag.compositePartitionSpec,
  partitionKeyByEventType: dict<string>,
}

type kind = Unresolved | Annotation | Identity

type finding = {kind: kind, message: string}

type examined = {
  findings: array<finding>,
  /** Cross-partition reads the boundary lost because a slice did not resolve. */
  lostKeys: array<string>,
  scope: scope,
}

let sorted = (d: dict<string>): dict<string> =>
  d->Dict.toArray->Array.toSorted(((a, _), (b, _)) => a->String.localeCompare(b))->Dict.fromArray

let examine = (
  slices: array<DcbTag.sliceSchemas>,
  ~identityChapters: dict<string>=Dict.make(),
  ~suppressedBySlice: dict<array<string>>=Dict.make(),
): examined => {
  let shapes = slices->Array.map(DcbTag.sliceShape)
  let inferred = DcbScopeInference.infer(shapes)
  let effective = DcbTag.deriveEffectiveScope(slices)

  let annotation = (e: DcbValidation.validationError) => {
    kind: Annotation,
    message: `${e.sliceName} — ${e.message}`,
  }
  let identity = (f: IdentityCheck.finding) => {
    kind: Identity,
    message: `${f.sliceName} — ${f.message}`,
  }
  let hints = DcbValidation.validatePartitionHintsVsInference(~shapes)
  let arms = DcbValidation.validateCrossPartitionArms(~shapes, ~inferred)

  let (partitionTag, boundaryFindings) = switch DcbTag.deriveBoundaryPartition(slices) {
  | boundary =>
    let payloadTagKeysBySlice =
      shapes
      ->Array.map(shape => (
        shape.sliceName,
        shape->DcbTag.commandPayloadTagKeys(
          ~partitionTag=boundary->DcbTag.slicePartitionTag(shape.sliceName),
          ~crossPartitionTagKeys=effective.crossPartitionTagKeys,
        ),
      ))
      ->Dict.fromArray
    (
      Some(boundary.partitionTag),
      DcbValidation.validateCommandTagSuppressions(
        ~shapes,
        ~suppressedBySlice,
        ~payloadTagKeysBySlice,
      )->Array.map(annotation),
    )
  // An unresolved slice is reported from the inference; anything else is new.
  | exception JsExn(_) if inferred.ambiguities != [] => (None, [])
  | exception JsExn(err) => (
      None,
      [{kind: Unresolved, message: err->JsExn.message->Option.getOr("the partition is unknown")}],
    )
  }

  {
    findings: [
      inferred.ambiguities->Array.map(((slice, reason)) => {
        kind: Unresolved,
        message: `${slice} — ${reason}`,
      }),
      [hints.contradictions, hints.redundancies, arms.contradictions, arms.redundancies]
      ->Array.flat
      ->Array.map(annotation),
      IdentityCheck.check(slices)->Array.map(identity),
      IdentityCheck.checkChapters(
        ~identityChapters,
        ~partitionBySlice=inferred.partitionBySlice,
        slices,
      )->Array.map(identity),
      boundaryFindings,
    ]->Array.flat,
    lostKeys: effective.droppedCrossPartitionTagKeys,
    scope: {
      partitionBySlice: inferred.partitionBySlice->sorted,
      crossPartitionTagKeys: effective.crossPartitionTagKeys,
      crossPartitionPairs: effective.crossPartitionPairs,
      wholeEventTypes: ?(effective.wholeEventTypes == [] ? None : Some(effective.wholeEventTypes)),
      compositePartition: ?switch partitionTag {
      | Some(Composite(spec)) => Some(spec)
      | Some(Simple(_) | ByEventType(_)) | None => None
      },
      partitionKeyByEventType: switch partitionTag {
      | Some(ByEventType(keys)) => keys->sorted
      | Some(Simple(_) | Composite(_)) | None => Dict.make()
      },
    },
  }
}

let print = (report: dict<scope>): string =>
  report->JSON.stringifyAny(~space=2)->Option.getOr("{}") ++ "\n"

// ── The run ─────────────────────────────────────────────────────────────────

let main = () =>
  CliArgs.run(cli, async ({update, roots}) => {
    let findings: array<finding> = []
    let unreadable = ref(0)
    let drifts = ref(0)
    let appDirs = CheckEventShapes.appDirs(roots)
    for i in 0 to appDirs->Array.length - 1 {
      let appDir = appDirs->Array.getUnsafe(i)
      let app = NodePath.basename(appDir)
      let report: dict<scope> = Dict.make()
      let complete = ref(true)
      let plugins = CheckEventShapes.pluginDirsIn(appDir)
      for j in 0 to plugins->Array.length - 1 {
        let pluginDir = plugins->Array.getUnsafe(j)
        let plugin = NodePath.basename(pluginDir)
        let loaded = await CheckEventShapes.loadPluginEvents(pluginDir)
        switch loaded.slices {
        | None =>
          unreadable := unreadable.contents + 1
          complete := false
          Console.error(`✗ ${app}/${plugin}: ${loaded.error->Option.getOr("cannot load")}`)
        | Some([]) => ()
        | Some(slices) =>
          let examined = slices->examine(
            ~identityChapters=identityChapters(pluginDir),
            ~suppressedBySlice=slices
            ->Array.map(s => (s.name, s->suppressedCommandFields(~pluginDir)))
            ->Dict.fromArray,
          )
          examined.findings->Array.forEach(f => {
            findings->Array.push(f)
            Console.error(`✗ ${app}/${plugin}: ${f.message}`)
          })
          if examined.lostKeys != [] {
            let keys = examined.lostKeys->Array.join(", ")
            Console.error(
              `  → the boundary lost cross-partition reads of [${keys}]; slices referencing another entity by these keys will reject valid commands`,
            )
          }
          report->Dict.set(plugin, examined.scope)
        }
      }

      // A plugin that could not be read is missing from the report: comparing would call
      // that drift, and writing would drop it from the file.
      let boundaries = report->Dict.keysToArray->Array.length
      if complete.contents && boundaries > 0 {
        let path = NodePath.join([appDir, "schema", fileName])
        let label = `${app}/schema/${fileName}`
        let actual = report->print
        let committed = path->NodeFs.existsSync ? Some(NodeFs.readFileSync(path)) : None
        switch committed {
        | _ if update =>
          NodeFs.mkdirSync(NodePath.dirname(path), {recursive: true})
          NodeFs.writeFileSync(path, actual)
          Console.log(`${committed->Option.isSome ? "updated" : "wrote"} ${label}`)
        | None =>
          drifts := drifts.contents + 1
          Console.error(`✗ missing ${label}: run check-dcb-scope --update and commit it`)
        | Some(expected) if expected != actual =>
          drifts := drifts.contents + 1
          Console.error(`✗ drift in ${label}\n  expected:\n${expected}\n  actual:\n${actual}`)
        | Some(_) =>
          Console.log(`✓ ${app} — ${boundaries->Int.toString} boundary(ies) resolved`)
        }
      }
    }

    if findings != [] || unreadable.contents > 0 || drifts.contents > 0 {
      let count = kind => findings->Array.filter(f => f.kind == kind)->Array.length->Int.toString
      Console.error(
        `\n${count(Unresolved)} unresolved slice(s), ${count(
            Annotation,
          )} annotation issue(s), ${count(
            Identity,
          )} identity issue(s), ${drifts.contents->Int.toString} drift(s), ${unreadable.contents->Int.toString} unreadable plugin(s).`,
      )
      if count(Unresolved) != "0" {
        Console.error(
          "An unresolved partition is usually a consumed arm declaring the id its slice is already partitioned by: remove the field.",
        )
      }
      NodeProcess.exit(1)
    }
  })
