open JestGlobals

// A platform's provisions against what its plugins declare: which needs are met,
// which are not and who declared them, and the sentence that says what to set.

let provisions: array<Capabilities.provision> = [
  {need: Geocoding, provider: "places", setUp: false, missing: "no places file."},
  {need: Messaging, provider: "log", setUp: true, detail: "Shop <shop@example.test>"},
  {need: Stash, provider: "memory", setUp: true},
]

describe("Capabilities.answer", () => {
  testSync("the needs met are the provisions set up", () =>
    expect(Capabilities.needsMet(provisions))->toEqual([CapabilityNeed.Messaging, Stash])
  )

  testSync("an unmet need names its plugin and component", () => {
    let answer = Capabilities.answer(
      ~provisions,
      ~declared=[
        ("Ordering", [("Geocoding", "GeocodeAddress"), ("Messaging", "SendNotification")]),
        ("Catalog", [("Geocoding", "GeocodeStore")]),
      ],
    )
    expect(answer.unmet)->toEqual([
      {Capabilities.need: Geocoding, plugin: "Ordering", component: "GeocodeAddress"},
      {need: Geocoding, plugin: "Catalog", component: "GeocodeStore"},
    ])
  })

  testSync("the message names each unmet need's missing sentence once", () => {
    let message =
      Capabilities.answer(
        ~provisions,
        ~declared=[("A", [("Geocoding", "One")]), ("B", [("Geocoding", "Two")])],
      )
      ->Capabilities.unmetMessage
      ->Option.getOr("")
    expect(message->String.includes("Geocoding (One), Geocoding (Two)"))->toBe(true)
    expect(message->String.split("no places file.")->Array.length)->toBe(2)
  })

  testSync("every need met says nothing", () =>
    expect(
      Capabilities.answer(
        ~provisions,
        ~declared=[("A", [("Messaging", "One")])],
      )->Capabilities.unmetMessage,
    )->toEqual(None)
  )
})
