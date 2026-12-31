// What the `Shop.Shelves` extension point publishes of the `Shelf` aggregate's events.

open ReventlessInfra.ExtensionPointMapping

module ExtensionPoint = DeployedShopShelves
// Written inline, so the event collector reads the delegate off this module's export;
// DeployedShopShelvesAliasMapping aliases it.
module Delegate = {
  include DeployedShop.Shelf
}
let name = "Shelves"
let moduleUrl = "@fixture/deployed-shop/src/DeployedShopShelvesMapping.res.mjs"

let mapIncomingCommand = (_id, _command, _meta) => []
let mapOutgoingEvent = Some(
  (id, DeployedShop.Shelf.Stocked({count}), _meta, _queryEngine) => [
    PublishEvent(id, DeployedShopShelves.ShelfStocked({shelfId: id, count})),
  ],
)
let publishedEvents = [{name: "ShelfStocked", fromEventTypes: ["Stocked"]}]
let acceptedCommands: array<acceptedCommand> = []
