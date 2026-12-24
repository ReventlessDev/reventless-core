// A restart of the local platform: what an automation has not finished is read back
// from the store. Each platform here is the same slice made anew, with nothing in
// memory, over one SQLite database.

open JestGlobals
open TestFixtures

module Callback = ReventlessCore.AutomationSlice_Callback
module Deadline = AutomationSweepFixtures

let topicOf = (name, resource): ReventlessCore.EventTopic.allOutputs =>
  Dict.fromArray([(name, {ReventlessInfra.EventTopic.resources: [resource]})])

let contextOf = (sliceName): Reventless.AutomationSlice.context => {
  environment: "local",
  platformName: "local",
  pluginName: "TestPlugin",
  sliceName,
}

let settle = async () =>
  for _ in 1 to 5 {
    await Promise.make((resolve, _) => {
      let _ = setTimeout(() => resolve(), 0)
    })
  }

type deadlines = {
  place: (string, ~within: float) => promise<unit>,
  sweep: unit => promise<unit>,
  sent: unit => array<string>,
  row: string => option<Callback.todoRow>,
  setRow: (string, Callback.todoRow) => promise<unit>,
}

/** A platform holding the deadline slice, started on the database in use. */
let startDeadlines = async (): deadlines => {
  module Bus = LocalBus.Make()
  module Maker = AutomationSlice_Builder.Make(Bus)
  module Slice = Maker.Make(Deadline.CancelUnshippedSpec, Deadline.CancelUnshippedAutomation)
  let sent = []
  let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async commands =>
    commands->Array.forEach(c => sent->Array.push(c.id))
  let slice = Slice.make(
    ~allEventTopics=topicOf(Deadline.OrderSource.name, Deadline.orderResource),
    ~publishJsons=publishJsons->Pulumi.Output.make,
    ~context=contextOf(Slice.Spec.name),
  )
  let ops = await slice->ReventlessCore.Component.operations->TestRunner.resolve
  await settle()
  let store = () => Bus.getQueryDb(Slice.queryDbName)->Option.getOrThrow
  {
    place: async (orderId, ~within) => {
      let meta = {
        ...makeTestMeta(~service=Deadline.OrderSource.name),
        time: Date.now()->Date.fromTime->Date.toISOString,
      }
      let event = Deadline.OrderSource.OrderPlaced({orderId, within})
      await Bus.publishEvent(
        Deadline.OrderSource.name,
        "test",
        meta,
        JSON.Encode.object(
          Dict.fromArray([
            ("id", orderId->JSON.Encode.string),
            ("meta", meta->Reventless.Util_Sury.toJson(Reventless.Message.metaSchema)),
            ("event", event->Reventless.Util_Sury.toJson(Deadline.OrderSource.eventSchema)),
          ]),
        ),
      )
      await settle()
    },
    sweep: () => ops.processPending(),
    sent: () => sent,
    row: id =>
      Bus.getQueryDbScan(Slice.queryDbName)
      ->Option.mapOr([], scan => scan())
      ->Array.find(row =>
        row->JSON.Decode.object->Option.flatMap(o => o->Dict.get("id")) ==
          Some(id->JSON.Encode.string)
      )
      ->Option.map(row => row->Reventless.Util_Sury.fromJson(Callback.todoRowSchema)),
    setRow: async (id, row) => {
      let _ = await store().save(
        id,
        row->Reventless.Util_Sury.toJson(Callback.todoRowSchema),
        Overwrite,
        None,
      )
    },
  }
}

describe("an automation after the local platform restarts", () => {
  let _ = beforeEach(() =>
    BackendState.setSqlite(~db=SqliteDriver.openDb(~path=":memory:"), ~path=":memory:")
  )
  let _ = afterAll(() => {
    TestRunner.resetAutomationSweep()
    BackendState.setMemory()
  })

  testPromise("sends what was waiting when it stopped, once", async () => {
    let before = await startDeadlines()
    await before.place("o1", ~within=200.)
    expect(before.sent())->toEqual([])

    let after = await startDeadlines()
    await Promise.make(
      (resolve, _) => {
        let _ = setTimeout(() => resolve(), 250)
      },
    )
    await after.sweep()
    await after.sweep()
    expect((after.sent(), after.row("o1")->Option.map(r => r.status)))->toEqual((
      ["o1"],
      Some(Callback.Processing),
    ))
  })

  testPromise("keeps the tries a failed item has used, and the item an event had", async () => {
    let before = await startDeadlines()
    await before.place("o1", ~within=0.)
    let row = before.row("o1")->Option.getOrThrow
    await before.setRow("o1", {...row, status: Failed, retryCount: 1})

    let after = await startDeadlines()
    // Delivered again: the item stands as it was.
    await after.place("o1", ~within=60_000.)
    expect((after.sent(), after.row("o1")->Option.map(r => (r.status, r.retryCount))))->toEqual((
      ["o1"],
      Some((Callback.Processing, 1)),
    ))
  })

  testPromise("leaves what was finished or given up alone", async () => {
    let before = await startDeadlines()
    await before.place("done", ~within=0.)
    await before.place("given-up", ~within=0.)
    let row = before.row("done")->Option.getOrThrow
    await before.setRow("done", {...row, status: Completed})
    await before.setRow("given-up", {...row, status: Abandoned})

    let after = await startDeadlines()
    await after.sweep()
    expect(after.sent())->toEqual([])
  })

  testPromise("a row it cannot read does not keep the others waiting", async () => {
    let before = await startDeadlines()
    await before.place("o1", ~within=100.)
    BackendState.getSqliteDb()
    ->Option.getOrThrow
    ->SqliteDriver.exec(
      `INSERT INTO ${QueryDbStorage_Sqlite.tableName(
          "CancelUnshippedTodo",
        )}(partition_key, sub_key, item) VALUES('a-broken', '', '{"status":"Unheard of"}')`,
    )

    let after = await startDeadlines()
    await Promise.make(
      (resolve, _) => {
        let _ = setTimeout(() => resolve(), 150)
      },
    )
    await after.sweep()
    expect(after.sent())->toEqual(["o1"])
  })
})
