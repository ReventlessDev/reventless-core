/**
Marks a `float` field as a probability, **0 to 1**: a model's certainty, the
chance that a charger is free.

## Why not `Percent`

`Percent` runs from 0 to 100 on purpose, and a probability from 0 to 1 on
purpose. Two scales in one type is how `0.4` becomes 0.4 % on a screen.

`fromInput` takes what a person typed: `"0.4"`, `"0,4"`, `"40 %"`.

@example
```rescript
@schema type event =
  | ArrivalPredicted({
      chargerId: @s.matches(DcbTag.string) string,
      likelihood: Reventless.Probability.t,
    })
```
*/
/** The probability's representation. Transparent `float`: typing a field
    changes nothing stored. */
type t = float

external unsafe: float => t = "%identity"
external toFloat: t => float = "%identity"

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.probability
  let base = ValueRule.Number
  let rules: array<ValueRule.rule> = [Range({min: 0.0, max: 1.0})]
  let sample = 0.5
  let words = dict{
    "en": {Semantic.one: "probability", other: "probabilities"},
    "de": {one: "Wahrscheinlichkeit", other: "Wahrscheinlichkeiten"},
  }
  let nature = None
  let check = v => Ok(v)
})

/** The declared type, as the platform publishes it. */
let def = V.def

/** Validate a number as a probability, saying which rule it breaks. */
let fromFloat = V.fromValue

/** Validate a probability as a person typed it: a decimal comma is a point, and
    a number with `%` is divided by 100. */
let fromInput = (raw: string): result<t, Semantic.refusal> => {
  let trimmed = raw->String.trim
  trimmed->String.endsWith("%")
    ? switch trimmed->String.slice(~start=0, ~end=String.length(trimmed) - 1)->Value.readNumber {
      | Some(n) => fromFloat(n /. 100.0)
      | None => V.fromInput(trimmed)
      }
    : V.fromInput(trimmed)
}

/** The sury schema for a probability field. Write the field's type as
    `Reventless.Probability.t` and sury-ppx resolves it. */
let schema: S.t<t> = V.schema

/** Whether `p` is at least `threshold`. */
let atLeast = (p: t, threshold: t): bool => p >= threshold

/** The same chance as a percentage, 0 to 100. */
let toPercent = (p: t): Percent.t => p *. 100.0
