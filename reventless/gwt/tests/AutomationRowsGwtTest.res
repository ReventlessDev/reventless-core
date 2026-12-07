// An automation that works through a view's rows, tested with fixed rows: while a sale
// lasts, every open basket in its category gets the sale's price. A scenario gives the
// view's rows at a sweep; it does not project them.

module PriceBaskets = {
  let name = "PriceBaskets"
  let moduleUrl = ""

  @schema
  type todoItem = {saleId: string, categoryId: string, starts: float, ends: float}

  @schema
  type command = ApplySalePrice({saleId: string, basketId: string})

  let maxRetries = 3
  let targetName = "Basket"
  let schedule = None
}

module OpenBaskets = {
  @schema
  type state = {basketId: string, categoryId: string, checkedOut: bool}
}

let hour = 60. *. 60. *. 1000.
let t0 = Date.fromString("2026-12-07T09:00:00Z")->Date.getTime

module PriceBaskets_Automation = {
  module M = Reventless.AutomationSlice.Mappings.Make(PriceBaskets)
  module type Mapping = M.Mapping
  let moduleUrl = ""

  module Sales = {
    module Id = Reventless.Id.String
    let name = "Sales"
    @schema
    type event = SaleAnnounced({saleId: string, categoryId: string, starts: float, ends: float})
  }

  module FromSales = Reventless.AutomationSlice.Mapping.Make(
    Sales,
    PriceBaskets,
    {
      let collect = (event, ~sourceId as _, _ctx) =>
        switch event {
        | Sales.SaleAnnounced({saleId, categoryId, starts, ends}) => [
            (saleId, ({saleId, categoryId, starts, ends}: PriceBaskets.todoItem)),
          ]
        }
      let resolve = _ => None
      let reschedule = _ => []
    },
  )

  let mappings: array<module(Mapping)> = [module(FromSales)]

  let process = (_, _, ~now as _) => None
  let openUntil = (item: PriceBaskets.todoItem) => Some(item.ends)
  let processRows = (_id, item: PriceBaskets.todoItem, rows: array<OpenBaskets.state>, ~now) =>
    now < item.starts
      ? []
      : rows
        ->Array.filter(r => !r.checkedOut)
        ->Array.map(r => (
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

open PriceBaskets
open PriceBaskets_Automation
include Automation_GWT.FromSlice(PriceBaskets, PriceBaskets_Automation)
module S = Mapping(FromSales)

let sale = S.event(
  SaleAnnounced({saleId: "s1", categoryId: "shoes", starts: t0, ends: t0 +. 2. *. hour}),
)
let baskets = rows =>
  rowsOf(
    OpenBaskets.stateSchema,
    rows->Array.map(((basketId, categoryId, checkedOut)): OpenBaskets.state => {
      basketId,
      categoryId,
      checkedOut,
    }),
  )

describe("an automation that works through a view's rows", () => {
  test("each open basket in the sale's category gets the sale's price", () =>
    givenEvents([sale])
    ->whenSweep(
      ~now=t0,
      ~rows=baskets([("b1", "shoes", false), ("b2", "hats", false), ("b3", "shoes", true)]),
    )
    ->thenCommands([("b1", ApplySalePrice({saleId: "s1", basketId: "b1"}))])
  )

  test("before the sale starts: no command", () =>
    givenEvents([sale])
    ->whenSweep(~now=t0 -. hour, ~rows=baskets([("b1", "shoes", false)]))
    ->thenCommands([])
  )

  test("a later sweep sends only to baskets that came into the view", () =>
    givenEvents([sale])
    ->whenSweep(~now=t0, ~rows=baskets([("b1", "shoes", false)]))
    ->andThenSweep(~now=t0 +. hour, ~rows=baskets([("b1", "shoes", false), ("b4", "shoes", false)]))
    ->thenCommands([("b4", ApplySalePrice({saleId: "s1", basketId: "b4"}))])
  )

  test("once the sale has ended: no command", () =>
    givenEvents([sale])
    ->whenSweep(~now=t0, ~rows=[])
    ->andThenSweep(~now=t0 +. 2. *. hour, ~rows=baskets([("b5", "shoes", false)]))
    ->thenCommands([])
  )
})
