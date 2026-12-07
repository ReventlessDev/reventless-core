// Two systems, each with a read model of one name (a step's to-do list, a view of *the
// sessions*), on one local platform. Each is kept by its system and its name (`ReadModelKey`):
// its own rows, its own bus registrations, its own resolvers and query engine reads, its own
// catch-up point and recorded shape.

@@warning("-44")

open JestGlobals

let _ = TestRunner.setup()

let opts: Pulumi.CustomResourceOptions.t = {}

let within = (plugin, fn) =>
  ReventlessCore.ResourceAttribution.within({platform: "local", plugin}, fn)

@schema
type row = {id: @s.matches(Reventless.DcbTag.string) string, by: string}

let rowSchemaWithAnnotations = rowSchema->S.Metadata.set(
  ~id=Reventless.StateAnnotations.stateAnnotationsId,
  {
    ids: ["id"],
    compositeIds: [],
    subIds: [],
    compositeSubIds: [],
    indexes: [],
    hidden: [],
    summary: [],
    drillTargets: [],
    drillTargetKeys: [],
    collapsed: [],
    scan: [],
    scanSort: [],
    semantic: [],
    metric: [],
    lifecycle: None,
    groupBy: None,
    visibility: None,
    live: None,
    retired: None,
  },
)

let authenticated: JSON.t = JSON.Encode.object(
  Dict.fromArray([
    ("request", JSON.Encode.object(Dict.fromArray([("headers", JSON.Encode.object(Dict.make()))]))),
    (
      "identity",
      (
        {
          ...Reventless.Identity.anonymous,
          userId: "test-user",
          username: "test-user",
          groups: ["User"],
        }: Reventless.Identity.t
      )->Obj.magic,
    ),
  ]),
)

let collect = async stream =>
  await stream->Stream.runCollect->Effect.catchAll(_ => Effect.succeed([]))->Effect.runPromise

let byOf = (items: array<JSON.t>) =>
  items->Array.filterMap(i =>
    i
    ->JSON.Decode.object
    ->Option.flatMap(d => d->Dict.get("by"))
    ->Option.flatMap(JSON.Decode.string)
  )

let rowOf = system =>
  JSON.Encode.object(
    Dict.fromArray([("id", JSON.Encode.string("t-1")), ("by", JSON.Encode.string(system))]),
  )

let systems = ["Charging", "Flexibility"]

