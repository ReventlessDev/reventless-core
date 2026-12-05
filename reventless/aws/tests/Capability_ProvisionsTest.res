open JestGlobals

// What a deployed platform says it provisions, from the configuration its deploy
// used: each provider, set up and not.

let bare: Capability_Provisions.configuration = {
  placeIndex: "",
  emailProvider: "",
  emailSender: "",
  identityProviderId: "",
  stash: "",
  personCheckReady: false,
}

let full: Capability_Provisions.configuration = {
  placeIndex: "ShopPlaces",
  emailProvider: "ses",
  emailSender: "Shop <shop@example.com>",
  identityProviderId: "eu-central-1_abc",
  stash: "Stash-1",
  personCheckReady: true,
}

let find = (c, need) =>
  Capability_Provisions.provisions(c)->Array.find(p => p.need == need)->Option.getOrThrow

describe("Capability_Provisions", () => {
  testSync("a bare stack sets up nothing, and says what to set for each", () => {
    let ps = Capability_Provisions.provisions(bare)
    expect(ps->Array.map(p => (p.need, p.provider, p.setUp)))->toEqual([
      (Reventless.CapabilityNeed.Geocoding, "aws-location", false),
      (Messaging, "ses", false),
      (IdentityProvider, "cognito", false),
      (Stash, "dynamodb", false),
      (PersonCheck, "turnstile", false),
    ])
    expect(ps->Array.every(p => p.missing->Option.isSome && p.detail->Option.isNone))->toBe(true)
    expect(
      find(bare, Messaging).missing
      ->Option.getOr("")
      ->String.includes("platform:messagingEmailSender"),
    )->toBe(true)
    expect(
      find(bare, PersonCheck).missing
      ->Option.getOr("")
      ->String.includes("platform:personCheckSecret"),
    )->toBe(true)
  })

  testSync("a configured stack sets up each, naming what it is set up with", () => {
    let ps = Capability_Provisions.provisions(full)
    expect(ps->Array.every(p => p.setUp && p.missing->Option.isNone))->toBe(true)
    expect(find(full, Messaging))->toEqual({
      Reventless.Capabilities.need: Messaging,
      provider: "ses",
      setUp: true,
      detail: "Shop <shop@example.com>",
    })
    expect(find(full, Geocoding).detail)->toEqual(Some("ShopPlaces"))
  })

  testSync("a stack on the log transport answers log", () => {
    let logged = {
      ...bare,
      emailProvider: "log",
      emailSender: "Shop <notifications@online-shop.test>",
    }
    expect(find(logged, Messaging))->toEqual({
      Reventless.Capabilities.need: Messaging,
      provider: "log",
      setUp: true,
      detail: "Shop <notifications@online-shop.test>",
    })
    expect(
      find({...bare, emailProvider: "log"}, Messaging).missing
      ->Option.getOr("")
      ->String.includes("~messagingSender"),
    )->toBe(true)
  })
})
