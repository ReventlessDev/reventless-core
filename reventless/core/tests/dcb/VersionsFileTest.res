// A versions file, through the PPX in a slice folder: each version is given its `Next`
// and its number, and the file lists the event type's versions with a typed way from
// each to the current shape.

open JestGlobals

let table = Reventless.EventVersions.table(VersionedListing_Versions.versions)

let read = (~version, text) =>
  table->Reventless.EventVersions.read(
    ~source=Slices,
    ~eventType="ProductListed",
    ~version,
    text->JSON.parseOrThrow,
  )

let listed =
  `{"TAG":"ProductListed","productId":"p1","title":"Lamp","listed":true}`->JSON.parseOrThrow

describe("a versions file", () => {
  testSync("numbers its versions and puts the event at version 3", () => {
    expect(VersionedListing_Versions.ProductListed.V1.version)->toBe(1)
    expect(VersionedListing_Versions.ProductListed.V2.version)->toBe(2)
    expect(
      table->Reventless.EventVersions.stampOf(~source=Slices, ~eventType="ProductListed"),
    )->toEqual(Some(3))
  })

  testSync("brings version 1 to the current shape", () =>
    expect(
      read(~version=Some(1), `{"TAG":"ProductListed","productId":"p1","name":"Lamp"}`),
    )->toEqual(Ok(listed))
  )

  testSync("brings version 2 to the current shape", () =>
    expect(
      read(~version=Some(2), `{"TAG":"ProductListed","productId":"p1","title":"Lamp"}`),
    )->toEqual(Ok(listed))
  )

  testSync("tags the old shapes as the spec is tagged, in a slice folder", () =>
    expect(
      VersionedListing_Versions.ProductListed.V1.eventSchema
      ->S.castToUnknown
      ->Reventless.DcbTag.extractTagKeysByEventType
      ->Dict.get("ProductListed"),
    )->toEqual(Some(["productId"]))
  )
})
