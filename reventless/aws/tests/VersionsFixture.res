// A plugin's versions module, as `generate-plugin` writes it and a deployed function loads
// it: a slice event and an aggregate event, each with an old version 1.

module SliceV1 = {
  @schema type event = ItemAdded({name: string})
}
module Slice = {
  @schema type event = ItemAdded({title: string})
}
module AggregateV1 = {
  @schema type event = Stocked({count: string})
}
module Aggregate = {
  @schema type event = Stocked({count: int})
}

let moduleUrl = "@fixture/shop/src/PluginEventVersions.res.mjs"

let eventVersions = [
  Reventless.EventVersions.ofVersions(
    ~source=Slices,
    ~eventType="ItemAdded",
    ~current=2,
    [
      Reventless.EventVersions.direct(
        ~eventType="ItemAdded",
        ~version=1,
        ~from=SliceV1.eventSchema,
        ~to_=Slice.eventSchema,
        (SliceV1.ItemAdded({name})) => Slice.ItemAdded({title: name}),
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
        ~from=AggregateV1.eventSchema,
        ~to_=Aggregate.eventSchema,
        (AggregateV1.Stocked({count})) => Aggregate.Stocked({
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
