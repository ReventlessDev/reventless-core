@@reventless.gwt

// One source: the catalog plugin's own DCB log. The rows of Products are given at
// each sweep, not projected.
include Mapping(FromCatalogDcb)

open Catalog_Examples

let s1: SaleId.t = SaleId.makeFromString("s1")
let shoes: CategoryId.t = CategoryId.makeFromString("shoes")
let hats: CategoryId.t = CategoryId.makeFromString("hats")
let starts: Reventless.DateTime.t = "2026-12-07T09:00:00Z"
let ends: Reventless.DateTime.t = "2026-12-14T09:00:00Z"
let at = instant => Reventless.DateTime.millis(instant)
let minute = 60. *. 1000.
let day = 24. *. 60. *. minute

let sale = event(SaleAnnounced({saleId: s1, categoryId: shoes, starts, ends}))

let product = (productId, categoryId, shelfStatus): Products.state => {
  productId,
  name: laptop,
  description: laptopDescription,
  price: laptopPrice,
  productImages: [],
  categoryId,
  shelfStatus,
  trail: [],
}
let products = rows => rowsOf(Products.stateSchema, rows)

describe("MarkDownCategoryForSale AutomationSlice", () => {
  // scenario-id: a1886de4-cabe-4f52-8f1a-111786bcf04e
  test("collect: an announced sale is one item, open until it ends", () =>
    givenEvent(SaleAnnounced({saleId: s1, categoryId: shoes, starts, ends}))
    ->whenCollect
    ->thenTodos([("s1", {saleId: s1, categoryId: shoes, starts, ends})])
  )

  // scenario-id: b19f95b2-97cc-4f9f-9e0e-fae7b7351428
  test("while the sale lasts, each listed product of its category gets the sale's price", () =>
    givenEvents([sale])
    ->whenSweep(
      ~now=at(starts) +. day,
      ~rows=products([
        product(p1, shoes, Listed),
        product(p2, shoes, Archived),
        product(CatalogSpec.ProductId.makeFromString("p3"), hats, Listed),
      ]),
    )
    ->thenCommands([("p1", ApplySalePrice({productId: p1, saleId: s1}))])
  )

  // scenario-id: 20be9fed-098b-42f6-9989-0c5da958d27c
  test("before the sale starts: no command", () =>
    givenEvents([sale])
    ->whenSweep(~now=at(starts) -. day, ~rows=products([product(p1, shoes, Listed)]))
    ->thenCommands([])
  )

  // scenario-id: 49f10a9d-eda0-4d8e-ba62-37501543bff6
  test("a product listed during the sale is reached at the next sweep, and only it", () =>
    givenEvents([sale])
    ->whenSweep(~now=at(starts), ~rows=products([product(p1, shoes, Listed)]))
    ->andThenSweep(
      ~now=at(starts) +. day,
      ~rows=products([product(p1, shoes, Listed), product(p2, shoes, Listed)]),
    )
    ->thenCommands([("p2", ApplySalePrice({productId: p2, saleId: s1}))])
  )

  // scenario-id: 5e1d2084-d0b9-4202-b71e-cdb32b877787
  test("the minute's tick sweeps the open sale, and makes no item of its own", () =>
    givenEvents([sale])
    ->whenTick(~at=at(starts) +. minute, ~rows=products([product(p1, shoes, Listed)]))
    ->thenCommands([("p1", ApplySalePrice({productId: p1, saleId: s1}))])
  )

  // scenario-id: 49c4a794-8f36-4865-954c-e22ed8c4fbd0
  test("once the sale has ended: no command", () =>
    givenEvents([sale])
    ->whenSweep(~now=at(starts), ~rows=[])
    ->andThenSweep(~now=at(ends), ~rows=products([product(p2, shoes, Listed)]))
    ->thenCommands([])
  )
})
