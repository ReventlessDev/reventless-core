// The app DeployedHandlersTest starts deployed functions of: one plugin, `Shop`, whose
// slices share the log `ShopDcbEventLog`, with the aggregate `Shelf`. Each module is a
// component as a function loads it, by `<file>#<module>`. Hand-written, so each spec
// declares the members the PPX would otherwise inject. The old versions of its events
// are in DeployedShopVersions.

let fileUrl = "@fixture/deployed-shop/src/DeployedShop.res.mjs"

// The slices' event: version 1 had `name` and no `copies`.
module Item = {
  @schema
  type event =
    ItemAdded({itemId: @s.matches(Reventless.DcbTag.string) string, title: string, copies: int})
}

// ── The aggregate ───────────────────────────────────────────────────────────

// Version 1 of `Stocked` held its count as a string.
module Shelf = {
  module Id = Reventless.Id.String

  @schema
  type command = Stock({count: int})

  @schema
  type event = Stocked({count: int})

  @schema
  type error = Full

  let name = "Shelf"
  let moduleUrl = `${fileUrl}#Shelf`
  type role = Reventless.Role.name
  let authorizationOf = (_: string): Reventless.Authorization.rule<role> => AllowAnonymous
  type lifecycleState = unit
  let commandTransition = (_: command): Reventless.Transition.t<lifecycleState> => Unrestricted
}

// What is on the shelf: each `Stocked` adds its count.
module ShelfDecision = {
  type state = int
  let initialState = 0
  let evolve = (total, Shelf.Stocked({count})) => total + count
  let decide = (total, Shelf.Stock({count})): result<array<Shelf.event>, Shelf.error> =>
    total + count > 100 ? Error(Shelf.Full) : Ok([Shelf.Stocked({count: total + count})])
  let moduleUrl = `${fileUrl}#ShelfDecision`
}

// ── A command slice ─────────────────────────────────────────────────────────

module AddItem = {
  let name = "AddItem"
  let moduleUrl = `${fileUrl}#AddItem`

  type event = Item.event
  let eventSchema = Item.eventSchema
  type consumedEvent = Item.event
  let consumedEventSchema = Item.eventSchema

  @schema
  type command = AddItem({itemId: @s.matches(Reventless.DcbTag.string) string, title: string})

  @schema
  type error = TooMany

  type role = Reventless.Role.name
  let authorizationOf = (_: string): Reventless.Authorization.rule<role> => AllowAnonymous
  type lifecycleState = unit
  let commandTransition = (_: command): Reventless.Transition.t<lifecycleState> => Unrestricted
  let traits: array<Reventless.Trait.t> = []
  let readConsistency = Reventless.ReadConsistency.EscalateOnRetry
}

// Each copy of an item is counted on: the new event says how many there are now.
module AddItemDecision = {
  type state = int
  let initialState = 0
  let moduleUrl = `${fileUrl}#AddItemDecision`
  let evolve = (_: state, Item.ItemAdded({copies})) => copies
  let decide = (copies, command: AddItem.command): result<array<Item.event>, AddItem.error> =>
    switch command {
    | AddItem(_) if copies >= 9 => Error(TooMany)
    | AddItem({itemId, title}) => Ok([Item.ItemAdded({itemId, title, copies: copies + 1})])
    }
}

// ── A view ──────────────────────────────────────────────────────────────────

module Items = {
  let name = "Items"
  type consumedEvent = Item.event
  let consumedEventSchema = Item.eventSchema

  @schema
  type state = {itemId: string, title: string, copies: int}

  let subIdConfig: option<Reventless.ReadModel.subIdConfig<state>> = None
}

module ItemsProjection = {
  open Reventless.Projection

  let project = ({event}: Reventless.StateViewSlice.consumed<Item.event>) =>
    switch event {
    | ItemAdded({itemId, title, copies}) => [Set(itemId, ({itemId, title, copies}: Items.state))]
    }
}

// ── A read model of the aggregate ───────────────────────────────────────────

module Shelves = {
  let name = "Shelves"
  module Id = Reventless.Id.String

  @schema
  type state = {count: int}

  let config = Reventless.ReadModel.config()
  let subIdConfig: option<Reventless.ReadModel.subIdConfig<state>> = None
}

module ShelvesProjections = {
  open Reventless.Projection

  module ShelfSource = {
    module Id = Reventless.Id.String
    let name = Shelf.name
    type event = Shelf.event
    let eventSchema = Shelf.eventSchema
  }

  module FromShelf = Mapping.Make(
    ShelfSource,
    Shelves,
    {
      let project = ({event, id, _}: Reventless.Message.event'<_, Shelf.event>) =>
        switch event {
        | Shelf.Stocked({count}) => Set(id, ({count: count}: Shelves.state))
        }
    },
  )

  module M = Mappings.Make(Shelves)
  module type Mapping = M.Mapping
  let mappings: array<module(Mapping)> = [module(FromShelf)]
  let moduleUrl = `${fileUrl}#ShelvesProjections`
}

// ── An automation ───────────────────────────────────────────────────────────

// Each item added is stocked on the shelf of its id, as many as there are copies.
module Restock = {
  let name = "Restock"
  let moduleUrl = `${fileUrl}#Restock`

