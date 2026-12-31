open JestGlobals

// An event's old versions bring a stored event to the current shape on read.

// The current shape: `title` was `name`, and products can be drafts.
module Current = {
  @schema
  type event =
    | ProductAdded({productId: @s.matches(DcbTag.string) string, title: string, listed: bool})
    | ProductArchived({productId: @s.matches(DcbTag.string) string, reason: string})
}

module V2 = {
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.string) string, title: string})
  let version = 2
  module Next = Current
  // Before drafts existed, every added product was listed.
  let upcast = (ProductAdded({productId, title})) => Next.ProductAdded({
    productId,
    title,
    listed: true,
  })
}

module V1 = {
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.string) string, name: string})
  let version = 1
  module Next = V2
  // `name` is now called `title`.
  let upcast = (ProductAdded({productId, name})) => Next.ProductAdded({productId, title: name})
}

let productAdded = EventVersions.make(
  ~source=Slices,
  ~eventType="ProductAdded",
  [module(V1: EventVersions.Version), module(V2: EventVersions.Version)],
)

let json = text => text->JSON.parseOrThrow

let read = (
  ~table=EventVersions.table([productAdded]),
  ~source=EventVersions.Slices,
  ~eventType,
  ~version,
  text,
) => EventVersions.read(table, ~source, ~eventType, ~version, json(text))

let lamp = `{"TAG":"ProductAdded","productId":"p1","title":"Lamp","listed":true}`

describe("an event's old versions", () => {
  testSync("bring version 1 to the current shape through both upcasts", () =>
    expect(
      read(
        ~eventType="ProductAdded",
        ~version=Some(1),
        `{"TAG":"ProductAdded","productId":"p1","name":"Lamp"}`,
      ),
    )->toEqual(Ok(json(lamp)))
  )

  testSync("treat an unstamped event as version 1", () =>
    expect(
      read(
        ~eventType="ProductAdded",
        ~version=None,
        `{"TAG":"ProductAdded","productId":"p1","name":"Lamp"}`,
      ),
    )->toEqual(Ok(json(lamp)))
  )

  testSync("bring version 2 through the second upcast only", () =>
    expect(
      read(
        ~eventType="ProductAdded",
        ~version=Some(2),
        `{"TAG":"ProductAdded","productId":"p1","title":"Lamp"}`,
      ),
    )->toEqual(Ok(json(lamp)))
  )

  testSync("return an event at the current version as it is stored", () =>
    expect(read(~eventType="ProductAdded", ~version=Some(3), lamp))->toEqual(Ok(json(lamp)))
  )

  testSync("leave a type without old versions alone", () =>
    expect(read(~eventType="ProductArchived", ~version=None, `{"TAG":"ProductArchived"}`))->toEqual(
      Ok(json(`{"TAG":"ProductArchived"}`)),
    )
  )

  testSync("refuse a version newer than the code", () =>
    expect(read(~eventType="ProductAdded", ~version=Some(4), lamp))->toEqual(
      Error(EventVersions.Newer({eventType: "ProductAdded", version: 4, current: 3})),
    )
  )

  testSync("refuse an event stamped 2 but shaped like 1, naming no value", () =>
    switch read(
      ~eventType="ProductAdded",
      ~version=Some(2),
      `{"TAG":"ProductAdded","productId":"p1","name":"Lamp"}`,
    ) {
    | Error(EventVersions.Failed({version, reason})) => {
        expect(version)->toBe(2)
        expect(reason->String.includes("Lamp"))->toBe(false)
      }
    | other => expect(other)->toEqual(Error(EventVersions.NoUpcast({eventType: "", version: 0})))
    }
  )

  testSync("give the same event every time an old one is read", () => {
    let old = `{"TAG":"ProductAdded","productId":"p1","name":"Lamp"}`
    expect(read(~eventType="ProductAdded", ~version=Some(1), old))->toEqual(
      read(~eventType="ProductAdded", ~version=Some(1), old),
    )
  })

  testSync("say the current version an event is stamped with", () =>
    expect(
      EventVersions.table([productAdded])->EventVersions.stampOf(
        ~source=Slices,
        ~eventType="ProductAdded",
      ),
    )->toEqual(Some(3))
  )
})

// Two aggregates of one plugin with an event of the same name.
module CategoryAdded = {
  @schema
  type event = Added({title: string})
}
module CategoryAddedV1 = {
  @schema
  type event = Added({name: string})
  let version = 1
  module Next = CategoryAdded
  let upcast = (Added({name})) => Next.Added({title: name})
}

describe("two aggregates with an event of the same name", () => {
  let table = EventVersions.table([
    EventVersions.make(
      ~source=Aggregate("Category"),
      ~eventType="Added",
      [module(CategoryAddedV1: EventVersions.Version)],
    ),
  ])
  testSync("upcast only the aggregate whose versions they are", () => {
    let old = `{"TAG":"Added","name":"Lamps"}`
    expect(
      read(~table, ~source=Aggregate("Category"), ~eventType="Added", ~version=Some(1), old),
    )->toEqual(Ok(json(`{"TAG":"Added","title":"Lamps"}`)))
    expect(
      read(~table, ~source=Aggregate("Product"), ~eventType="Added", ~version=None, old),
    )->toEqual(Ok(json(old)))
  })
})

