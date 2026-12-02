// Where a request came from: the markers a command's fields carry, found per constructor.

open JestGlobals

@schema
type command =
  | GiveConsent({
      memberId: string,
      givenFrom: @s.matches(RequestOrigin.sourceAddress) string,
      givenWith?: @s.matches(RequestOrigin.userAgent) string,
      givenAt?: @s.matches(RequestOrigin.sentAt) DateTime.t,
      shownIn?: @s.matches(RequestOrigin.pageLanguage) Language.t,
      wording: string,
    })
  | Withdraw({memberId: string})

describe("a request's origin", () => {
  testSync("is read off each marked field of its own command, with the fact it holds", () => {
    let schema = commandSchema->S.castToUnknown
    expect((
      RequestOrigin.variantFields(schema, ~variant="GiveConsent"),
      RequestOrigin.variantFields(schema, ~variant="Withdraw"),
      RequestOrigin.variantFields(schema, ~variant="Nope"),
    ))->toEqual((
      [
        ("givenFrom", RequestOrigin.SourceAddress),
        ("givenWith", UserAgent),
        ("givenAt", SentAt),
        ("shownIn", PageLanguage),
      ],
      [],
      [],
    ))
  })

  testSync("is sensitive where it is about a person, so a log line leaves it out", () =>
    expect(
      Sensitive.variantFieldNames(commandSchema->S.castToUnknown, ~variant="GiveConsent"),
    )->toEqual(["givenFrom", "givenWith"])
  )

  testSync("keeps the moment's and the language's own rules and words", () =>
    expect((
      Semantic.get(RequestOrigin.sentAt)->Option.map(s => s.id),
      Semantic.get(RequestOrigin.pageLanguage)->Option.map(s => s.id),
      switch "not a moment"->S.parseOrThrow(~to=RequestOrigin.sentAt) {
      | _ => false
      | exception _ => true
      },
    ))->toEqual((Some(Semantic.Id.dateTime), Some(Semantic.Id.language), true))
  )

  testSync("is any text, taken as it is", () =>
    expect("203.0.113.7"->S.parseOrThrow(~to=RequestOrigin.sourceAddress))->toEqual("203.0.113.7")
  )

  testSync("reads a command's moment off its encoded fields", () => {
    let data = dict{
      "memberId": JSON.Encode.string("m-1"),
      "givenAt": JSON.Encode.string("2026-12-02T15:00:00.000Z"),
    }
    expect((
      RequestOrigin.sentAtOf(commandSchema->S.castToUnknown, ~variant="GiveConsent", data),
      RequestOrigin.sentAtOf(commandSchema->S.castToUnknown, ~variant="Withdraw", data),
    ))->toEqual((Some("2026-12-02T15:00:00.000Z"), None))
  })
})

describe("the page's language", () => {
  testSync("is the kit's word, else the browser's first, each when it is a language", () =>
    expect((
      RequestOrigin.languageOf(~shown=Some("de_at"), ~accepted=Some("fr-FR,fr;q=0.9")),
      RequestOrigin.languageOf(~shown=None, ~accepted=Some("fr-FR,fr;q=0.9,en;q=0.8")),
      RequestOrigin.languageOf(~shown=Some("not a tag!"), ~accepted=Some("*")),
      RequestOrigin.languageOf(~shown=None, ~accepted=None),
    ))->toEqual((Some("de-AT"), Some("fr-FR"), None, None))
  )
})
