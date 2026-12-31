// A local store keeps the shapes its logs were last started with, and a start whose
// code cannot read them is refused and names the reset.

open JestGlobals

module V1 = {
  @schema
  type event =
    ProductAdded({productId: @s.matches(Reventless.DcbTag.partition) string, name: string})
}

module WithNote = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(Reventless.DcbTag.partition) string,
        name: string,
        note?: string,
      })
}

module Listed = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(Reventless.DcbTag.partition) string,
        name: string,
        listed: bool,
      })
}

let recordOf = (eventSchema: S.t<'e>) =>
  Reventless.EventShapes.ofPlugin(
    ~slices=[
      {
        name: "AddProduct",
        commandSchema: S.literal("Add")->S.castToUnknown,
        consumedEventSchema: S.literal("Nothing")->S.castToUnknown,
        eventSchema: eventSchema->S.castToUnknown,
      },
    ],
    ~aggregates=[],
  )

let refusalOf = (f: unit => unit): option<Reventless.StartRefusal.t> =>
  switch f() {
  | () => None
  | exception JsExn(e) => Reventless.StartRefusal.ofError(e)
  }

describe("a local store's event shapes", () => {
  testSync("are recorded at the first start", () => {
    let db = SqliteDriver.openDb(~path=":memory:")
    LocalEventShapes.check(db, ~plugin="Catalog", recordOf(V1.eventSchema))
    expect(LocalEventShapes.logged(db, ~plugin="Catalog")->Option.isSome)->toBe(true)
  })

  testSync("let a start with a new optional field through, and keep it", () => {
    let db = SqliteDriver.openDb(~path=":memory:")
    LocalEventShapes.check(db, ~plugin="Catalog", recordOf(V1.eventSchema))
    expect(
      refusalOf(
        () => LocalEventShapes.check(db, ~plugin="Catalog", recordOf(WithNote.eventSchema)),
      ),
    )->toEqual(None)
    expect(
      LocalEventShapes.logged(db, ~plugin="Catalog")->Option.map(Reventless.EventShapes.print),
    )->toEqual(Some(recordOf(WithNote.eventSchema)->Reventless.EventShapes.print))
  })

  testSync("refuse a start that changed a version in place, naming the reset", () => {
    let db = SqliteDriver.openDb(~path=":memory:")
    LocalEventShapes.check(db, ~plugin="Catalog", recordOf(V1.eventSchema))
    let refusal = refusalOf(
      () => LocalEventShapes.check(db, ~plugin="Catalog", recordOf(Listed.eventSchema)),
    )
    let message = refusal->Option.mapOr("", Reventless.StartRefusal.message)
    expect(message->String.includes("ProductAdded"))->toBe(true)
    expect(message->String.includes("listed added as required"))->toBe(true)
    expect(message->String.includes("seed:reset"))->toBe(true)
    // Nothing is reset by itself: the record is what it was.
    expect(
      LocalEventShapes.logged(db, ~plugin="Catalog")->Option.map(Reventless.EventShapes.print),
    )->toEqual(Some(recordOf(V1.eventSchema)->Reventless.EventShapes.print))
  })
})
