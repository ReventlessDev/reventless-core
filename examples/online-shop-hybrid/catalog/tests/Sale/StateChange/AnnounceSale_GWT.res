@@reventless.gwt

let s1: SaleId.t = SaleId.makeFromString("s1")
let shoes: CategoryId.t = CategoryId.makeFromString("shoes")
let starts: Reventless.DateTime.t = "2026-12-07T09:00:00Z"
let ends: Reventless.DateTime.t = "2026-12-14T09:00:00Z"

describe("AnnounceSale StateChangeSlice", () => {
  // scenario-id: c3f7b7f9-cf76-4470-95d4-d63ee36f924d
  test("a sale is announced with its category and period", () =>
    givenEvents([])
    ->whenCmd(AnnounceSale({saleId: s1, categoryId: shoes, percentOff: 20., starts, ends}))
    ->thenEvent(SaleAnnounced({saleId: s1, categoryId: shoes, percentOff: 20., starts, ends}))
  )

  // scenario-id: c96671cd-36c3-4da1-9aff-4631ecffdd5c
  test("a sale announced again produces no events (idempotent)", () =>
    givenEvents([SaleAnnounced])
    ->whenCmd(AnnounceSale({saleId: s1, categoryId: shoes, percentOff: 20., starts, ends}))
    ->thenNoEvent
  )

  // scenario-id: 1c6e4b99-bb38-4bd8-b419-621d2c246327
  test("a sale that ends before it starts is refused", () =>
    givenEvents([])
    ->whenCmd(
      AnnounceSale({saleId: s1, categoryId: shoes, percentOff: 20., starts: ends, ends: starts}),
    )
    ->thenError(EndsBeforeItStarts)
  )
})