// A value type's rule tightened after the old event was written.
module Counted = {
  @schema
  type event = LineAdded({quantity: @s.matches(Count.atLeast(1)) int, unit: string})
}
module CountedV1 = {
  @schema
  type event = LineAdded({quantity: @s.matches(Count.atLeast(1)) int})
  let version = 1
  module Next = Counted
  let upcast = (LineAdded({quantity})) => Next.LineAdded({quantity, unit: "piece"})
}

// An event without details gains one.
module Archived = {
  @schema
  type event = Archived({reason: string})
}
module ArchivedV1 = {
  @schema
  type event = Archived
  let version = 1
  module Next = Archived
  let upcast = (Archived) => Next.Archived({reason: "unknown"})
}

describe("an upcast", () => {
  testSync("reads an old value a rule its value type gained later would refuse", () =>
    expect(
      read(
        ~table=EventVersions.table([
          EventVersions.make(
            ~source=Slices,
            ~eventType="LineAdded",
            [module(CountedV1: EventVersions.Version)],
          ),
        ]),
        ~eventType="LineAdded",
        ~version=Some(1),
        `{"TAG":"LineAdded","quantity":0}`,
      ),
    )->toEqual(Ok(json(`{"TAG":"LineAdded","quantity":0,"unit":"piece"}`)))
  )

  testSync("leads from an event without details to one with them", () =>
    expect(
      read(
        ~table=EventVersions.table([
          EventVersions.make(
            ~source=Slices,
            ~eventType="Archived",
            [module(ArchivedV1: EventVersions.Version)],
          ),
        ]),
        ~eventType="Archived",
        ~version=Some(1),
        `"Archived"`,
      ),
    )->toEqual(Ok(json(`{"TAG":"Archived","reason":"unknown"}`)))
  )
})

// What is refused when the versions are built.
module Untagged = {
  @schema
  type event = ProductAdded({productId: string, name: string})
  let version = 1
  module Next = V2
  let upcast = (ProductAdded({productId, name})) => Next.ProductAdded({productId, title: name})
}

module OtherType = {
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.string) string, title: string})
  let version = 2
  module Next = Current
  let upcast = (ProductAdded({productId})) => Next.ProductArchived({productId, reason: "x"})
}

let refused = (f: unit => 'a): bool =>
  switch f() {
  | _ => false
  | exception EventVersions.VersionsRefused(_) => true
  }

describe("old versions", () => {
  testSync("are refused when their tag keys differ from the next one's", () =>
    expect(
      refused(
        () =>
          EventVersions.make(
            ~source=Slices,
            ~eventType="ProductAdded",
            [module(Untagged: EventVersions.Version)],
          ),
      ),
    )->toBe(true)
  )

  testSync("are refused when an upcast returns another event type", () =>
    expect(
      read(
        ~table=EventVersions.table([
          EventVersions.make(
            ~source=Slices,
            ~eventType="ProductAdded",
            [module(OtherType: EventVersions.Version)],
          ),
        ]),
        ~eventType="ProductAdded",
        ~version=Some(2),
        `{"TAG":"ProductAdded","productId":"p1","title":"Lamp"}`,
      )->Result.isError,
    )->toBe(true)
  )

  testSync("are refused as two lists for the same source and event type", () =>
    expect(refused(() => EventVersions.table([productAdded, productAdded])))->toBe(true)
  )
})

describe("a plugin's versions, registered", () => {
  afterEach(() => EventVersions.reset())

  testSync("apply to its own slices' log only, not to another plugin's event of the name", () => {
    EventVersions.register(~slicesLog="CatalogDcbEventLog", [productAdded])
    let old = json(`{"TAG":"ProductAdded","productId":"p1","name":"Lamp"}`)
    expect(
      EventVersions.current()->EventVersions.read(
        ~source=EventVersions.sourceOf("CatalogDcbEventLog"),
        ~eventType="ProductAdded",
        ~version=None,
        old,
      ),
    )->toEqual(Ok(json(lamp)))
    expect(
      EventVersions.current()->EventVersions.read(
        ~source=EventVersions.sourceOf("OrderingDcbEventLog"),
        ~eventType="ProductAdded",
        ~version=None,
        old,
      ),
    )->toEqual(Ok(old))
  })

  testSync("count a list registered again once", () => {
    EventVersions.register(~slicesLog="CatalogDcbEventLog", [productAdded])
    EventVersions.register(~slicesLog="CatalogDcbEventLog", [productAdded])
    expect(EventVersions.current()->Dict.keysToArray->Array.length)->toBe(1)
  })
})

describe("a slice's decoder", () => {
  testSync("reads an old event without details that gained one", () => {
    let decoder = DcbDecode.makeDecoder(
      Archived.eventSchema,
      ~versions=() =>
        EventVersions.table([
          EventVersions.make(
            ~source=Slices,
            ~eventType="Archived",
            [module(ArchivedV1: EventVersions.Version)],
          ),
        ]),
    )
    expect(
      decoder.read(~eventType="Archived", ~data=Dict.make(), ~version=Some(1), ~source=Slices),
    )->toEqual(Some(Archived.Archived({reason: "unknown"})))
  })
})
