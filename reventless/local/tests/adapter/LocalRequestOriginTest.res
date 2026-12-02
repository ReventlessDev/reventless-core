// What a request says of itself, as the local platform reads it: the socket's address,
// the `User-Agent` header and the page's language, put on the resolver context and from
// there on the command's payload. A forwarded-for header is the caller's to write, so it
// is not read.

open JestGlobals

type headers
@new external makeHeaders: dict<string> => headers = "Headers"
external asInitial: {..} => GraphqlYoga.initialContext = "%identity"

let browser = "Mozilla/5.0 (X11; Linux x86_64) Firefox/140.0"

let originOfRequest = async (~headers, ~socket) =>
  (
    await Auth_GraphqlContext.buildAuthContext(
      asInitial({
        "request": {"headers": makeHeaders(Dict.fromArray(headers))},
        "req": {"socket": socket},
      }),
    )
  )->CommandGeneratorResolvers_GraphQL.originOf

describe("the local platform's request origin", () => {
  testPromise("is the socket's address and the browser's header", async () => {
    let origin = await originOfRequest(
      ~headers=[("user-agent", browser), ("x-forwarded-for", "198.51.100.1")],
      ~socket={"remoteAddress": "203.0.113.7"},
    )
    expect(origin)->toEqual({
      ReventlessCore.CommandGenerator.sourceAddress: "203.0.113.7",
      userAgent: browser,
    })
  })

  testPromise(
    "says unknown for an address it cannot read, and nothing for a missing header",
    async () => {
      let origin = await originOfRequest(~headers=[], ~socket=Object.make())
      expect(origin)->toEqual({ReventlessCore.CommandGenerator.sourceAddress: "unknown"})
    },
  )

  testPromise(
    "carries the language the kit says it shows, and the browser's preference",
    async () => {
      let origin = await originOfRequest(
        ~headers=[("x-reventless-language", "de-AT"), ("accept-language", "fr-FR,fr;q=0.9")],
        ~socket={"remoteAddress": "203.0.113.7"},
      )
      expect((origin.language, origin.acceptLanguage))->toEqual((
        Some("de-AT"),
        Some("fr-FR,fr;q=0.9"),
      ))
    },
  )
})
