// Where a request came from: the markers a command's fields carry, found per constructor.

open JestGlobals

@schema
type command =
  | GiveConsent({
      memberId: string,
      givenFrom: @s.matches(RequestOrigin.sourceAddress) string,
      givenWith?: @s.matches(RequestOrigin.userAgent) string,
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
    ))->toEqual(([("givenFrom", RequestOrigin.SourceAddress), ("givenWith", UserAgent)], [], []))
  })

  testSync("is sensitive, so a log line leaves it out", () =>
    expect(
      Sensitive.variantFieldNames(commandSchema->S.castToUnknown, ~variant="GiveConsent"),
    )->toEqual(["givenFrom", "givenWith"])
  )

  testSync("is any text, taken as it is", () =>
    expect("203.0.113.7"->S.parseOrThrow(~to=RequestOrigin.sourceAddress))->toEqual("203.0.113.7")
  )
})
