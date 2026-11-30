/**
The identity a charge point uses with its backend (OCPP): 1 to 48 characters
from letters, digits and `* - _ = : + | @ .`. Its case is kept as written.

@example
```rescript
@schema type charger = {chargePointId: @s.matches(ValuesEnergy.ChargePointId.schema) string}
```
*/
include Reventless.Value.Make({
  type t = string
  let name = "chargePointId"
  let base = Reventless.ValueRule.Text
  let rules: array<Reventless.ValueRule.rule> = [
    Normalize([Trim]),
    Length({min: 1, max: 48}),
    Pattern("^[A-Za-z0-9*_=:+|@.-]+$"),
  ]
  let sample = "VIE-NORTH-01"
  let words = dict{
    "en": {Reventless.Semantic.one: "charge point id", other: "charge point ids"},
    "de": {one: "Ladestations-ID", other: "Ladestations-IDs"},
  }
})
