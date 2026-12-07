// An item that stays open until a time: offered at every sweep after its command is
// answered, sent to each target once, and completed at its time. An item with no time
// is done once its command is answered, as before.

open JestGlobals

module Cb = AutomationSlice_Callback

type jestObj
type fakeTimersConfig = {doNotFake: array<string>}
@module("@jest/globals") external jest: jestObj = "jest"
@send external useFakeTimers: (jestObj, fakeTimersConfig) => unit = "useFakeTimers"
@send external useRealTimers: jestObj => unit = "useRealTimers"
@send external setSystemTime: (jestObj, float) => unit = "setSystemTime"

let start = Date.fromString("2026-12-07T09:00:00Z")->Date.getTime
let hour = 3600. *. 1000.

module RemindSpec = {
  let name = "RemindWhileOpen"
  let moduleUrl = "test"
  @schema
  type todoItem = {orderId: string, until?: float}
  @schema
  type command = Remind({orderId: string})
  let maxRetries = 2
  let targetName = "Remind"
  let schedule = None
}

module OrderSource = {
  module Id = Reventless.Id.String
  let name = "RemindOrderTopic"
  @schema
  type event = Opened({orderId: string, until?: float})
}

module FromOrders = Reventless.AutomationSlice.Mapping.Make(
  OrderSource,
  RemindSpec,
  {
    let collect = (event: OrderSource.event, ~sourceId as _, _ctx) =>
      switch event {
      | Opened({orderId, ?until}) => [(orderId, ({orderId, ?until}: RemindSpec.todoItem))]
      }
    let resolve = (_: OrderSource.event) => None
    let reschedule = _ => []
  },
)

let processed = ref(0)

module RemindAutomation: Reventless.AutomationSlice.Automation with module Spec := RemindSpec = {
  let process = (id, item: RemindSpec.todoItem, ~now as _) => {
    processed := processed.contents + 1
    Some((id, RemindSpec.Remind({orderId: item.orderId})))
  }
  let openUntil = (item: RemindSpec.todoItem) => item.until
  let worksThrough = None
  let onExhausted = (_, _, ~lastError as _) => None
  let moduleUrl = "test"
  module M = Reventless.AutomationSlice.Mappings.Make(RemindSpec)
  module type Mapping = M.Mapping
  let mappings: array<module(Mapping)> = [module(FromOrders)]
}

module Callback = Cb.Make(RemindSpec, RemindAutomation)

let context: Reventless.AutomationSlice.context = {
  environment: "test",
  platformName: "test",
  pluginName: "test",
  sliceName: RemindSpec.name,
}

let open_ = async (~orderId="o-1", ~until=?) => {
  let envelope = JSON.Encode.object(
    Dict.fromArray([
      ("id", orderId->JSON.Encode.string),
      (
        "meta",
        Message.generateMeta(~service=OrderSource.name)->Reventless.Util_Sury.toJson(
          Reventless.Message.metaSchema,
        ),
      ),
      (
        "event",
        OrderSource.Opened({orderId, ?until})->Reventless.Util_Sury.toJson(OrderSource.eventSchema),
      ),
    ]),
  )
  await Callback.phase1([envelope], context, ~capabilities=Reventless.Capabilities.none)
}

let sent: ref<array<string>> = ref([])
let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async _ => ()
let publishJsonsAndWait: ReventlessInfra.CommandTopic.publishJsonsAndWait = async commands => {
  sent := sent.contents->Array.concat(commands->Array.map(c => c.id))
  commands->Array.map((c): ReventlessInfra.CommandTopic.commandOutcome => Accepted({
    msgId: c.meta.msgId,
    eventCount: 1,
  }))
}

let sweep = async () => {
  sent := []
  await Callback.phase2(publishJsons, ~publishJsonsAndWait)
  sent.contents
}

let row = () => Callback.todoItems->Dict.get("o-1")->Option.getOrThrow

describe("an item that stays open until a time", () => {
  beforeAll(() =>
    jest->useFakeTimers({
      doNotFake: [
        "hrtime",
        "nextTick",
        "performance",
        "queueMicrotask",
        "setImmediate",
        "clearImmediate",
        "setInterval",
        "clearInterval",
        "setTimeout",
        "clearTimeout",
      ],
    })
  )
  afterAll(() => jest->useRealTimers)

  beforeEach(() => {
    jest->setSystemTime(start)
    processed := 0
    Callback.todoItems->Dict.keysToArray->Array.forEach(k => Callback.todoItems->Dict.delete(k))
  })

  test("is offered again after its command is answered, and not sent twice", async () => {
    await open_(~until=start +. hour)
    expect(await sweep())->toEqual(["o-1"])
    expect(row().status)->toEqual(Cb.Pending)
    expect(row().answered)->toEqual(Some(["o-1"]))
    expect(await sweep())->toEqual([])
    expect(processed.contents)->toBe(2)
  })

  test("is completed at the first sweep at or after its time", async () => {
    await open_(~until=start +. hour)
    let _ = await sweep()
    jest->setSystemTime(start +. hour)
    expect(await sweep())->toEqual([])
    expect(row().status)->toEqual(Cb.Completed)
  })

  test("an item with no time is done once its command is sent, as before", async () => {
    await open_()
    expect(row().openUntil)->toEqual(None)
    expect(await sweep())->toEqual(["o-1"])
    expect(row().status)->toEqual(Cb.Processing)
    expect(row().answered)->toEqual(None)
    expect(await sweep())->toEqual([])
    expect(processed.contents)->toBe(1)
  })
})
