# @reventlessdev/trait-energy

The **energy and charging value types**: ids and readings whose rules are industry standards but
which only charging needs. Each is made with `Reventless.Value.Make`, so its rules are data the
JSON Schema states and the kit applies as a person types, and it brings its words in English and
German.

| Type | Base | Rules | Words (en / de) |
|---|---|---|---|
| `EvseId` | text | the eMI3 form, `AT*ABC*E1234*1`, separators optional; capitals, trimmed | EVSE id / EVSE-ID |
| `ChargePointId` | text | 1 to 48 characters from letters, digits and `* - _ = : + \| @ .` (OCPP); trimmed | charge point id / Ladestations-ID |
| `MeterReading` | number | at least 0, in the unit the field names (kWh) | meter reading / Zählerstand |

A field is typed by its schema:

```rescript
@schema
type charger = {
  evseId: @s.matches(TraitEnergy.EvseId.schema) string,
  chargePointId: @s.matches(TraitEnergy.ChargePointId.schema) string,
}
```

A meter's register only counts up, which one reading cannot know. The decision that holds two
readings calls `TraitEnergy.MeterReading.delivered(~earlier, ~later)`, which gives the energy
between them or refuses a later reading that is lower (`meterReading.wentBack`).

This package adds types and words. It cannot change core's: `Value.Make` refuses a name core
ships. An app may give the types other words of its own (*charge point* instead of *EVSE*), never
other rules.

The German words are proposals until the kit catalog's German reviewer has read them.

The tests run from the repo root: `pnpm run test:file traits/energy`.
