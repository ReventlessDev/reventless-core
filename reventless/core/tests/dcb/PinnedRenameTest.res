// A rename that pins the stored names changes nothing stored: the event, its tags and
// its partition are those of the old names, through the PPX and in a slice folder.

open JestGlobals

module Spec = PinnedListItem

let listed: Spec.event = ItemListed({itemId: "p1", title: "Lamp"})

let stored = `{"TAG":"ProductAdded","productId":"p1","name":"Lamp"}`->JSON.parseOrThrow

describe("a pinned rename", () => {
  testSync("decodes a stored event under the new names", () =>
    expect(stored->Reventless.Util_Sury.fromJson(Spec.eventSchema))->toEqual(listed)
  )

  testSync("encodes to the stored form", () =>
    expect(listed->Reventless.Util_Sury.toJson(Spec.eventSchema))->toEqual(stored)
  )

  testSync("tags the event by the stored key", () =>
    expect(Reventless.DcbTag.extractTags(Spec.eventSchema, listed))->toEqual([
      {Reventless.DcbTag.key: "productId", value: "p1"},
    ])
  )

  testSync("partitions the slice by the stored key", () => {
    let shape = Reventless.DcbTag.sliceShape({
      name: Spec.name,
      commandSchema: Spec.commandSchema->S.castToUnknown,
      consumedEventSchema: Spec.consumedEventSchema->S.castToUnknown,
      eventSchema: Spec.eventSchema->S.castToUnknown,
    })
    expect(
      Reventless.DcbScopeInference.resolvePartitions([shape]).partitionBySlice->Dict.get(Spec.name),
    )->toEqual(Some("productId"))
  })

  testSync("is read by a slice that pins the same names", () => {
    let decoder = Reventless.DcbDecode.makeDecoder(
      Spec.consumedEventSchema,
      ~versions=Reventless.EventVersions.none,
    )
    let data = dict{"productId": JSON.String("p1"), "name": JSON.String("Lamp")}
    expect(
      decoder.read(
        ~eventType="ProductAdded",
        ~data,
        ~version=None,
        ~source=Reventless.EventVersions.Slices,
      ),
    )->toEqual(Some(Spec.ItemListed({itemId: "p1", title: "Lamp"})))
  })
})
