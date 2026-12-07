// ApplySalePrice StateChangeSlice.
// Sent by `MarkDownCategoryForSale` for each listed product of a sale's category.
// The view the automation reads may lag; this decision reads the product's own
// events and the sale's, current when it decides, and records the sale price only
// for a product still listed and not yet priced for it. A product keeps the category
// it was added in, so the view's category is the product's own.

@@reventless.spec

@schema
type consumedEvent =
  | ProductAdded
  | ProductArchived
  | ProductUnarchived
  | ProductDiscontinued
  | SaleAnnounced({percentOff: Reventless.Percent.t})
  | SalePriceApplied({saleId: SaleId.t})

@schema
type command =
  | @authorize(AllowRoles([Admin]))
  ApplySalePrice({
      productId: CatalogSpec.ProductId.t,
      saleId: SaleId.t,
    })

@schema
type error =
  | ProductNotFound
  | SaleNotFound
  | ProductNotListed

@schema
type event =
  | SalePriceApplied({
      productId: CatalogSpec.ProductId.t,
      saleId: SaleId.t,
      percentOff: Reventless.Percent.t,
    })
