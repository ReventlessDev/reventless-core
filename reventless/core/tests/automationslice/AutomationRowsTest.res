// An automation that works through a view's rows: while a sale lasts, every open basket
// in its category is sent the sale's price. Each sweep reads the rows the item matches,
// sends to the baskets not answered yet, and leaves the item open until its time.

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

module SaleSpec = {
  let name = "PriceBasketsForSale"
  let moduleUrl = "test"
  @schema
  type todoItem = {saleId: string, categoryId: string, until: float}
  @schema
  type command = ApplySalePrice({saleId: string, basketId: string})
  let maxRetries = 2
  let targetName = "ApplySalePrice"
  let schedule = None
}

module SaleSource = {
  module Id = Reventless.Id.String
  let name = "SaleTopic"
  @schema
  type event = SaleAnnounced({saleId: string, categoryId: string, until: float})
}

module OpenBaskets = {
  @schema
  type state = {basketId: string, categoryId: string, checkedOut: bool}
}

module FromSales = Reventless.AutomationSlice.Mapping.Make(
  SaleSource,
  SaleSpec,
  {
    let collect = (event: SaleSource.event, ~sourceId as _, _ctx) =>
      switch event {
      | SaleAnnounced({saleId, categoryId, until}) => [
          (saleId, ({saleId, categoryId, until}: SaleSpec.todoItem)),
        ]
      }
    let resolve = (_: SaleSource.event) => None
    let reschedule = _ => []
  },
)

module SaleAutomation: Reventless.AutomationSlice.Automation with module Spec := SaleSpec = {
  let process = (_, _, ~now as _) => None
  let openUntil = (item: SaleSpec.todoItem) => Some(item.until)
  let processRows = (_id, item: SaleSpec.todoItem, rows: array<OpenBaskets.state>, ~now as _) =>
    rows
    ->Array.filter(r => !r.checkedOut)
    ->Array.map(r => (
      r.basketId,
      SaleSpec.ApplySalePrice({saleId: item.saleId, basketId: r.basketId}),
    ))
  let worksThrough = Some(
    module(
      {
        type item = SaleSpec.todoItem
        type command = SaleSpec.command
        type row = OpenBaskets.state
        let view = "OpenBaskets"
        let rowSchema = OpenBaskets.stateSchema
        let rowsWhere = [("categoryId", (item: item) => item.categoryId)]
        let processRows = processRows
      }: Reventless.AutomationSlice.WorksThrough with
        type item = SaleSpec.todoItem
        and type command = SaleSpec.command

    ),
  )
  let onExhausted = (_, _, ~lastError as _) => None
  let moduleUrl = "test"
  module M = Reventless.AutomationSlice.Mappings.Make(SaleSpec)
  module type Mapping = M.Mapping
  let mappings: array<module(Mapping)> = [module(FromSales)]
}

module Callback = Cb.Make(SaleSpec, SaleAutomation)

let context: Reventless.AutomationSlice.context = {
  environment: "test",
  platformName: "test",
  pluginName: "test",
  sliceName: SaleSpec.name,
}

let announce = async (~saleId="sale-1", ~categoryId="shoes", ~until) => {
  let envelope = JSON.Encode.object(
    Dict.fromArray([
      ("id", saleId->JSON.Encode.string),
      (
        "meta",
        Message.generateMeta(~service=SaleSource.name)->Reventless.Util_Sury.toJson(
          Reventless.Message.metaSchema,
        ),
      ),
      (
        "event",
        SaleSource.SaleAnnounced({saleId, categoryId, until})->Reventless.Util_Sury.toJson(
          SaleSource.eventSchema,
        ),
      ),
    ]),
  )
  await Callback.phase1([envelope], context, ~capabilities=Reventless.Capabilities.none)
}

// The view, the reads made of it, the targets sent to, and those that refuse.
let view: ref<array<OpenBaskets.state>> = ref([])
let reads: ref<array<(string, array<(string, string)>)>> = ref([])
let readFails = ref(false)
let sent: ref<array<string>> = ref([])
let refusing: ref<array<string>> = ref([])
let sendFails = ref(false)

let readRows: Cb.readRows = async (~view as name, ~where) => {
  reads := reads.contents->Array.concat([(name, where)])
  if readFails.contents {
    JsError.throwWithMessage("the view is unavailable")
  }
  view.contents
  ->Array.filter(r =>
    where->Array.every(((field, value)) => field == "categoryId" && r.categoryId == value)
  )
  ->Array.map(r => r->Reventless.Util_Sury.toJson(OpenBaskets.stateSchema))
}

let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async _ => ()
let publishJsonsAndWait: ReventlessInfra.CommandTopic.publishJsonsAndWait = async commands => {
  if sendFails.contents {
    JsError.throwWithMessage("the queue is unavailable")
  }
  sent := sent.contents->Array.concat(commands->Array.map(c => c.id))
  commands->Array.map((c): ReventlessInfra.CommandTopic.commandOutcome =>
    refusing.contents->Array.includes(c.id)
      ? Rejected({
          msgId: c.meta.msgId,
          errorCode: "CheckedOut",
          errorDetail: None,
          cause: DomainRejection,
        })
      : Accepted({msgId: c.meta.msgId, eventCount: 1})
  )
}

