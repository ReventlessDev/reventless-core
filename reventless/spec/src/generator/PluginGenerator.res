// Entry point for the plugin generator.

let usage = `Usage: generate-plugin [--aws <Namespace>] <srcDir>

  <srcDir>           the plugin's sources; Plugin.res is written into it
  --aws <Namespace>  generate an -aws package instead: Plugin.res and Main.res
                     are written into ./src, composing the plugin whose sources
                     are <srcDir> under <Namespace>`

type args = {variant: Config.variant, srcDir: string}

let parseArgs = (argv: array<string>): result<args, string> =>
  CliArgs.parse(~strings=["aws"], argv)
  ->Result.flatMap(a => a->CliArgs.atMost(1))
  ->Result.flatMap(a =>
    switch (a->CliArgs.string("aws"), a->CliArgs.positionals->Array.get(0)) {
    | (Some(""), _) => Error("--aws needs a value")
    | (_, None | Some("")) => Error("<srcDir> is required.")
    | (None, Some(srcDir)) => Ok({variant: Config.Composition, srcDir})
    | (Some(compositionNamespace), Some(srcDir)) =>
      Ok({variant: Config.Aws({compositionNamespace: compositionNamespace}), srcDir})
    }
  )

let cli: CliArgs.cli<args> = {bin: "generate-plugin", usage, parse: parseArgs}

/** The generated files sit in the plugin's source tree, so they face its format
    gate like any other source. Codegen lays text out for reading, not for the
    formatter, so the formatter settles the layout before the file is written.
    Raising beats falling back: unformatted output would build and then fail the
    format gate on every regeneration. */
let formatted = (source: string, ~cwd: string): string =>
  NodeChildProcess.execFileSync(
    "pnpm",
    ["exec", "rescript", "format", "--stdin", ".res"],
    {cwd, encoding: "utf8", input: source},
  )

type composed = {
  config: Config.config,
  source: string,
  flowSteps: option<string>,
  boundaryTest: option<string>,
  eventShapesTest: option<string>,
  versionsModule: option<string>,
}

/** Where a deployed function imports the plugin's versions module from: its package
    name and the sources' path inside it. */
let versionsModuleUrl = (~srcDir: string): string => {
  let pluginDir = NodePath.dirname(srcDir)
  let packageName =
    Config.readJson(NodePath.join([pluginDir, "package.json"]))
    ->Option.flatMap(Config.getStrField(_, "name"))
    ->Option.getOr(NodePath.basename(pluginDir))
  Codegen.versionsModuleUrl(~packageName, ~srcPath=NodePath.basename(srcDir))
}

let compose = (~srcDir: string, ~variant: Config.variant): composed => {
  let config = {...Config.read(~srcDir), variant}
  let packaged =
    config.slicesFrom
    ->Option.getOr([])
    ->Array.map(Packaged.scan(~pluginDir=NodePath.dirname(srcDir), ~exclude=config.exclude, _))
  let discovered = Array.concat(
    Discovery.scan(~srcDir, ~exclude=config.exclude),
    packaged->Array.flatMap(p => p.files),
  )
  let resolved = Pairing.resolve(discovered, ~srcDir)
  // Sits at the src root rather than in a kind folder, so `Discovery` never
  // sees it and it is not a component. Its presence is the whole question.
  let hasLifecycleModel = NodePath.join([srcDir, "LifecycleModel.res"])->NodeFs.existsSync
  let identities =
    Discovery.scanIdentities(~srcDir, ~exclude=config.exclude)
    ->Array.concat(packaged->Array.flatMap(p => p.identities))
    ->Array.toSorted(String.compare)
  // Beside `Roles.res`, at the src root for the same reason as the lifecycle
  // model: it is a declaration about the plugin, not a component.
  let hasAdmission = NodePath.join([srcDir, "Admission.res"])->NodeFs.existsSync
  let admissionDoors = Discovery.scanAdmissionDoors(~srcDir, discovered)
  // Every versions file of the plugin and of the packages it lists, as the module that
  // holds it. Any slice may read any event of the boundary, so the list is the plugin's.
  let versionsFiles =
    Discovery.scanVersions(~srcDir, ~exclude=config.exclude)
    ->Array.map(f => (f.stem, NodePath.join([srcDir, f.relPath])))
    ->Array.concat(
      packaged->Array.flatMap(p =>
        Discovery.scanVersions(~srcDir=p.origin.srcDir, ~exclude=[])->Array.map(f => (
          `${p.origin.namespace}.${f.stem}`,
          NodePath.join([p.origin.srcDir, f.relPath]),
        ))
      ),
    )
  // An event type several slices produce has one versions file.
  let slicesFiles =
    versionsFiles->Array.filter(((_, path)) =>
      !Discovery.versionsInAggregate(path->NodePath.relative(srcDir, _))
    )
  slicesFiles->Array.forEach(((_, path)) =>
    path
    ->Discovery.versionedEvents
    ->Array.forEach(event =>
      switch slicesFiles->Array.find(
        ((_, other)) => other != path && other->Discovery.versionedEvents->Array.includes(event),
      ) {
      | Some((_, other)) if path < other =>
        JsError.throwWithMessage(
          `Generator: ${event} has old versions in ${path} and in ${other}; an event several slices produce has one versions file.`,
        )
      | _ => ()
      }
    )
  )
  let source = Codegen.render(
    ~config,
    ~resolved,
    ~discovered,
    ~hasLifecycleModel,
    ~identities,
    ~hasAdmission,
    ~admissionDoors,
    ~aliases=Packaged.aliases(packaged),
    ~versions=versionsFiles->Array.map(((m, _)) => m),
  )
  {
    config,
    source,
    flowSteps: Codegen.renderFlowSteps(~resolved, ~discovered),
    boundaryTest: Codegen.renderBoundaryTest(~config, ~resolved),
    eventShapesTest: Codegen.renderEventShapesTest(
      ~config,
      ~resolved,
      ~hasVersions=versionsFiles->Array.length > 0,
    ),
    versionsModule: Codegen.renderVersionsModule(
      ~config,
      ~resolved,
      ~versions=versionsFiles->Array.map(((m, _)) => m),
      ~moduleUrl=versionsModuleUrl(~srcDir),
    ),
  }
}

