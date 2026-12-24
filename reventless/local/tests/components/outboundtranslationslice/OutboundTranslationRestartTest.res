// A restart of the local platform, and its sweep, for outgoing calls: what was not
// finished is read back and tried again, and a call under way when the platform
// stopped waits until its claim has run out, since nobody knows whether it went
// through. Each platform here is the same slice made anew over one SQLite database.

open JestGlobals
open TestFixtures

module Callback = ReventlessCore.OutboundTranslationSlice_Callback

let _ = TestRunner.setup()

module OrderSource = {
  let name = "ConfirmOrderEventTopic"
  @schema
  type event = OrderPlaced({orderId: string})
}

module ConfirmSpec = {
  let name = "ConfirmOrder"
  let moduleUrl: string = %raw(`import.meta.url`)

  @schema
  type consumedEvent = OrderPlaced({orderId: string})

  @schema
  type outboundItem = {orderId: string}

  @schema
  type inboundCommand = unit

  let maxRetries = 3
  let targetName = None
  let sourceNames = [OrderSource.name]
  let externalSystem = Some("EmailService")
  let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []
  let traits: array<Reventless.Trait.t> = []
}

// What the outside service does with a call, and the calls it was sent.
let answer: ref<unit => promise<result<unit, string>>> = ref(async () => Ok())
let calls: ref<array<string>> = ref([])

module ConfirmTranslation: Reventless.OutboundTranslationSlice.Translation
  with module Spec := ConfirmSpec = {
  let moduleUrl: string = %raw(`import.meta.url`)
  let collect = (ConfirmSpec.OrderPlaced({orderId}), ~sourceId as _) => [
    (orderId, ({orderId: orderId}: ConfirmSpec.outboundItem)),
  ]
  let translate = async (_id, item: ConfirmSpec.outboundItem, ~capabilities as _) => {
    calls := calls.contents->Array.concat([item.orderId])
    (await answer.contents())->Result.map(() => None)
  }
  let onExhausted = (_id, _item: ConfirmSpec.outboundItem, ~lastError as _) => None
}

let orderResource: ReventlessInfra.Adapter.resource = ReventlessInfra.Adapter.make(
  ~name=OrderSource.name->Pulumi.Output.make,
  ~id=OrderSource.name->Pulumi.Output.make,
  ~urn=OrderSource.name->Pulumi.Output.make,
  ~service="memory:InMemory"->Pulumi.Output.make,
)

let settle = async () =>
  for _ in 1 to 5 {
    await Promise.make((resolve, _) => {
      let _ = setTimeout(() => resolve(), 0)
    })
  }

type platform = {
  place: string => promise<unit>,
  row: string => option<Callback.todoRow>,
  setRow: (string, Callback.todoRow) => promise<unit>,
}

/** A platform holding the slice, started on the database in use; the one before it is gone. */
let start = async (): platform => {
  LocalAutomationSweep.reset()
  module Bus = LocalBus.Make()
  module LogMaker = DcbEventLog_Builder.Make(Bus)
  module Maker = OutboundTranslationSlice_Builder.Make(Bus)
  module Slice = Maker.Make(ConfirmSpec, ConfirmTranslation)
  let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async _ => ()
  let slice = Slice.make(
    ~dcbEventLog=LogMaker.make(
      ~name="RestartLog",
      ~partitionTag=Reventless.DcbTag.Simple({key: "orderId"}),
    ),
    ~allEventTopics=Dict.fromArray([
      (OrderSource.name, {ReventlessInfra.EventTopic.resources: [orderResource]}),
    ]),
    ~publishJsons=publishJsons->Pulumi.Output.make,
  )
  let _ = await slice->Slice.operations->TestRunner.resolve
  await settle()
  {
    place: async orderId => {
      let meta = makeTestMeta(~service=OrderSource.name)
      await Bus.publishEvent(
        OrderSource.name,
        "test",
        meta,
        JSON.Encode.object(
          Dict.fromArray([
            ("id", orderId->JSON.Encode.string),
            ("meta", meta->Reventless.Util_Sury.toJson(Reventless.Message.metaSchema)),
            (
              "event",
              OrderSource.OrderPlaced({orderId: orderId})->Reventless.Util_Sury.toJson(
                OrderSource.eventSchema,
              ),
            ),
          ]),
        ),
      )
      await settle()
    },
    row: id =>
      Bus.getQueryDbScan(Slice.queryDbName)
      ->Option.mapOr([], scan => scan())
      ->Array.find(row =>
        row->JSON.Decode.object->Option.flatMap(o => o->Dict.get("id")) ==
          Some(id->JSON.Encode.string)
      )
      ->Option.map(row => row->Reventless.Util_Sury.fromJson(Callback.todoRowSchema)),
    setRow: async (id, row) => {
      let _ = await (Bus.getQueryDb(Slice.queryDbName)->Option.getOrThrow).save(
        id,
        row->Reventless.Util_Sury.toJson(Callback.todoRowSchema),
        Overwrite,
        None,
      )
    },
  }
}

let sweep = async () => {
  await LocalAutomationSweep.sweepOnce()
  await settle()
}

let standing = (platform, id) => platform.row(id)->Option.map(r => (r.status, r.retryCount))

describe("outgoing calls on the local platform", () => {
  let _ = beforeEach(() => {
    BackendState.setSqlite(~db=SqliteDriver.openDb(~path=":memory:"), ~path=":memory:")
    answer := (async () => Ok())
    calls := []
  })
  let _ = afterAll(() => {
    TestRunner.resetAutomationSweep()
    BackendState.setMemory()
  })

  testPromise("the sweep tries a failed call again, with no further event", async () => {
    let platform = await start()
    answer := (async () => Error("the mail service is down"))
    await platform.place("o1")
    expect(platform->standing("o1"))->toEqual(Some((Callback.Failed, 1)))

    answer := (async () => Ok())
    await sweep()
    expect((calls.contents, platform->standing("o1")))->toEqual((
      ["o1", "o1"],
      Some((Callback.Completed, 1)),
    ))
  })

  testPromise("a call that had failed is tried again after a restart", async () => {
    let before = await start()
    answer := (async () => Error("the mail service is down"))
    await before.place("o1")

    let after = await start()
    answer := (async () => Ok())
    await sweep()
    await sweep()
    expect((calls.contents, after->standing("o1")))->toEqual((
      ["o1", "o1"],
      Some((Callback.Completed, 1)),
    ))
  })

  testPromise("a call under way at the stop waits for its claim to run out", async () => {
    let before = await start()
    answer := (() => Promise.make((_, _) => ()))
    await before.place("o1")
    expect(before->standing("o1"))->toEqual(Some((Callback.Processing, 0)))

    answer := (async () => Ok())
    let after = await start()
    await sweep()
    expect(calls.contents)->toEqual(["o1"])

    let row = after.row("o1")->Option.getOrThrow
    await after.setRow("o1", {...row, claimedUntil: "2026-01-01T00:00:00.000Z"})
    let later = await start()
    await sweep()
    expect((calls.contents, later->standing("o1")))->toEqual((
      ["o1", "o1"],
      Some((Callback.Completed, 0)),
    ))
  })

  testPromise("what was sent or given up is not sent again", async () => {
    let before = await start()
    await before.place("sent")
    await before.place("given-up")
    let row = before.row("given-up")->Option.getOrThrow
    await before.setRow("given-up", {...row, status: Abandoned})

    let _ = await start()
    await sweep()
    expect(calls.contents)->toEqual(["sent", "given-up"])
  })
})
