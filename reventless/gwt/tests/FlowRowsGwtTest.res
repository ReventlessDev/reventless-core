// A flow whose automation works through a view's rows: each sale prices every basket open in its
// category. The flow's record builds the rows, so the automation finds what earlier steps left.

open Flow_GWT

module Record = {
  let name = "Record"

  @schema
  type consumedEvent = SaleAnnounced({saleId: @s.matches(Reventless.DcbTag.string) string})

  @schema
  type command =
    | OpenBasket({basketId: @s.matches(Reventless.DcbTag.string) string, categoryId: string})
    | CloseBasket({basketId: @s.matches(Reventless.DcbTag.string) string})
    | AnnounceSale({saleId: @s.matches(Reventless.DcbTag.string) string, categoryId: string})

  @schema
  type error = Never

  @schema
  type event =
    | BasketOpened({basketId: @s.matches(Reventless.DcbTag.string) string, categoryId: string})
    | BasketClosed({basketId: @s.matches(Reventless.DcbTag.string) string})
    | SaleAnnounced({saleId: @s.matches(Reventless.DcbTag.string) string, categoryId: string})
}

module Record_Decision = {
  type state = unit
  let initialState = ()
  let evolve = (_, _) => ()
  let decide = (_, command) =>
    switch command {
    | Record.OpenBasket({basketId, categoryId}) => Ok([Record.BasketOpened({basketId, categoryId})])
    | CloseBasket({basketId}) => Ok([BasketClosed({basketId: basketId})])
    | AnnounceSale({saleId, categoryId}) => Ok([SaleAnnounced({saleId, categoryId})])
    }
}

module OpenBaskets = {
  @schema
  type state = {basketId: string, categoryId: string}

  module Id = Reventless.Id.StringPure

  @schema
  type consumedEvent =
    | BasketOpened({basketId: string, categoryId: string})
    | BasketClosed({basketId: string})
}

module OpenBaskets_Projection = {
  let project = ({event}: Reventless.StateViewSlice.consumed<OpenBaskets.consumedEvent>) =>
    switch event {
    | BasketOpened({basketId, categoryId}) => [
        Reventless.Projection.Set(basketId, ({basketId, categoryId}: OpenBaskets.state)),
      ]
    | BasketClosed({basketId}) => [Delete(basketId)]
    }
}

module PriceBaskets = {
  let name = "PriceBaskets"
  let moduleUrl = ""

  @schema
  type todoItem = {saleId: string, categoryId: string}

  @schema
  type command = ApplySalePrice({saleId: string, basketId: string})

  let maxRetries = 3
  let targetName = "Basket"
  let schedule = None
}

module PriceBaskets_Automation = {
  module M = Reventless.AutomationSlice.Mappings.Make(PriceBaskets)
  module type Mapping = M.Mapping
  let moduleUrl = ""

  module Sales = {
    module Id = Reventless.Id.String
    let name = "Sales"
    @schema
    type event = SaleAnnounced({saleId: string, categoryId: string})
  }

  module FromSales = Reventless.AutomationSlice.Mapping.Make(
    Sales,
    PriceBaskets,
    {
      let collect = (Sales.SaleAnnounced({saleId, categoryId}), ~sourceId as _, _ctx) => [
        (saleId, ({saleId, categoryId}: PriceBaskets.todoItem)),
      ]
      let resolve = _ => None
      let reschedule = _ => []
    },
  )

  let mappings: array<module(Mapping)> = [module(FromSales)]

  let process = (_, _, ~now as _) => None
  let openUntil = _ => None
  let processRows = (_id, item: PriceBaskets.todoItem, rows: array<OpenBaskets.state>, ~now as _) =>
    rows->Array.map(r => (
      r.basketId,
      PriceBaskets.ApplySalePrice({saleId: item.saleId, basketId: r.basketId}),
    ))
  let worksThrough = Some(
    module(
      {
        type item = PriceBaskets.todoItem
        type command = PriceBaskets.command
        type row = OpenBaskets.state
        let view = "OpenBaskets"
        let rowSchema = OpenBaskets.stateSchema
        let rowsWhere = [("categoryId", (item: item) => item.categoryId)]
        let processRows = processRows
      }: Reventless.AutomationSlice.WorksThrough with
        type item = PriceBaskets.todoItem
        and type command = PriceBaskets.command

    ),
  )
  let onExhausted = (_id, _item, ~lastError as _) => None
}

module Do = DecisionStep(Record, Record_Decision)
module Price = AutomationOverViewStep(
  PriceBaskets,
  PriceBaskets_Automation,
  OpenBaskets,
  OpenBaskets_Projection,
)
// The same automation without its view: the flow says what is missing.
module PriceBlind = AutomationStep(PriceBaskets, PriceBaskets_Automation)

let opens = (flow, basketId, categoryId) =>
  flow->Do.whenCommand(Record.OpenBasket({basketId, categoryId}))
let sale = (flow, saleId) =>
  flow->Do.whenCommand(Record.AnnounceSale({saleId, categoryId: "shoes"}))

describe("a flow whose automation works through a view's rows", () => {
  test("it is handed the rows the steps before left, those of its item alone", () =>
    start
    ->opens("b1", "shoes")
    ->opens("b2", "hats")
    ->opens("b3", "shoes")
    ->Do.whenCommand(CloseBasket({basketId: "b3"}))
    ->sale("s1")
    ->Price.whenReacts
    ->Price.thenIssuesCommand(ApplySalePrice({saleId: "s1", basketId: "b1"}))
  )

  test("a row sent to for one item is sent to for the next, and for none twice", () =>
    start
    ->opens("b1", "shoes")
    ->sale("s1")
    ->Price.whenReacts
    ->sale("s2")
    ->Price.whenReacts
    ->Price.thenIssuesCommand(ApplySalePrice({saleId: "s2", basketId: "b1"}))
    ->Price.whenReacts
    ->Price.thenIssuesNoCommand
  )

  JestGlobals.testPromise("without its view it fails, saying what its step takes", async () => {
    let said = switch await start->opens("b1", "shoes")->sale("s1")->PriceBlind.whenReacts {
    | _ => ""
    | exception JsExn(e) => e->JsExn.message->Option.getOr("")
    }
    JestGlobals.expect(
      said->String.includes("AutomationOverViewStep(PriceBaskets"),
    )->JestGlobals.toBe(true)
  })
})
