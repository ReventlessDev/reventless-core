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

/** Validate a text in its stored form against a bound, saying which rule it breaks. */
let check = (~maxLength: int, raw: string): result<t, Semantic.refusal> =>
  if raw->Semantic.hasControlCharacter(~allowLines=true) {
    Semantic.refuse(
      ~rule=`${Semantic.Id.text}.control`,
      "a text holds no control characters but line breaks and tabs",
    )
  } else if raw->Semantic.characterCount > maxLength {
    Semantic.refuse(
      ~rule=`${Semantic.Id.text}.tooLong`,
      `a text is at most ${maxLength->Int.toString} characters`,
    )
  } else {
    Ok(raw)
  }

/** What a person typed, in the stored form: `\n` line ends, trimmed, accents composed. */
let normalize = (raw: string): string =>
  raw->String.normalize->String.replaceRegExp(/\r\n?/g, "\n")->String.trim

/** Validate a text in its stored form, against `schema`'s bound. */
let fromString = (raw: string): result<t, Semantic.refusal> =>
  check(~maxLength=defaultMaxLength, raw)

/** Validate a text as a person typed it, against `schema`'s bound. */
let fromInput = (raw: string): result<t, Semantic.refusal> => raw->normalize->fromString

/** The sury schema for a text of at most `maxLength` characters. */
let upTo = (maxLength: int): S.t<t> =>
  S.string->Semantic.refinedBy(~id=Semantic.Id.text, ~check=raw => check(~maxLength, raw))

/** The sury schema for a text of at most 4000 characters. Write the field's type
    as `Reventless.LongText.t` and sury-ppx resolves it. */
let schema: S.t<t> = upTo(defaultMaxLength)
