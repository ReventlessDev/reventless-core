// Every reader of a recorded event brings an old version to the current shape, and
// refuses one newer than the code: a decision with the cause VERSION, a view by
// failing the delivery so it is tried again.

open JestGlobals

let versions = () => Reventless.EventVersions.table(VersionedListing_Versions.versions)

let oldData = dict{"productId": JSON.String("p1"), "name": JSON.String("Lamp")}

describe("a slice's decoder", () => {
  let decoder = Reventless.DcbDecode.makeDecoder(VersionedListing.consumedEventSchema, ~versions)

  testSync("reads a stored version 1 in the current shape", () =>
    expect(
      decoder.read(~eventType="ProductListed", ~data=oldData, ~version=Some(1), ~source=Slices),
    )->toEqual(Some(VersionedListing.ProductListed({productId: "p1", title: "Lamp", listed: true})))
  )

  testSync("refuses a version newer than the code, in a decision and in a view alike", () => {
    let newer = read =>
      switch read() {
      | _ => false
      | exception Message.NewerEvent({version: 4, current: 3}) => true
      }
    expect(
      newer(
        () =>
          decoder.read(~eventType="ProductListed", ~data=oldData, ~version=Some(4), ~source=Slices),
      ),
    )->toBe(true)
    expect(
      newer(
        () =>
          decoder.decode(
            ~eventType="ProductListed",
            ~data=oldData,
            ~version=Some(4),
            ~source=Slices,
          ),
      ),
    )->toBe(true)
  })

  testSync("lets a view skip an old event its versions file does not describe", () =>
    expect(
      decoder.decode(
        ~eventType="ProductListed",
        ~data=dict{"productId": JSON.String("p1")},
        ~version=Some(1),
        ~source=Slices,
      ),
    )->toEqual(None)
  )
})

describe("an envelope of a stored event", () => {
  let envelope = version => JSON.Object(
    dict{
      "id": JSON.String("p1"),
      "meta": JSON.Object(
        dict{
          "service": JSON.String("ListProduct"),
          "time": JSON.String("t"),
          "msgId": JSON.String("m"),
          "correlationId": JSON.String("m"),
          "schemaVersion": JSON.Number(version),
        },
      ),
      "event": JSON.Object(
        oldData
        ->Dict.copy
        ->(
          d => {
            d->Dict.set("TAG", JSON.String("ProductListed"))
            d
          }
        ),
      ),
    },
  )

  testSync("is read through the versions its meta names", () =>
    expect(
      (
        envelope(1.0)->Message.decodeEvent'(
          S.string,
          VersionedListing.eventSchema,
          ~versions,
          ~source=Slices,
        )
      ).event,
    )->toEqual(VersionedListing.ProductListed({productId: "p1", title: "Lamp", listed: true}))
  )
})

describe("a slice's append", () => {
  let mock = DcbFixtures.makeMockStorage()
  module Ops = DcbEventLog_Operations.Make({
    let name = "CatalogDcbEventLog"
    let serviceName = "CatalogDcbEventLog"
    let storage = mock.operations
    let publishJson = mock.mockPublishJson
  })
  afterEach(() => Reventless.EventVersions.reset())

  testPromise("stamps an event with old versions with its current version in its log", async () => {
    Reventless.EventVersions.register(
      ~slicesLog="CatalogDcbEventLog",
      VersionedListing_Versions.versions,
    )
    let _ = await Ops.append([
      {
        eventType: "ProductListed",
        data: `{"productId":"p1","title":"Lamp","listed":true}`->JSON.parseOrThrow,
        tags: [],
        meta: DcbFixtures.testMeta,
      },
      {
        eventType: "ProductDropped",
        data: `{"productId":"p1"}`->JSON.parseOrThrow,
        tags: [],
        meta: DcbFixtures.testMeta,
      },
    ])
    expect(mock.getEvents()->Array.map(e => e.meta.schemaVersion))->toEqual([Some(3), None])
  })
})
