// A view skips a stored event it cannot read, so one event does not block it.

open JestGlobals

@schema
type event = ProductAdded({productId: string, title: string})

module Target = {
  let name = "Products"
  type t = string
  let decode = json => json->JSON.Decode.string->Option.getOr("")
  let encode = value => JSON.String(value)
}

module Mappings = {
  module type Mapping = MapperNto1.Mapping
    with module Spec := Reventless.Projection
    and type target := Target.t
  let mappings: array<module(Mapping)> = [
    module(
      {
        let sourceName = "Catalog"
        let acceptedTags = ["ProductAdded"]
        let project = json =>
          switch (
            json->Message.decodeEvent'(
              S.string,
              eventSchema,
              ~versions=Reventless.EventVersions.none,
              ~source=Reventless.EventVersions.Slices,
            )
          ).event {
          | ProductAdded({productId, title}) => Reventless.Projection.Create(productId, title)
          }
      }
    ),
  ]
}

module Mapper = MapperNto1.Mapper(Reventless.Projection, Target, Mappings)

let envelope = event =>
  `{"id":"p-1","meta":{"service":"Catalog","time":"t","msgId":"m-1","correlationId":"m-1"},
    "event":${event}}`->JSON.parseOrThrow

describe("a view's mapping", () => {
  testSync("projects an event that fits", () =>
    expect(
      Mapper.map(
        ~sourceName=Some("Catalog"),
        envelope(`{"TAG":"ProductAdded","productId":"p-1","title":"Lamp"}`),
      )->Array.length,
    )->toBe(1)
  )

  testSync("skips one that does not, with a warning", () =>
    expect(
      Mapper.map(
        ~sourceName=Some("Catalog"),
        envelope(`{"TAG":"ProductAdded","productId":"p-1","name":"Lamp"}`),
      ),
    )->toEqual([])
  )
})