/** The composition for the plugin whose sources are `srcDir`, unformatted.
    Reads the sources and any package plugin.json lists; writes nothing. */
let render = (~srcDir: string, ~variant: Config.variant): (Config.config, string) => {
  let {config, source} = compose(~srcDir, ~variant)
  (config, source)
}

/** A plugin's tests folder gets its flow steps when its tests can compile
    them: the folder is there and the plugin depends on the test package. */
let flowStepsDir = (~srcDir: string): option<string> => {
  let pluginDir = NodePath.dirname(srcDir)
  let testsDir = NodePath.join([pluginDir, "tests"])
  let dependsOnGwt =
    Config.readJson(NodePath.join([pluginDir, "rescript.json"]))
    ->Option.flatMap(JSON.Decode.object)
    ->Option.flatMap(d => d->Dict.get("dependencies"))
    ->Option.flatMap(JSON.Decode.array)
    ->Option.mapOr(false, deps =>
      deps->Array.some(dep =>
        dep->JSON.Decode.string->Option.mapOr(false, String.endsWith(_, "/reventless-gwt"))
      )
    )
  NodeFs.existsSync(testsDir) && dependsOnGwt ? Some(testsDir) : None
}

// A usage mistake exits non-zero, so `prebuild` (and CI) fail instead of
// continuing green with no Plugin.res generated.
let main = () =>
  CliArgs.run(cli, async ({variant, srcDir: srcDirArg}) => {
    // Resolve to absolute path (handles relative paths and trailing slashes)
    let srcDir = NodePath.resolve([srcDirArg])
    let {config, source, flowSteps, boundaryTest, eventShapesTest, versionsModule} = compose(
      ~srcDir,
      ~variant,
    )

    let outputDir = switch variant {
    | Config.Composition => srcDir
    | Config.Aws(_) => NodePath.join([NodeProcess.cwd(), "src"])
    }

    let pluginPath = NodePath.join([outputDir, "Plugin.res"])
    NodeFs.writeFileSync(pluginPath, source->formatted(~cwd=outputDir))
    Console.log("Generated: " ++ pluginPath)

    switch variant {
    | Config.Composition =>
      let writeTest = (source, ~file) =>
        switch (source, flowStepsDir(~srcDir)) {
        | (Some(source), Some(testsDir)) =>
          let path = NodePath.join([testsDir, file])
          NodeFs.writeFileSync(path, source->formatted(~cwd=testsDir))
          Console.log("Generated: " ++ path)
        | _ => ()
        }
      writeTest(flowSteps, ~file="Flow.res")
      writeTest(boundaryTest, ~file="DcbBoundary_GWT.res")
      writeTest(eventShapesTest, ~file="EventShapes_GWT.res")
      // Written where there are versions, and taken away where there are none any more.
      let versionsPath = NodePath.join([srcDir, Codegen.versionsModuleName ++ ".res"])
      switch versionsModule {
      | Some(source) =>
        NodeFs.writeFileSync(versionsPath, source->formatted(~cwd=srcDir))
        Console.log("Generated: " ++ versionsPath)
      | None =>
        [
          versionsPath,
          NodePath.join([srcDir, Codegen.versionsModuleName ++ ".res.mjs"]),
        ]->Array.forEach(path =>
          if path->NodeFs.existsSync {
            NodeFs.unlinkSync(path)
            Console.log("Removed: " ++ path)
          }
        )
      }
    | Config.Aws(_) =>
      let mainSource = Codegen.renderMain(~config)
      let mainPath = NodePath.join([outputDir, "Main.res"])
      NodeFs.writeFileSync(mainPath, mainSource->formatted(~cwd=outputDir))
      Console.log("Generated: " ++ mainPath)
    }
  })
