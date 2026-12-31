open JestGlobals

// A stored event whose details do not fit the type that reads it is refused by name,
// never filled with an invented value. The framework's own records are still healed.

// `title` was `name` when the event below was stored.
@schema
type event = ProductAdded({productId: string, title: string})

let stored = `{"TAG":"ProductAdded","productId":"p-1","name":"Lamp"}`->JSON.parseOrThrow

let meta: Message.meta = {
  service: "catalog",
  time: "2026-01-01T00:00:00Z",
  msgId: "m-1",
  correlationId: "m-1",
}

let refusal = (read: unit => 'a): option<(string, string)> =>
  switch read() {
  | _ => None
  | exception Message.UnreadableEvent({eventType, reason}) => Some((eventType, reason))
  }

describe("a stored event that does not fit", () => {
  testSync("is refused, naming the event type and the field, not the value", () => {
    let (eventType, reason) =
      refusal(() => stored->Message.decodeEventDetails(eventSchema))->Option.getOrThrow
    expect(eventType)->toBe("ProductAdded")
    expect(reason->String.includes("title"))->toBe(true)
    expect(reason->String.includes("Lamp"))->toBe(false)
  })

  testSync("is refused in its envelope", () => {
    let envelope = Message.composeEventJson'("p-1", meta, stored)
    expect(
      refusal(
        () =>
          envelope->Message.decodeEvent'(
            S.string,
            eventSchema,
            ~versions=EventVersions.none,
            ~source=EventVersions.Slices,
          ),
      )->Option.map(Pair.first),
    )->toEqual(Some("ProductAdded"))
  })

  testSync("is refused by a decision's read, and skipped by a view's", () => {
    let decoder = DcbDecode.makeDecoder(eventSchema, ~versions=EventVersions.none)
    let data = dict{"productId": JSON.String("p-1"), "name": JSON.String("Lamp")}
    expect(
      refusal(
        () =>
          decoder.read(
            ~eventType="ProductAdded",
            ~data,
            ~version=None,
            ~source=EventVersions.Slices,
          ),
      )->Option.map(Pair.first),
    )->toEqual(Some("ProductAdded"))
    expect(
      decoder.decode(~eventType="ProductAdded", ~data, ~version=None, ~source=EventVersions.Slices),
    )->toEqual(None)
  })

  testSync("is not refused for a type the reader does not consume", () => {
    let decoder = DcbDecode.makeDecoder(eventSchema, ~versions=EventVersions.none)
    expect(
      decoder.read(
        ~eventType="ProductArchived",
        ~data=Dict.make(),
        ~version=None,
        ~source=EventVersions.Slices,
      ),
    )->toEqual(None)
  })

  testSync("leaves the envelope healed: a missing meta field is filled", () => {
    let envelope = `{"id":"p-1","meta":{"service":"catalog","time":"t","msgId":"m-1"},
      "event":{"TAG":"ProductAdded","productId":"p-1","title":"Lamp"}}`->JSON.parseOrThrow
    let read =
      envelope->Message.decodeEvent'(
        S.string,
        eventSchema,
        ~versions=EventVersions.none,
        ~source=EventVersions.Slices,
      )
    expect(read.event)->toEqual(ProductAdded({productId: "p-1", title: "Lamp"}))
  })
})

module Own = {
  @schema
  type event = Registered({name: string, kind: string})
  let () = Message.healOnRead(eventSchema)
}

describe("the framework's own records", () => {
  testSync("are healed on read", () => {
    let old = `{"TAG":"Registered","name":"catalog"}`->JSON.parseOrThrow
    expect(old->Message.decodeEventDetails(Own.eventSchema))->toEqual(
      Own.Registered({name: "catalog", kind: ""}),
    )
  })
})
