/**
What a meter's energy register shows, a number of at least 0 in the unit the
field names (kWh). The register only counts up, which one reading cannot know:
`delivered` refuses a later reading that is lower.

@example
```rescript
@schema type session = {startReading: @s.matches(ValuesEnergy.MeterReading.schema) float}
ValuesEnergy.MeterReading.delivered(~earlier=1228.3, ~later=1240.7) // Ok(12.4)
```
*/
include Reventless.Value.Make({
  type t = float
  let name = "meterReading"
  let base = Reventless.ValueRule.Number
  let rules: array<Reventless.ValueRule.rule> = [Range({min: 0.0})]
  let sample = 1228.3
  let words = dict{
    "en": {Reventless.Semantic.one: "meter reading", other: "meter readings"},
    "de": {one: "Zählerstand", other: "Zählerstände"},
  }
})

/** The energy between two readings of one register, in their unit. A later
    reading that is lower is refused as `meterReading.wentBack`; the reason
    quotes neither number. */
let delivered = (~earlier: t, ~later: t): result<t, Reventless.Semantic.refusal> =>
  switch (fromValue(earlier), fromValue(later)) {
  | (Error(_) as refused, _) | (_, Error(_) as refused) => refused
  | (Ok(_), Ok(_)) if later < earlier =>
    Reventless.Semantic.refuse(
      ~rule="meterReading.wentBack",
      "a later meter reading is not lower than an earlier one",
    )
  | (Ok(_), Ok(_)) =>
    Reventless.Energy.between(earlier, later)->Result.mapError(reason => {
      Reventless.Semantic.rule: "meterReading.delivered",
      reason,
    })
  }
