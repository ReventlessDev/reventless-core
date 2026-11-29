/**
Marks an `int` field as a count of things: sessions turned down, seats, items.

## The rule

A whole number, zero or more. A field may ask for more (`atLeast(1)` for an
order line, `between(3, 50)`) while nobody can change the bound; a bound an
admin sets is a setting, and the decider checks it.

`fromInput` takes what a person typed: `" 3 "`, `"3.0"`.

@example
```rescript
@schema type command =
  | AddLine({
      orderId: @s.matches(DcbTag.string) string,
      quantity: @s.matches(Reventless.Count.atLeast(1)) int,
    })
```
*/
/** The count's representation. Transparent `int`: typing a field changes
    nothing stored. */
type t = int

external unsafe: int => t = "%identity"
external toInt: t => int = "%identity"

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.count
  let base = ValueRule.Whole
  let rules: array<ValueRule.rule> = [Range({min: 0.0})]
  let sample = 3
  let words = dict{
    "en": {Semantic.one: "count", other: "counts"},
    "de": {one: "Anzahl", other: "Anzahlen"},
  }
  let nature = None
  let check = v => Ok(v)
})

/** The declared type, as the platform publishes it. */
let def = V.def

let bounds = (~min: int, ~max: option<int>=?): array<ValueRule.rule> => [
  Range({min: min->Int.toFloat, max: ?(max->Option.map(Int.toFloat))}),
]

/** Validate a number between two bounds, saying which rule it breaks. */
let check = (~min: int, ~max: option<int>=?, raw: int): result<t, Semantic.refusal> =>
  V.fromValueWith(bounds(~min, ~max?), raw)

/** Validate a count, zero or more. */
let fromInt = V.fromValue

/** Validate a count as a person typed it: trimmed, and a whole number written
    with a fraction of zero (`3.0`) taken as that number. */
let fromInput = V.fromInput

/** The sury schema for a count field, zero or more. Write the field's type as
    `Reventless.Count.t` and sury-ppx resolves it. */
let schema: S.t<t> = V.schema

/** The sury schema for a count of at least `min`. */
let atLeast = (min: int): S.t<t> => V.schemaWith(bounds(~min))

/** The sury schema for a count from `min` to `max`. */
let between = (min: int, max: int): S.t<t> => V.schemaWith(bounds(~min, ~max))

/** Two counts added. */
let add = (a: t, b: t): t => a + b

/** `b` taken from `a`, refused where it would go below zero. */
let subtract = (a: t, b: t): result<t, Semantic.refusal> => fromInt(a - b)
