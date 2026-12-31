// Whether a plugin's `event-shapes.json` says what its code stores. `generate-plugin`
// writes this test for every plugin, so a changed event shape that nobody recorded
// fails the plugin's own tests, in every app. What the kept deployments hold is
// compared by `check-event-shapes`, which reads the branches that feed them.

/** The URL of the module that reads it: the generated test passes its own. `url`, not
    `dirname`, which Jest's module loader leaves undefined. */
@val @scope(("import", "meta"))
external here: string = "url"

let check = (
  ~system: string,
  ~testUrl: string,
  ~slices: array<Reventless.DcbTag.sliceSchemas>,
  ~aggregates: array<(string, S.t<unknown>)>,
  ~versions: array<Reventless.EventVersions.t>,
): Outcome.outcome => {
  let dir = NodePath.dirname(NodeUrl.fileURLToPath(testUrl))
  let fileName = Reventless.CheckEventShapes.fileName
  let current = Reventless.EventShapes.ofPlugin(
    ~slices,
    ~aggregates,
    ~versionsOf=Reventless.EventShapes.versionsFrom(versions),
  )
  let path = NodePath.join([dir, "..", fileName])
  let recorded = switch NodeFs.readFileSync(path)->Reventless.EventShapes.parse {
  | Ok(committed) if !Reventless.EventShapes.stale(~committed, ~current) => []
  | Ok(_) => [`${fileName} is stale; run check-event-shapes --update and commit it`]
  | Error(e) => [`${fileName} cannot be read: ${e}`]
  | exception _ => [`no ${fileName}; run check-event-shapes --update and commit it`]
  }
  switch recorded {
  | [] => Outcome.pass
  | findings => Outcome.fail(EventShapesDisagree({boundary: system, findings}))
  }
}

/** The test of one plugin's recorded event shapes, named for the plugin. */
let test = (
  ~system: string,
  ~testUrl: string,
  ~slices: array<Reventless.DcbTag.sliceSchemas>=[],
  ~aggregates: array<(string, S.t<unknown>)>=[],
  ~versions: array<Reventless.EventVersions.t>=[],
) =>
  JestBind.test(~slice=system, `the ${system} events are stored as event-shapes.json says`, () =>
    check(~system, ~testUrl, ~slices, ~aggregates, ~versions)
  )