  @schema
  type todoItem = {itemId: string, copies: int}

  type command = Shelf.command
  let commandSchema = Shelf.commandSchema

  let maxRetries = 3
  let targetName = Shelf.name
  let schedule: option<Reventless.Schedule.time> = None
  type role = Reventless.Role.name
  let authorizationOf = (_: string): Reventless.Authorization.rule<role> => AllowAnonymous
  type lifecycleState = unit
  let commandTransition = (_: command): Reventless.Transition.t<lifecycleState> => Unrestricted
  let traits: array<Reventless.Trait.t> = []
}

module RestockAutomation = {
  open Reventless.AutomationSlice

  module ShopDcbSource = {
    module Id = Reventless.Id.String
    let name = "ShopDcbEventLog"
    type event = Item.event
    let eventSchema = Item.eventSchema
  }

  module FromShopDcb = Mapping.Make(
    ShopDcbSource,
    Restock,
    {
      let collect = (Item.ItemAdded({itemId, copies}), ~sourceId as _, _) => [
        (itemId, ({itemId, copies}: Restock.todoItem)),
      ]
      let resolve = _ => None
      let reschedule = _ => []
    },
  )

  module M = Mappings.Make(Restock)
  module type Mapping = M.Mapping
  let mappings: array<module(Mapping)> = [module(FromShopDcb)]

  let process = (_id, item: Restock.todoItem, ~now as _) => Some((
    item.itemId,
    Shelf.Stock({count: item.copies}),
  ))
  let onExhausted = (_id, _item, ~lastError as _) => None
  let openUntil = _ => None
  let worksThrough = None
  let moduleUrl = `${fileUrl}#RestockAutomation`
}

// ── An outbound translation ─────────────────────────────────────────────────

// Each item added is announced to a service outside: what it was sent is kept here.
module Announce = {
  let name = "Announce"
  let moduleUrl = `${fileUrl}#Announce`

  type consumedEvent = Item.event
  let consumedEventSchema = Item.eventSchema

  @schema
  type outboundItem = {itemId: string, title: string}

  @schema
  type inboundCommand = unit

  let maxRetries = 3
  let targetName = None
  let sourceNames: array<string> = []
  let externalSystem = Some("Newsletter")
  let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []
  let traits: array<Reventless.Trait.t> = []
}

module AnnounceTranslation = {
  let announced: array<Announce.outboundItem> = []

  let collect = (Item.ItemAdded({itemId, title}), ~sourceId as _) => [
    (itemId, ({itemId, title}: Announce.outboundItem)),
  ]
  let translate = async (_id, item, ~capabilities as _) => {
    announced->Array.push(item)
    Ok(None)
  }
  let onExhausted = (_id, _item, ~lastError as _) => None
  let moduleUrl = `${fileUrl}#AnnounceTranslation`
}

// ── An event mapper ─────────────────────────────────────────────────────────

// A shelf's stock is sent back to it as a command, so the test sees what was read.
module ShelfMappings = {
  module Echo = {
    module Source = Shelf
    module Target = Shelf
    let map = (id, Shelf.Stocked({count}), _) => [
      Reventless.EventMapping.Publish(id, Shelf.Stock({count: count})),
    ]
  }

  module M = Reventless.EventMapping.Mappings.Make(Shelf)
  module type Mapping = M.Mapping
  let mappings: array<module(Mapping)> = [module(Echo)]
  let moduleUrl = `${fileUrl}#ShelfMappings`
}

// ── A side effect ───────────────────────────────────────────────────────────

// Each stocking is counted out loud: what it heard is kept here.
module ShelfCounter = {
  let name = "ShelfCounter"
  let moduleUrl = `${fileUrl}#ShelfCounter`
  module Source = {
    let name = Shelf.name
    module Id = Shelf.Id
    type event = Shelf.event
    let eventSchema = Shelf.eventSchema
  }

  let heard: array<int> = []
  let execute = async (_id, _meta, Shelf.Stocked({count}), _queryEngine) => heard->Array.push(count)
}

// The plugin's definition, as its event collector's archive carries it.
let pluginDefinition: Reventless.Plugin.pluginDefinition = {
  id: "Shop@1.0.0",
  name: "Shop",
  version: "1.0.0",
  extensionPoints: [],
  extensions: [],
  eventCollector: "arn:aws:sqs:eu-west-1:1:ShopPluginEventColl",
  extensionProtocols: [],
  apiSchemaFragment: None,
  apiTarget: "Domain",
  structure: None,
  kind: Domain,
}

let pluginDefinitionJson =
  pluginDefinition->Reventless.Util_Sury.toJsonString(Reventless.Plugin.pluginDefinitionSchema)