/** A sweep: the targets it sent to. */
let sweep = async () => {
  sent := []
  await Callback.phase2(publishJsons, ~publishJsonsAndWait, ~readRows)
  sent.contents->Array.toSorted(String.compare)
}

let row = () => Callback.todoItems->Dict.get("sale-1")->Option.getOrThrow

let basket = (~id, ~categoryId="shoes", ~checkedOut=false): OpenBaskets.state => {
  basketId: id,
  categoryId,
  checkedOut,
}

describe("an automation that works through a view's rows", () => {
  beforeAll(() =>
    jest->useFakeTimers({
      doNotFake: [
        "hrtime",
        "nextTick",
        "performance",
        "queueMicrotask",
        "requestAnimationFrame",
        "cancelAnimationFrame",
        "requestIdleCallback",
        "cancelIdleCallback",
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
    Callback.todoItems->Dict.keysToArray->Array.forEach(k => Callback.todoItems->Dict.delete(k))
    view := [
        basket(~id="b1"),
        basket(~id="b2", ~categoryId="hats"),
        basket(~id="b3", ~checkedOut=true),
      ]
    reads := []
    readFails := false
    refusing := []
    sendFails := false
  })

  test("reads the rows the item matches, and sends to each one it acts on", async () => {
    await announce(~until=start +. hour)
    expect(row().openUntil)->toEqual(Some(start +. hour))
    expect(await sweep())->toEqual(["b1"])
    expect(reads.contents)->toEqual([("OpenBaskets", [("categoryId", "shoes")])])
    expect(row().status)->toEqual(Cb.Pending)
    expect(row().answered)->toEqual(Some(["b1"]))
  })

  test("a second sweep over the same rows sends nothing", async () => {
    await announce(~until=start +. hour)
    let _ = await sweep()
    expect(await sweep())->toEqual([])
  })

  test("a row that comes into the view is sent at the next sweep", async () => {
    await announce(~until=start +. hour)
    let _ = await sweep()
    view := view.contents->Array.concat([basket(~id="b4")])
    expect(await sweep())->toEqual(["b4"])
  })

  test("a refusal is an answer: the target is not sent again", async () => {
    refusing := ["b1"]
    await announce(~until=start +. hour)
    expect(await sweep())->toEqual(["b1"])
    expect(row().answered)->toEqual(Some(["b1"]))
    expect(row().lastError)->toEqual(Some("b1: CheckedOut"))
    expect(await sweep())->toEqual([])
  })

  test("a target whose send failed is sent again, within the retry budget", async () => {
    await announce(~until=start +. hour)
    sendFails := true
    let _ = await sweep()
    expect(row().answered)->toEqual(Some([]))
    sendFails := false
    expect(await sweep())->toEqual(["b1"])
  })

  test("a target sent its command as often as the budget allows is given up", async () => {
    await announce(~until=start +. hour)
    sendFails := true
    let _ = await sweep()
    let _ = await sweep()
    sendFails := false
    expect(await sweep())->toEqual([])
    expect(row().answered)->toEqual(Some(["b1"]))
  })

  test("a read that fails leaves the item open for the next sweep", async () => {
    await announce(~until=start +. hour)
    readFails := true
    expect(await sweep())->toEqual([])
    expect(row().status)->toEqual(Cb.Pending)
    readFails := false
    expect(await sweep())->toEqual(["b1"])
  })

  test("the item is completed at the first sweep at or after its time", async () => {
    await announce(~until=start +. hour)
    let _ = await sweep()
    jest->setSystemTime(start +. hour)
    view := view.contents->Array.concat([basket(~id="b4")])
    expect(await sweep())->toEqual([])
    expect(row().status)->toEqual(Cb.Completed)
    expect(row().answered)->toEqual(None)
  })
})

describe("the plugin's build checks the view an automation works through", () => {
  let index = (field): Reventless.ReadModel.indexConfig => {
    index: field,
    type_: "S",
    projectionType: ALL,
  }
  let worksThrough = AutomationSlice_Rows.of_(SaleAutomation.worksThrough)->Option.getOrThrow
  let check = views =>
    AutomationSlice_Rows.check(~slice=SaleSpec.name, worksThrough, ~views=Dict.fromArray(views))

  testSync("names the view and the fields its rows are matched on", () =>
    expect(worksThrough)->toEqual({
      AutomationSlice_Rows.view: "OpenBaskets",
      fields: ["categoryId"],
    })
  )
  testSync("passes a view that indexes every field", () =>
    expect(check([("OpenBaskets", [index("categoryId")])]))->toEqual(Ok())
  )
  testSync("refuses a field the view does not index, naming the field and the view", () =>
    expect(check([("OpenBaskets", [index("basketId")])]))->toEqual(
      Error(`AutomationSlice "PriceBasketsForSale" matches the rows of "OpenBaskets" on categoryId, which "OpenBaskets" does not index. Mark each with @index in its state, so every read is an index lookup.`),
    )
  )
  testSync("refuses a view the plugin does not keep", () =>
    expect(check([("Baskets", [index("categoryId")])])->Result.isError)->toBe(true)
  )
})
