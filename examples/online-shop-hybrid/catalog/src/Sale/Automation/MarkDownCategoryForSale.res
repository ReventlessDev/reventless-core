// MarkDownCategoryForSale AutomationSlice.
// While a sale lasts, every listed product of its category gets the sale's price.
// One item per sale, open until the sale ends; each sweep reads the category's rows
// of `Products` and sends `ApplySalePrice` to each listed product not priced yet, so
// a product listed during the sale is reached too. A tick every minute sweeps it
// sooner than the plugin's heartbeat would.

@@reventless.spec

@schema
type todoItem = {
  saleId: SaleId.t,
  categoryId: CategoryId.t,
  starts: Reventless.DateTime.t,
  ends: Reventless.DateTime.t,
}

@schema
type command = ApplySalePrice({productId: CatalogSpec.ProductId.t, saleId: SaleId.t})

let maxRetries = 3
let targetName = "ApplySalePrice"
let schedule = Some(Reventless.Schedule.Every(Minutes(1)))
