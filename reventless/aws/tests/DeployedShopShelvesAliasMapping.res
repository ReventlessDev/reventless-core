// DeployedShopShelvesMapping with its delegate aliased, as an app writes it. The alias
// compiles to an empty export; `delegateModuleUrl` is the line the PPX adds to an
// `*_ExtensionPointMapping.res` file, written here by hand since these tests run no
// reventless-ppx.

open ReventlessInfra.ExtensionPointMapping

module ExtensionPoint = DeployedShopShelves
module Delegate = DeployedShopShelf
let name = "Shelves"
let moduleUrl = "@fixture/deployed-shop/src/DeployedShopShelvesAliasMapping.res.mjs"

let mapIncomingCommand = (_id, _command, _meta) => []
let mapOutgoingEvent = Some(
  (id, DeployedShop.Shelf.Stocked({count}), _meta, _queryEngine) => [
    PublishEvent(id, DeployedShopShelves.ShelfStocked({shelfId: id, count})),
  ],
)
let publishedEvents = [{name: "ShelfStocked", fromEventTypes: ["Stocked"]}]
let acceptedCommands: array<acceptedCommand> = []
let delegateModuleUrl = Delegate.moduleUrl
