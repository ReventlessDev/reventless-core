// The extension point of the app DeployedHandlersTest starts functions of (see
// DeployedShop): the `Shelf` aggregate's stockings, published. A file of its own,
// since the event collector imports a module by its file.

module Id = Reventless.Id.String
let name = "Shop.Shelves"
let moduleUrl = "@fixture/deployed-shop/src/DeployedShopShelves.res.mjs"

@schema
type command = unit

@schema
type event = ShelfStocked({shelfId: string, count: int})

@schema
type directive = unit
