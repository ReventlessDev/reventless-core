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

/** Validate a number as a probability, saying which rule it breaks. */
let fromFloat = (raw: float): result<t, Semantic.refusal> =>
  if !Float.isFinite(raw) {
    Semantic.refuse(~rule=`${Semantic.Id.probability}.finite`, "a probability is a finite number")
  } else if raw < 0.0 || raw > 1.0 {
    Semantic.refuse(
      ~rule=`${Semantic.Id.probability}.range`,
      "a probability runs from 0 to 1; a percentage divides by 100 first",
    )
  } else {
    Ok(raw)
  }

/** Validate a probability as a person typed it: a decimal comma is a point, and
    a number with `%` is divided by 100. */
let fromInput = (raw: string): result<t, Semantic.refusal> => {
  let trimmed = raw->String.trim->String.replaceAll(",", ".")
  let (number, scale) =
    trimmed->String.endsWith("%")
      ? (trimmed->String.slice(~start=0, ~end=String.length(trimmed) - 1)->String.trim, 100.0)
      : (trimmed, 1.0)
  switch /^[+-]?(\d+\.?\d*|\.\d+)$/->RegExp.test(number) ? number->Float.fromString : None {
  | Some(n) => fromFloat(n /. scale)
  | None => Semantic.refuse(~rule=`${Semantic.Id.probability}.number`, "a probability is a number")
  }
}

/** The sury schema for a probability field. Write the field's type as
    `Reventless.Probability.t` and sury-ppx resolves it. */
let schema: S.t<t> =
  S.float->Semantic.refinedBy(~id=Semantic.Id.probability, ~check=fromFloat)

/** Whether `p` is at least `threshold`. */
let atLeast = (p: t, threshold: t): bool => p >= threshold

/** The same chance as a percentage, 0 to 100. */
let toPercent = (p: t): Percent.t => p *. 100.0
