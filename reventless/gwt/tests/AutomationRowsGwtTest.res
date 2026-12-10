// An automation that works through a view's rows: while a sale lasts, every open basket in
// its category gets the sale's price. A scenario gives the events, and the view's own
// projection builds the rows a sweep is handed.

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

  module Id = Reventless.Id.StringPure

  @schema
  type consumedEvent =
    | BasketOpened({basketId: string, categoryId: string})
    | BasketCheckedOut({basketId: string})
    | BasketAbandoned({basketId: string})
}

module OpenBaskets_Projection = {
  let project = ({event}: Reventless.StateViewSlice.consumed<OpenBaskets.consumedEvent>) =>
    switch event {
    | BasketOpened({basketId, categoryId}) => [
        Reventless.Projection.Set(
          basketId,
          ({basketId, categoryId, checkedOut: false}: OpenBaskets.state),
        ),
      ]
    | BasketCheckedOut({basketId}) => [
        Update(basketId, (row: OpenBaskets.state) => {...row, checkedOut: true}),
      ]
    | BasketAbandoned({basketId}) => [Delete(basketId)]
    }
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
    // A basket opened is on the same log: the mapping takes it and makes no item, and the
    // view reads it too.
    @schema
    type event =
      | SaleAnnounced({saleId: string, categoryId: string, starts: float, ends: float})
      | BasketOpened({basketId: string, categoryId: string})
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
        | BasketOpened(_) => []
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
include Mapping(FromSales)
include View(OpenBaskets, OpenBaskets_Projection)
// The same slice tested without its view: its sweep says what is missing.
module WithoutView = Automation_GWT.FromSlice(PriceBaskets, PriceBaskets_Automation)

let sale: Sales.event = SaleAnnounced({
  saleId: "s1",
  categoryId: "shoes",
  starts: t0,
  ends: t0 +. 2. *. hour,
})
let opened = (basketId, categoryId): OpenBaskets.consumedEvent => BasketOpened({
  basketId,
  categoryId,
})

describe("an automation that works through a view's rows", () => {
  test("each open basket in the sale's category gets the sale's price", () =>
    givenEvents([sale])
    ->givenViewEvents([
      opened("b1", "shoes"),
      opened("b2", "hats"),
      opened("b3", "shoes"),
      BasketCheckedOut({basketId: "b3"}),
    ])
    ->whenSweep(~now=t0)
    ->thenCommands([("b1", ApplySalePrice({saleId: "s1", basketId: "b1"}))])
  )

  test("a basket the view no longer holds is not sent anything", () =>
    givenEvents([sale])
    ->givenViewEvents([
      opened("b1", "shoes"),
      opened("b2", "shoes"),
      BasketAbandoned({basketId: "b1"}),
    ])
    ->whenSweep(~now=t0)
    ->thenCommands([("b2", ApplySalePrice({saleId: "s1", basketId: "b2"}))])
  )

  test("an event the log's mapping takes builds the view too, given once", () =>
    givenEvents([BasketOpened({basketId: "b1", categoryId: "shoes"}), sale])
    ->whenSweep(~now=t0)
    ->thenCommands([("b1", ApplySalePrice({saleId: "s1", basketId: "b1"}))])
  )

  test("a view's event at its own time", () =>
    givenEvents([sale])
    ->givenViewEventsAt([(opened("b1", "shoes"), t0 -. hour)])
    ->whenSweep(~now=t0)
    ->thenCommands([("b1", ApplySalePrice({saleId: "s1", basketId: "b1"}))])
  )

  test("before the sale starts: no command", () =>
    givenEvents([sale])
    ->givenViewEvents([opened("b1", "shoes")])
    ->whenSweep(~now=t0 -. hour)
    ->thenCommands([])
  )

  test("a later sweep sends only to baskets opened since", () =>
    givenEvents([sale])
    ->givenViewEvents([opened("b1", "shoes")])
    ->whenSweep(~now=t0)
    ->andThenViewEvents([opened("b4", "shoes")])
    ->andThenSweep(~now=t0 +. hour)
    ->thenCommands([("b4", ApplySalePrice({saleId: "s1", basketId: "b4"}))])
  )

  test("a sale announced after the first sweep is swept at the next", () =>
    givenEvents([])
    ->givenViewEvents([opened("b1", "shoes")])
    ->whenSweep(~now=t0)
    ->andThenEvents([sale])
    ->andThenSweep(~now=t0 +. hour)
    ->thenCommands([("b1", ApplySalePrice({saleId: "s1", basketId: "b1"}))])
  )

  test("once the sale has ended: no command", () =>
    givenEvents([sale])
    ->whenSweep(~now=t0)
    ->andThenViewEvents([opened("b5", "shoes")])
    ->andThenSweep(~now=t0 +. 2. *. hour)
    ->thenCommands([])
  )

  test("a scenario that does not include the view says to", () =>
    switch WithoutView.givenEvents([])->WithoutView.whenSweep(~now=t0) {
    | exception JsExn(e) =>
      e->JsExn.message->Option.getOr("")->String.includes("include View(")
        ? Outcome.pass
        : Outcome.fail(Throw({error: e->JsExn.message->Option.getOr(""), stack: ""}))
    | _ => Outcome.fail(Throw({error: "the sweep ran without the view", stack: ""}))
    }
  )
})
