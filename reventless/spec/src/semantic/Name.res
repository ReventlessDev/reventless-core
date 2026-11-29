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

/** The rules that are data, for a type with this shape: `Name`, `PersonName`. */
let rules: array<ValueRule.rule> = [
  Normalize([Trim, CollapseSpaces, Compose]),
  Length({min: 1, max: maxLength}),
]

/** The rule that is not data: one line and no control characters. `id`
    prefixes each rule id (`name.oneLine`), `what` starts each reason. */
let lineCheck = (~id: string, ~what: string, raw: string): result<string, Semantic.refusal> =>
  if raw->Semantic.hasLineBreak {
    Semantic.refuse(~rule=`${id}.oneLine`, `${what} is one line`)
  } else if raw->Semantic.hasControlCharacter {
    Semantic.refuse(~rule=`${id}.control`, `${what} holds no control characters`)
  } else {
    Ok(raw)
  }

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.name
  let base = ValueRule.Text
  let rules = rules
  let sample = "Example"
  let words = dict{
    "en": {Semantic.one: "name", other: "names"},
    "de": {one: "Name", other: "Namen"},
  }
  let nature = None
  let check = lineCheck(~id=name, ~what="a name", ...)
})

/** The declared type, as the platform publishes it. */
let def = V.def

/** Validate a name in its stored form, saying which rule it breaks. */
let fromString = V.fromValue

/** Validate a name as a person typed it: trimmed, each run of spaces one
    space, accents composed. */
let fromInput = V.fromInput

/** The sury schema for a name field. Write the field's type as
    `Reventless.Name.t` and sury-ppx resolves it. */
let schema: S.t<t> = V.schema
