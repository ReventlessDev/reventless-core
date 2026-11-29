/**
Marks a `string` field as text a person writes: a description, a message, a note.

## Why `LongText` and not `Text`

`Reventless.Text` is already the server's words in a reader's language. The
semantic id is the short `text`, as `CalendarDate` carries `date`.

## The rule

At most a bound of characters, which the field chooses (`upTo(500)`); `schema`
is `upTo(4000)`. Lines and tabs are allowed, other control characters are not.
It may be empty: a field that may be absent is an optional field.

`fromInput` takes what a person typed: line ends become `\n`, the ends are
trimmed and accents composed (NFC).

Free text with no bound worth stating stays a plain `string`.

@example
```rescript
@schema type command =
  | DescribeSite({
      siteId: @s.matches(DcbTag.string) string,
      description: @s.matches(Reventless.LongText.upTo(500)) string,
    })
```
*/
/** The text's representation. Transparent `string`; see `Name.t`. */
type t = string

external unsafe: string => t = "%identity"
external toString: t => string = "%identity"

/** The bound of `schema`, in characters. */
let defaultMaxLength = 4000

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.text
  let base = ValueRule.Text
  // The bound is the field's, so the type has none of its own.
  let rules: array<ValueRule.rule> = [Normalize([LineEnds, Trim, Compose])]
  let sample = "An example text."
  let words = dict{
    "en": {Semantic.one: "text", other: "texts"},
    "de": {one: "Text", other: "Texte"},
  }
  let nature = None
  let check = raw =>
    raw->Semantic.hasControlCharacter(~allowLines=true)
      ? Semantic.refuse(
          ~rule=`${name}.control`,
          "a text holds no control characters but line breaks and tabs",
        )
      : Ok(raw)
})

/** The declared type, as the platform publishes it. */
let def = V.def

let bound = (maxLength: int): array<ValueRule.rule> => [Length({max: maxLength})]

/** Validate a text in its stored form against a bound, saying which rule it breaks. */
let check = (~maxLength: int, raw: string): result<t, Semantic.refusal> =>
  V.fromValueWith(bound(maxLength), raw)

/** Validate a text in its stored form, against `schema`'s bound. */
let fromString = (raw: string): result<t, Semantic.refusal> =>
  check(~maxLength=defaultMaxLength, raw)

/** Validate a text as a person typed it, against `schema`'s bound: `\n` line
    ends, trimmed, accents composed. */
let fromInput = (raw: string): result<t, Semantic.refusal> =>
  raw->ValueRule.normalizeText([LineEnds, Trim, Compose])->fromString

/** The sury schema for a text of at most `maxLength` characters. */
let upTo = (maxLength: int): S.t<t> => V.schemaWith(bound(maxLength))

/** The sury schema for a text of at most 4000 characters. Write the field's type
    as `Reventless.LongText.t` and sury-ppx resolves it. */
let schema: S.t<t> = upTo(defaultMaxLength)
