// The versions module of the app DeployedHandlersTest starts functions of, as
// `generate-plugin` writes it: the slices' `ItemAdded` and the aggregate `Shelf`'s
// `Stocked`, each with an old version 1.

module ItemAddedV1 = {
  @schema
  type event = ItemAdded({itemId: @s.matches(Reventless.DcbTag.string) string, name: string})
}

module StockedV1 = {
  @schema
  type event = Stocked({count: string})
}

let moduleUrl = "@fixture/deployed-shop/src/PluginEventVersions.res.mjs"

let eventVersions = [
  Reventless.EventVersions.ofVersions(
    ~source=Slices,
    ~eventType="ItemAdded",
    ~current=2,
    [
      Reventless.EventVersions.direct(
        ~eventType="ItemAdded",
        ~version=1,
        ~from=ItemAddedV1.eventSchema,
        ~to_=DeployedShop.Item.eventSchema,
        (ItemAddedV1.ItemAdded({itemId, name})) => DeployedShop.Item.ItemAdded({
          itemId,
          title: name,
          copies: 1,
        }),
      ),
    ],
  ),
  Reventless.EventVersions.ofVersions(
    ~source=Aggregate("Shelf"),
    ~eventType="Stocked",
    ~current=2,
    [
      Reventless.EventVersions.direct(
        ~eventType="Stocked",
        ~version=1,
        ~from=StockedV1.eventSchema,
        ~to_=DeployedShop.Shelf.eventSchema,
        (StockedV1.Stocked({count})) => DeployedShop.Shelf.Stocked({
          count: count->Int.fromString->Option.getOr(0),
        }),
      ),
    ],
  ),
]

let () = Reventless.EventVersions.register(
  ~slicesLog="ShopDcbEventLog",
  ~aggregates=["Shelf"],
  ~moduleUrl,
  eventVersions,
)
