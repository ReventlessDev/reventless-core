// AnnounceSale StateChangeSlice.
// A sale takes a share off every listed product of one category while its period
// lasts. Announcing it records the period; the automation `MarkDownCategoryForSale`
// works through the category's products while it lasts.

@@reventless.spec

@schema
type consumedEvent = SaleAnnounced

@schema
type command =
  | @authorize(AllowRoles([Admin, Merchandiser]))
  AnnounceSale({
      saleId: SaleId.t,
      categoryId: CategoryId.t,
      percentOff: Reventless.Percent.t,
      starts: Reventless.DateTime.t,
      ends: Reventless.DateTime.t,
    })

@schema
type error = EndsBeforeItStarts

// Decided per sale: the category is what the sale is about, not where it is kept.
@schema
type event =
  | SaleAnnounced({
      @partitionTag saleId: SaleId.t,
      categoryId: CategoryId.t,
      percentOff: Reventless.Percent.t,
      starts: Reventless.DateTime.t,
      ends: Reventless.DateTime.t,
    })
