open JestGlobals

// Where a command's request came from, filled through `makeGenerateCommand` for the reason
// `OwnerStampingTest` gives: what passes here holds on every transport. Beside the fill, the
// two places that let a caller leave the fields out: the mutation's argument and the JSON
// Schema a form is built from.

@schema
type command =
  | GiveConsent({
      memberId: @s.matches(Reventless.DcbTag.string) string,
      givenFrom: @s.matches(Reventless.RequestOrigin.sourceAddress) string,
      givenWith?: @s.matches(Reventless.RequestOrigin.userAgent) string,
      givenAt?: @s.matches(Reventless.RequestOrigin.sentAt) Reventless.DateTime.t,
      shownIn?: @s.matches(Reventless.RequestOrigin.pageLanguage) Reventless.Language.t,
      wording: string,
    })
  | // The control: a command of the same union that keeps no origin.
  Withdraw({
      memberId: @s.matches(Reventless.DcbTag.string) string,
    })

let published: ref<array<Message.commandJson>> = ref([])

let clock = "2026-12-02T15:00:00.000Z"

let generate = CommandGenerator_Callback.makeGenerateCommand(
  ~publishJsons=async cmds => published := published.contents->Array.concat(cmds),
  ~serviceName="Members",
  ~commandSchema=commandSchema->S.castToUnknown,
  ~componentKind=CommandGenerator_Callback.StateChangeSlice,
  ~stripIdFromParams=false,
  ~now=() => clock,
)

external asIdentity: 'a => Reventless.Identity.t = "%identity"

let cognito = (~userId, ~groups): Reventless.Identity.t =>
  asIdentity({"userId": userId, "username": userId, "groups": groups, "provider": "Cognito"})

let iam: Reventless.Identity.t = asIdentity({
  "userArn": "arn:aws:sts::1:assumed-role/Seeder",
  "accountId": "1",
  "username": "Seeder",
  "provider": "IAM",
})

let str = JSON.Encode.string

let user = () => cognito(~userId="m-1", ~groups=["User"])

let browser = "Mozilla/5.0 (X11; Linux x86_64) Firefox/140.0"

let consent = (
  ~sent: array<(string, JSON.t)>=[],
  ~origin: option<CommandGenerator.origin>=?,
  ~command="GiveConsent",
  identity,
): CommandGenerator.payload => {
  command,
  arguments: Obj.magic(
    Dict.fromArray([("memberId", str("m-1")), ("wording", str("v3"))]->Array.concat(sent)),
  ),
  meta: {user: "test", info: ""},
  identity,
  ?origin,
}

let lastFields = () => {
  let o =
    published.contents
    ->Array.at(-1)
    ->Option.flatMap(c => c.commandJson->JSON.Decode.object)
    ->Option.getOr(Dict.make())
  let read = name => o->Dict.get(name)->Option.flatMap(JSON.Decode.string)
  (read("givenFrom"), read("givenWith"))
}

let _ = beforeEach(() => {
  published := []
  Reventless.OwnerScope.setElevatedGroups(["Admin"])
})

describe("a request's origin on the command path:", () => {
  testPromise("is filled from what the transport read", async () => {
    let _ = await generate(
      consent(~origin={sourceAddress: "203.0.113.7", userAgent: browser}, user()),
    )->Effect.runPromise
    expect(lastFields())->toEqual((Some("203.0.113.7"), Some(browser)))
  })

  // The decisive case: a caller who writes their own address gets the request's anyway.
  testPromise("replaces a value a caller sends", async () => {
    let _ = await generate(
      consent(
        ~sent=[("givenFrom", str("198.51.100.1")), ("givenWith", str("forged"))],
        ~origin={sourceAddress: "203.0.113.7", userAgent: browser},
        user(),
      ),
    )->Effect.runPromise
    expect(lastFields())->toEqual((Some("203.0.113.7"), Some(browser)))
  })

  testPromise("fills unknown where the request gives nothing", async () => {
    let _ = await generate(consent(user()))->Effect.runPromise
    let none = lastFields()
    let _ = await generate(
      consent(~origin=Obj.magic({"sourceAddress": Null.null, "userAgent": " "}), user()),
    )->Effect.runPromise
    expect((none, lastFields()))->toEqual((
      (Some("unknown"), Some("unknown")),
      (Some("unknown"), Some("unknown")),
    ))
  })

  testPromise("keeps the browser up to its cap", async () => {
    let long = String.repeat("a", 600)
    let _ = await generate(
      consent(~origin={sourceAddress: "203.0.113.7", userAgent: long}, user()),
    )->Effect.runPromise
    let (_, kept) = lastFields()
    expect(kept->Option.map(String.length))->toEqual(Some(Reventless.RequestOrigin.maxLength))
  })

  // Example data and migrations carry their own.
  testPromise("an exempt caller keeps the values it sends", async () => {
    let sent = [("givenFrom", str("192.0.2.10")), ("givenWith", str("seed"))]
    let origin: CommandGenerator.origin = {sourceAddress: "203.0.113.7", userAgent: browser}
    let _ = await generate(
      consent(~sent, ~origin, cognito(~userId="ops", ~groups=["Admin"])),
    )->Effect.runPromise
    let elevated = lastFields()
    let _ = await generate(consent(~sent, ~origin, iam))->Effect.runPromise
    expect((elevated, lastFields()))->toEqual((
      (Some("192.0.2.10"), Some("seed")),
      (Some("192.0.2.10"), Some("seed")),
    ))
  })

  testPromise("an exempt caller that sends none gets the request's", async () => {
    let _ = await generate(consent(~origin={sourceAddress: "203.0.113.7"}, iam))->Effect.runPromise
    expect(lastFields())->toEqual((Some("203.0.113.7"), Some("unknown")))
  })

  testPromise("a command of the same union that keeps no origin gets none", async () => {
    let _ = await generate({
      command: "Withdraw",
      arguments: Obj.magic(Dict.fromArray([("memberId", str("m-1"))])),
      meta: {user: "test", info: ""},
      identity: user(),
      origin: {sourceAddress: "203.0.113.7", userAgent: browser},
    })->Effect.runPromise
    expect(lastFields())->toEqual((None, None))
  })
})

