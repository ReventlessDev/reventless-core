@@reventless.gwt

// One source: the catalog plugin's own DCB log. The rows of Products are built from the
// products' events by the view's own projection, as the log builds them at run time.
include Mapping(FromCatalogDcb)
include View(Products, Products_Projection)

open Catalog_Examples

let s1: SaleId.t = SaleId.makeFromString("s1")
let p3: CatalogSpec.ProductId.t = CatalogSpec.ProductId.makeFromString("p3")
let shoes: CategoryId.t = CategoryId.makeFromString("shoes")
let hats: CategoryId.t = CategoryId.makeFromString("hats")
let starts: Reventless.DateTime.t = "2026-12-07T09:00:00Z"
let ends: Reventless.DateTime.t = "2026-12-14T09:00:00Z"
let at = instant => Reventless.DateTime.millis(instant)
let minute = 60. *. 1000.
let day = 24. *. 60. *. minute

let sale: CatalogDcbSource.event = SaleAnnounced({saleId: s1, categoryId: shoes, starts, ends})

/** A product added to a category, listed from then on. */
let added = (productId, categoryId): Products.consumedEvent => ProductAdded({
  productId,
  name: laptop,
  description: laptopDescription,
  price: laptopPrice,
  categoryId,
})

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
    ->givenViewEvents([
      added(p1, shoes),
      added(p2, shoes),
      ProductArchived({productId: p2}),
      added(p3, hats),
    ])
    ->whenSweep(~now=at(starts) +. day)
    ->thenCommands([("p1", ApplySalePrice({productId: p1, saleId: s1}))])
  )

  // scenario-id: 20be9fed-098b-42f6-9989-0c5da958d27c
  test("before the sale starts: no command", () =>
    givenEvents([sale])
    ->givenViewEvents([added(p1, shoes)])
    ->whenSweep(~now=at(starts) -. day)
    ->thenCommands([])
  )

  // scenario-id: 49f10a9d-eda0-4d8e-ba62-37501543bff6
  test("a product listed during the sale is reached at the next sweep, and only it", () =>
    givenEvents([sale])
    ->givenViewEvents([added(p1, shoes)])
    ->whenSweep(~now=at(starts))
    ->andThenViewEvents([added(p2, shoes)])
    ->andThenSweep(~now=at(starts) +. day)
    ->thenCommands([("p2", ApplySalePrice({productId: p2, saleId: s1}))])
  )

  // scenario-id: 5e1d2084-d0b9-4202-b71e-cdb32b877787
  test("the minute's tick sweeps the open sale, and makes no item of its own", () =>
    givenEvents([sale])
    ->givenViewEvents([added(p1, shoes)])
    ->whenTick(~at=at(starts) +. minute)
    ->thenCommands([("p1", ApplySalePrice({productId: p1, saleId: s1}))])
  )

  // scenario-id: 49c4a794-8f36-4865-954c-e22ed8c4fbd0
  test("once the sale has ended: no command", () =>
    givenEvents([sale])
    ->whenSweep(~now=at(starts))
    ->andThenViewEvents([added(p2, shoes)])
    ->andThenSweep(~now=at(ends))
    ->thenCommands([])
  )
})
