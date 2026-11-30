/**
The id of one charging outlet (EVSE) in the eMI3 form: a country, the
operator's three characters, `E`, then the outlet, as in `AT*ABC*E1234*1`. The
`*` separators may be left out. Stored in capitals; what a person types is
trimmed and put in capitals first.

@example
```rescript
@schema type charger = {evseId: @s.matches(ValuesEnergy.EvseId.schema) string}
ValuesEnergy.EvseId.fromInput(" at*abc*e1234*1 ") // Ok("AT*ABC*E1234*1")
```
*/
include Reventless.Value.Make({
  type t = string
  let name = "evseId"
  let base = Reventless.ValueRule.Text
  let rules: array<Reventless.ValueRule.rule> = [
    Normalize([Trim, Upper]),
    Pattern("^[A-Z]{2}\\*?[A-Z0-9]{3}\\*?E[A-Z0-9*]{1,30}$"),
  ]
  let sample = "AT*ABC*E1234*1"
  let words = dict{
    "en": {Reventless.Semantic.one: "EVSE id", other: "EVSE ids"},
    "de": {one: "EVSE-ID", other: "EVSE-IDs"},
  }
})
