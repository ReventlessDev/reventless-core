@@reventless.automation

module CatalogDcbSource = {
  let name = "CatalogDcbEventLog"

  @schema
  type event =
    | SaleAnnounced({
        saleId: SaleId.t,
        categoryId: CategoryId.t,
        starts: Reventless.DateTime.t,
        ends: Reventless.DateTime.t,
      })
}

module FromCatalogDcb = Mapping.Make(
  CatalogDcbSource,
  MarkDownCategoryForSale,
  {
    open CatalogDcbSource
    let collect = (event, ~sourceId as _, _ctx) =>
      switch event {
      | SaleAnnounced({saleId, categoryId, starts, ends}) => [
          (
            saleId->SaleId.toString,
            ({saleId, categoryId, starts, ends}: MarkDownCategoryForSale.todoItem),
          ),
        ]
      }
    let resolve = _ => None
  },
)

// The schedule's tick makes no item: it only wakes the sweep, which works through the
// open sales.
module FromClock = Mapping.Make(
  Reventless.Clock,
  MarkDownCategoryForSale,
  {
    let collect = (_tick, ~sourceId as _, _ctx) => []
    let resolve = _ => None
  },
)

let mappings: array<module(Mapping)> = [module(FromCatalogDcb), module(FromClock)]

// The sale's item is open until the sale ends, then completed.
let openUntil = (item: MarkDownCategoryForSale.todoItem) => Some(
  Reventless.DateTime.millis(item.ends),
)

// The rows of `Products` in the sale's category: an index lookup, however large the
// catalog grows.
module Rows = Products
let rowsWhere = [
  ("categoryId", (item: MarkDownCategoryForSale.todoItem) => item.categoryId->CategoryId.toString),
]

let processRows = (_id, item: MarkDownCategoryForSale.todoItem, rows: array<Rows.state>, ~now) =>
  now < Reventless.DateTime.millis(item.starts)
    ? []
    : rows
      ->Array.filter(row => row.shelfStatus == Products.Listed)
      ->Array.map(row => (
        row.productId->CatalogSpec.ProductId.toString,
        ApplySalePrice({productId: row.productId, saleId: item.saleId}),
      ))

// A product the automation gave up on keeps its own price; the sale's item says why.
let onExhausted = (_id, _item) => None
