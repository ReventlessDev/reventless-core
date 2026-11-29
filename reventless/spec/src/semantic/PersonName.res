/**
Marks a `string` field as a person's name, as the person writes it.

## One field, not parts

Splitting a name into a first and a last name fails for many people: some have
one name, some put the family name first, some have several of each. So the
value is the whole name, as its owner writes it.

## The rule

`Name`'s, and no more: not empty, at most 200 characters, one line, no control
characters, no spaces at its ends or two in a row. Any rule about letters,
scripts or length below that refuses a real person, and nobody sees the
refusal. A format character such as a zero-width joiner is part of how some
scripts are written and is kept.

## Personal by nature

A person's name is personal data whatever field holds it, so the type says so
in its marker: a log line withholds it, and the JSON Schema marks it. Whose name
it is, the subject, is still said on the field (`@pii("memberId")`) or the thing.

@example
```rescript
@schema type command =
  | RegisterDriver({
      driverId: @s.matches(DcbTag.string) string,
      fullName: Reventless.PersonName.t,
    })
```
*/
/** The name's representation. Transparent `string`; see `Name.t`. */
type t = string

external unsafe: string => t = "%identity"
external toString: t => string = "%identity"

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.personName
  let base = ValueRule.Text
  let rules = Name.rules
  let sample = "Ada Example"
  let words = dict{
    "en": {Semantic.one: "person's name", other: "people's names"},
    "de": {one: "Personenname", other: "Personennamen"},
  }
  let nature = Some(Semantic.Personal)
  let check = Name.lineCheck(~id=name, ~what="a person's name", ...)
})

/** The declared type, as the platform publishes it. */
let def = V.def

/** Validate a person's name in its stored form, saying which rule it breaks. */
let fromString = V.fromValue

/** Validate a person's name as they typed it: normalized as `Name.fromInput`. */
let fromInput = V.fromInput

/** The sury schema for a person's name. Write the field's type as
    `Reventless.PersonName.t` and sury-ppx resolves it. */
let schema: S.t<t> = V.schema
