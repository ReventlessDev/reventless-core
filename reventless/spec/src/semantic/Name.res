/**
Marks a `string` field as the name of a thing: a site, a product, a team.

## The rule

One line of 1 to 200 characters, with no control characters, no spaces at its
ends and no two spaces in a row. Nothing about which letters: a name is written
in whatever script its owner writes in. Characters are counted as people count
them, so a name in Devanagari or with an emoji is not shorter than it looks.

`fromString` takes only that form; `fromInput` takes what a person typed, trims
it, collapses its spaces and composes its accents (NFC), then checks it.

A person's name is `PersonName`, with the same rule, because it is personal data.

@example
```rescript
@schema type command =
  | RenameSite({
      siteId: @s.matches(DcbTag.string) string,
      name: Reventless.Name.t,
    })
```
*/
/** The name's representation. Transparent `string`, like the other branded
    scalars: typing a field changes nothing stored. */
type t = string

external unsafe: string => t = "%identity"
external toString: t => string = "%identity"

/** The longest name, in characters. */
let maxLength = 200

/** The rule, for a type with this shape: `Name`, `PersonName`. `id` prefixes
    each rule id (`name.empty`), `what` starts each reason (`a name`). */
let check = (~id: string, ~what: string, raw: string): result<string, Semantic.refusal> =>
  if raw == "" {
    Semantic.refuse(~rule=`${id}.empty`, `${what} is not empty`)
  } else if raw->Semantic.hasLineBreak {
    Semantic.refuse(~rule=`${id}.oneLine`, `${what} is one line`)
  } else if raw->Semantic.hasControlCharacter {
    Semantic.refuse(~rule=`${id}.control`, `${what} holds no control characters`)
  } else if raw->String.trim != raw || raw->String.includes("  ") {
    Semantic.refuse(~rule=`${id}.spaces`, `${what} has no spaces at its ends and no two in a row`)
  } else if raw->Semantic.characterCount > maxLength {
    Semantic.refuse(
      ~rule=`${id}.tooLong`,
      `${what} is at most ${maxLength->Int.toString} characters`,
    )
  } else {
    Ok(raw)
  }

/** What a person typed, in the form the rule takes: trimmed, each run of
    spaces one space, accents composed. */
let normalize = (raw: string): string =>
  raw->String.normalize->String.replaceRegExp(/[ \t ]+/g, " ")->String.trim

/** Validate a name in its stored form, saying which rule it breaks. */
let fromString = (raw: string): result<t, Semantic.refusal> =>
  check(~id=Semantic.Id.name, ~what="a name", raw)

/** Validate a name as a person typed it: normalized first. */
let fromInput = (raw: string): result<t, Semantic.refusal> => raw->normalize->fromString

/** The sury schema for a name field. Write the field's type as
    `Reventless.Name.t` and sury-ppx resolves it. */
let schema: S.t<t> =
  S.string->Semantic.refinedBy(~id=Semantic.Id.name, ~check=fromString)