describe("a caller may leave a marked field out:", () => {
  let variant = S.schema(s =>
    {
      "givenFrom": s.matches(Reventless.RequestOrigin.sourceAddress),
      "givenWith": s.matches(Reventless.RequestOrigin.userAgent),
      "wording": s.matches(S.string),
    }
  )->S.castToUnknown

  testSync("its mutation argument is optional", () => {
    let types =
      GraphQL_FragmentGenerator.mutationArgTypes(
        ~fieldName="Members_GiveConsent",
        variant,
      )->Option.getOr(Dict.make())
    expect((
      types->Dict.get("givenFrom"),
      types->Dict.get("givenWith"),
      types->Dict.get("wording"),
    ))->toEqual((Some("String"), Some("String"), Some("String!")))
  })

  testSync("the JSON Schema says which fact and does not require it", () => {
    let json = SuryToJsonSchema.deriveObjectSchema(variant)->JSON.Decode.object->Option.getOrThrow
    let marker = name =>
      json
      ->Dict.get("properties")
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(p => p->Dict.get(name))
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(t => t->Dict.get("x-reventless-request-origin"))
    let required =
      json
      ->Dict.get("required")
      ->Option.flatMap(JSON.Decode.array)
      ->Option.getOr([])
      ->Array.filterMap(JSON.Decode.string)
    expect((marker("givenFrom"), marker("givenWith"), marker("wording"), required))->toEqual((
      Some(str("sourceAddress")),
      Some(str("userAgent")),
      None,
      ["wording"],
    ))
  })
})

let lastField = name =>
  published.contents
  ->Array.at(-1)
  ->Option.flatMap(c => c.commandJson->JSON.Decode.object)
  ->Option.flatMap(o => o->Dict.get(name))
  ->Option.flatMap(JSON.Decode.string)

describe("when, and in which language, a command was sent:", () => {
  testPromise("the moment is the platform's clock, the one the command's meta takes", async () => {
    let _ = await generate(
      consent(~sent=[("givenAt", str("2000-01-01T00:00:00.000Z"))], user()),
    )->Effect.runPromise
    let meta = published.contents->Array.at(-1)->Option.map(c => c.meta.time)
    expect((lastField("givenAt"), meta))->toEqual((Some(clock), Some(clock)))
  })

  testPromise("the language is the kit's, else the browser's first", async () => {
    let _ = await generate(
      consent(~origin={language: "de-AT", acceptLanguage: "fr-FR,fr;q=0.9"}, user()),
    )->Effect.runPromise
    let kit = lastField("shownIn")
    let _ = await generate(
      consent(~origin={acceptLanguage: "fr-FR,fr;q=0.9"}, user()),
    )->Effect.runPromise
    expect((kit, lastField("shownIn")))->toEqual((Some("de-AT"), Some("fr-FR")))
  })

  testPromise(
    "a caller's language is replaced; with none to read, it is the app's first",
    async () => {
      let _ = await generate(consent(~sent=[("shownIn", str("ja"))], user()))->Effect.runPromise
      let fallback = lastField("shownIn")
      CommandGenerator_Callback.setDefaultLanguage("de")
      let _ = await generate(consent(user()))->Effect.runPromise
      let declared = lastField("shownIn")
      CommandGenerator_Callback.setDefaultLanguage(Reventless.Text.sourceLanguage)
      expect((fallback, declared))->toEqual((Some("en"), Some("de")))
    },
  )

  // Example data replays at its own moments and in its own languages.
  testPromise("an exempt caller keeps the moment and the language it sends", async () => {
    let _ = await generate(
      consent(~sent=[("givenAt", str("2025-06-01T09:30:00.000Z")), ("shownIn", str("fr"))], iam),
    )->Effect.runPromise
    expect((lastField("givenAt"), lastField("shownIn")))->toEqual((
      Some("2025-06-01T09:30:00.000Z"),
      Some("fr"),
    ))
  })

  testSync("the JSON Schema names both facts", () => {
    let json =
      SuryToJsonSchema.deriveObjectSchema(
        S.schema(
          s =>
            {
              "givenAt": s.matches(Reventless.RequestOrigin.sentAt),
              "shownIn": s.matches(Reventless.RequestOrigin.pageLanguage),
            },
        )->S.castToUnknown,
      )
      ->JSON.Decode.object
      ->Option.getOrThrow
    let marker = name =>
      json
      ->Dict.get("properties")
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(p => p->Dict.get(name))
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(t => t->Dict.get("x-reventless-request-origin"))
    expect((marker("givenAt"), marker("shownIn"), json->Dict.get("required")))->toEqual((
      Some(str("sentAt")),
      Some(str("pageLanguage")),
      None,
    ))
  })
})
