// What a mutation's request code tells the command path about its request: the
// forwarded-for header's last entry, which AppSync added, the browser, and the page's
// language as the kit says it and as the browser prefers.

open JestGlobals

module Functions = PulumiAws.AppSync.Resolver.Functions

type origin = {
  sourceAddress: Nullable.t<string>,
  userAgent: Nullable.t<string>,
  language: Nullable.t<string>,
  acceptLanguage: Nullable.t<string>,
}
type payload = {origin: origin}
type request = {payload: payload}

@module("./AppSyncRequestCode.mjs")
external runRequest: (Pulumi.Input.t<string>, {..}) => request = "runRequest"

type visitorPayload = {sourceAddress: Nullable.t<string>}
type visitorRequest = {payload: visitorPayload}

@module("./AppSyncRequestCode.mjs")
external runVisitorRequest: (Pulumi.Input.t<string>, {..}) => visitorRequest = "runRequest"

let ctx = headers =>
  {
    "args": {"memberId": "m-1"},
    "identity": Nullable.null,
    "info": {"parentTypeName": "Mutation", "fieldName": "Members_GiveConsent"},
    "request": {"headers": headers},
  }

let browser = "Mozilla/5.0 (X11; Linux x86_64) Firefox/140.0"

describe("a mutation's request code", () => {
  testSync("sends the address AppSync added and the browser, for both kinds of command", () => {
    let headers = {
      "x-forwarded-for": "198.51.100.1, 203.0.113.7",
      "user-agent": browser,
      "x-reventless-language": "de-AT",
      "accept-language": "fr-FR,fr;q=0.9",
    }
    let originOf = code => (code->runRequest(ctx(headers))).payload.origin
    let expected = {
      sourceAddress: Nullable.make("203.0.113.7"),
      userAgent: Nullable.make(browser),
      language: Nullable.make("de-AT"),
      acceptLanguage: Nullable.make("fr-FR,fr;q=0.9"),
    }
    expect((
      originOf(Functions.invokeDcbMutation("GiveConsent")),
      originOf(Functions.invokeCommandGenerator("GiveConsent")),
    ))->toEqual((expected, expected))
  })

  testSync("sends nothing where the request has no such header", () =>
    expect(
      (Functions.invokeDcbMutation("GiveConsent")->runRequest(ctx(Object.make()))).payload.origin,
    )->toEqual({
      sourceAddress: Nullable.null,
      userAgent: Nullable.null,
      language: Nullable.null,
      acceptLanguage: Nullable.null,
    })
  )

  testSync("counts a visitor's door by the same address", () =>
    expect(
      (
        AppSync_VisitorCode.invokeDoor("Registration_SignUp")->runVisitorRequest(
          ctx({"x-forwarded-for": "198.51.100.1, 203.0.113.7"}),
        )
      ).payload.sourceAddress,
    )->toEqual(Nullable.make("203.0.113.7"))
  )
})
