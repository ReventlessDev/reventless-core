@@reventless.gwt

open Catalog_Examples

let s1: SaleId.t = SaleId.makeFromString("s1")
let s2: SaleId.t = SaleId.makeFromString("s2")

describe("ApplySalePrice StateChangeSlice", () => {
  // scenario-id: 819562df-62b7-4c38-a818-903468529986
  test("a listed product gets the sale's price", () =>
    givenEvents([ProductAdded, SaleAnnounced({percentOff: 20.})])
    ->whenCmd(ApplySalePrice({productId: p1, saleId: s1}))
    ->thenEvent(SalePriceApplied({productId: p1, saleId: s1, percentOff: 20.}))
  )

  // scenario-id: de59d7f9-c5c8-4dab-909a-750539950a92
  test("a product already priced for the sale produces no events (idempotent)", () =>
    givenEvents([ProductAdded, SaleAnnounced({percentOff: 20.}), SalePriceApplied({saleId: s1})])
    ->whenCmd(ApplySalePrice({productId: p1, saleId: s1}))
    ->thenNoEvent
  )

  // A product is in many sales over time: an earlier one does not stand for this one.
  // scenario-id: 007aec9f-c8f1-4ef1-8dc6-ee1ab66180bb
  test("a product priced for an earlier sale is priced for this one", () =>
    givenEvents([ProductAdded, SalePriceApplied({saleId: s2}), SaleAnnounced({percentOff: 20.})])
    ->whenCmd(ApplySalePrice({productId: p1, saleId: s1}))
    ->thenEvent(SalePriceApplied({productId: p1, saleId: s1, percentOff: 20.}))
  )

  // The view the automation read may lag: the decision reads the product as it is now.
  // scenario-id: 0309e1c6-9da0-4ad4-ac5c-ab8358362629
  test("a product archived since the view was read is refused", () =>
    givenEvents([ProductAdded, ProductArchived, SaleAnnounced({percentOff: 20.})])
    ->whenCmd(ApplySalePrice({productId: p1, saleId: s1}))
    ->thenError(ProductNotListed)
  )

  // scenario-id: 27b73c2a-068d-409b-b02a-b4a7ef949437
  test("a sale never announced is refused", () =>
    givenEvents([ProductAdded])
    ->whenCmd(ApplySalePrice({productId: p1, saleId: s1}))
    ->thenError(SaleNotFound)
  )

  // scenario-id: 15823ba2-f29e-4a4d-878a-c16a296920ed
  test("a product that does not exist is refused", () =>
    givenEvents([SaleAnnounced({percentOff: 20.})])
    ->whenCmd(ApplySalePrice({productId: p1, saleId: s1}))
    ->thenError(ProductNotFound)
  )
})