describe("two systems, one read model name", () => {
  beforeEach(() => DomainGraphQL_Server.reset())

  testPromise("each system's storage keeps its own rows under its key", async () => {
    module Bus = LocalBus.Make()
    module Storage = LocalQueryDbStorage.Make(Bus)
    for i in 0 to systems->Array.length - 1 {
      let system = systems->Array.getUnsafe(i)
      let s = within(
        system,
        () => Storage.make(~name="TodoRM", ~indexes=[], ~api=(), ~apiRole=(), ~owner=None, ~opts),
      )
      let ops = await s.operations->TestRunner.resolve
      let _ = await ops.save("t-1", rowOf(system), ReventlessCore.QueryDb.Any, None)
    }
    let rowsOf = async key =>
      switch Bus.getQueryDb(key) {
      | Some(ops) => byOf(await ops.loadStream("t-1")->collect)
      | None => []
      }
    expect((
      await rowsOf("Charging__TodoRM"),
      await rowsOf("Flexibility__TodoRM"),
      // Neither is the name alone's: a lookup that says no system finds none.
      Bus.getQueryDb("TodoRM")->Option.isSome,
    ))->toEqual((["Charging"], ["Flexibility"], false))
  })

  testPromise("each system's query engine reads its own system's rows", async () => {
    module Bus = LocalBus.Make()
    module Storage = LocalQueryDbStorage.Make(Bus)
    module QE = LocalQueryEngine.Make(Bus)
    let read = []
    for i in 0 to systems->Array.length - 1 {
      let system = systems->Array.getUnsafe(i)
      let s = within(
        system,
        () => Storage.make(~name="TodoRM", ~indexes=[], ~api=(), ~apiRole=(), ~owner=None, ~opts),
      )
      let ops = await s.operations->TestRunner.resolve
      let _ = await ops.save("t-1", rowOf(system), ReventlessCore.QueryDb.Any, None)
    }
    for i in 0 to systems->Array.length - 1 {
      let system = systems->Array.getUnsafe(i)
      let engine = await within(system, () => QE.make(Dict.make()))->TestRunner.resolve
      let scanned = await engine.scan(~readModelName="TodoRM", ~filterConfigs=[], ~limit=10)
      let queried = await engine.query(
        ~readModelName="TodoRM",
        ~id=Reventless.QueryEngine.String("t-1"),
      )
      read->Array.push((byOf(scanned), byOf(queried)))
    }
    expect(read)->toEqual([(["Charging"], ["Charging"]), (["Flexibility"], ["Flexibility"])])
  })

  testPromise("each system's list resolver serves its own rows", async () => {
    module Bus = LocalBus.Make()
    module Storage = LocalQueryDbStorage.Make(Bus)
    module Resolvers = QueryDbResolvers_GraphQL.Make(Bus)
    for i in 0 to systems->Array.length - 1 {
      let system = systems->Array.getUnsafe(i)
      let key = ReventlessCore.ReadModelKey.of_(~plugin=Some(system), "TodoRM")
      // As Plugin_Builder registers them: under the system's key, with its own field names.
      ReventlessCore.Plugin_Helpers.queryFieldNamesRegistry->Dict.set(
        key,
        {
          singleFieldName: system ++ "_TodoRM",
          listFieldName: system ++ "_TodoRMs",
          returnTypeName: system ++ "_TodoRM",
          pluralTypeName: "[" ++ system ++ "_TodoRM]",
          includeIdParam: true,
          connectionSpec: true,
        },
      )
      ReventlessCore.Plugin_Helpers.stateSchemaRegistry->Dict.set(
        key,
        rowSchemaWithAnnotations->S.castToUnknown,
      )
      let s = within(
        system,
        () => {
          let s = Storage.make(
            ~name="TodoRM",
            ~indexes=[],
            ~api=(),
            ~apiRole=(),
            ~owner=None,
            ~opts,
          )
          let _: ReventlessCore.QueryDb_Adapter.resolvers = Resolvers.make(
            ~name="TodoRM",
            ~api=(),
            ~apiRole=(),
            ~dataSourceName=""->Pulumi.Output.make,
            ~indexes=[],
            ~subIdField=None,
            ~idResolverConfigs=[],
            ~idsResolverConfigs=[],
            ~authorization=Reventless.Authorization.AllowAuthenticated,
            ~opts,
          )
          s
        },
      )
      let ops = await s.operations->TestRunner.resolve
      let _ = await ops.save("t-1", rowOf(system), ReventlessCore.QueryDb.Any, None)
    }
    let served = []
    for i in 0 to systems->Array.length - 1 {
      let system = systems->Array.getUnsafe(i)
      let resolver = switch DomainGraphQL_Server.getQueryResolver(system ++ "_TodoRMs") {
      | Some(r) => r
      | None => JsError.throwWithMessage("not registered: " ++ system ++ "_TodoRMs")
      }
      let response = await resolver(
        JSON.Encode.null,
        JSON.Encode.object(Dict.make()),
        authenticated,
      )
      let nodes =
        response
        ->JSON.Decode.object
        ->Option.flatMap(d => d->Dict.get("edges"))
        ->Option.flatMap(JSON.Decode.array)
        ->Option.getOr([])
        ->Array.filterMap(e => e->JSON.Decode.object->Option.flatMap(d => d->Dict.get("node")))
      served->Array.push(byOf(nodes))
    }
    systems->Array.forEach(
      system => {
        let key = ReventlessCore.ReadModelKey.of_(~plugin=Some(system), "TodoRM")
        ReventlessCore.Plugin_Helpers.queryFieldNamesRegistry->Dict.delete(key)
        ReventlessCore.Plugin_Helpers.stateSchemaRegistry->Dict.delete(key)
      },
    )
    expect(served)->toEqual([["Charging"], ["Flexibility"]])
  })

  testSync("each system's catch-up point and shape are its own", () => {
    let db = SqliteDriver.openDb(~path=":memory:")
    let keys = systems->Array.map(s => ReventlessCore.ReadModelKey.of_(~plugin=Some(s), "TodoRM"))
    keys->Array.forEach(
      key =>
        ReventlessCore.Plugin_Helpers.stateSchemaRegistry->Dict.set(
          key,
          rowSchemaWithAnnotations->S.castToUnknown,
        ),
    )
    ProjectionCheckpoint.setPosition(db, "Charging__TodoRMEventColl", 4)
    ProjectionCheckpoint.setPosition(db, "Flexibility__TodoRMEventColl", 9)
    ProjectionCheckpoint.reshape(
      db,
      ~collectors=["Charging__TodoRMEventColl", "Flexibility__TodoRMEventColl"],
    )
    let shapes =
      db
      ->SqliteDriver.prepare("SELECT read_model FROM read_model_shape ORDER BY read_model")
      ->SqliteDriver.all([])
      ->Array.filterMap(r => r->Dict.get("read_model")->Option.flatMap(JSON.Decode.string))
    let fed = ProjectionCheckpoint.readModelOf("Flexibility__TodoRMEventColl")
    keys->Array.forEach(key => ReventlessCore.Plugin_Helpers.stateSchemaRegistry->Dict.delete(key))
    expect((
      fed,
      ProjectionCheckpoint.getPosition(db, "Charging__TodoRMEventColl"),
      ProjectionCheckpoint.getPosition(db, "Flexibility__TodoRMEventColl"),
      shapes,
    ))->toEqual((Some("Flexibility__TodoRM"), 4, 9, keys))
  })
})
