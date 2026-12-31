// DeployedShopShelvesAliasMapping as an older reventless-ppx compiled it: the delegate
// aliased, and no `delegateModuleUrl`.

open ReventlessInfra.ExtensionPointMapping

module ExtensionPoint = DeployedShopShelves
module Delegate = DeployedShopShelf
let name = "Shelves"
let moduleUrl = "@fixture/deployed-shop/src/DeployedShopShelvesOlderMapping.res.mjs"

let mapIncomingCommand = (_id, _command, _meta) => []
let mapOutgoingEvent = Some(
  (id, DeployedShop.Shelf.Stocked({count}), _meta, _queryEngine) => [
    PublishEvent(id, DeployedShopShelves.ShelfStocked({shelfId: id, count})),
  ],
)
let publishedEvents = [{name: "ShelfStocked", fromEventTypes: ["Stocked"]}]
let acceptedCommands: array<acceptedCommand> = []
