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

/** Validate a number between two bounds, saying which rule it breaks. */
let check = (~min: int, ~max: option<int>=?, raw: int): result<t, Semantic.refusal> =>
  if raw < 0 {
    Semantic.refuse(~rule=`${Semantic.Id.count}.negative`, "a count is not below zero")
  } else if raw < min {
    Semantic.refuse(
      ~rule=`${Semantic.Id.count}.atLeast`,
      `a count here is at least ${min->Int.toString}`,
    )
  } else {
    switch max {
    | Some(max) if raw > max =>
      Semantic.refuse(
        ~rule=`${Semantic.Id.count}.atMost`,
        `a count here is at most ${max->Int.toString}`,
      )
    | _ => Ok(raw)
    }
  }

/** Validate a count, zero or more. */
let fromInt = (raw: int): result<t, Semantic.refusal> => check(~min=0, raw)

/** Validate a count as a person typed it: trimmed, and a whole number written
    with a fraction of zero (`3.0`) taken as that number. */
let fromInput = (raw: string): result<t, Semantic.refusal> => {
  let trimmed = raw->String.trim
  switch trimmed->Float.fromString {
  | Some(n) if /^[+-]?\d+(\.0*)?$/->RegExp.test(trimmed) && Float.isFinite(n) =>
    n > 2147483647.0
      ? Semantic.refuse(~rule=`${Semantic.Id.count}.tooLarge`, "a count is at most 2147483647")
      : n->Float.toInt->fromInt
  | _ => Semantic.refuse(~rule=`${Semantic.Id.count}.whole`, "a count is a whole number")
  }
}

/** The sury schema for a count field, zero or more. Write the field's type as
    `Reventless.Count.t` and sury-ppx resolves it. */
let schema: S.t<t> =
  S.int->Semantic.refinedBy(~id=Semantic.Id.count, ~check=fromInt)

/** The sury schema for a count of at least `min`. */
let atLeast = (min: int): S.t<t> =>
  S.int->Semantic.refinedBy(~id=Semantic.Id.count, ~check=raw => check(~min, raw))

/** The sury schema for a count from `min` to `max`. */
let between = (min: int, max: int): S.t<t> =>
  S.int->Semantic.refinedBy(~id=Semantic.Id.count, ~check=raw => check(~min, ~max, raw))

/** Two counts added. */
let add = (a: t, b: t): t => a + b

/** `b` taken from `a`, refused where it would go below zero. */
let subtract = (a: t, b: t): result<t, Semantic.refusal> => fromInt(a - b)
