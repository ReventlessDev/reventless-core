# @reventlessdev/values-energy

The **energy and charging value types**: ids and readings whose rules are industry standards but
which only charging needs. Each is made with `Reventless.Value.Make`, so its rules are data the
JSON Schema states and a form applies as a person types. Its words are English in code and every
other language a catalogue in `i18n/`: `en.json` (made from the code), `de.json`, and
`de.review.json`, the German keys no person has reviewed yet. A deployment lists this package's
`i18n/` among its catalogue sources, after core's and before the app's own, so an app rewords a
type by giving the same key (`valueType.meterReading`).

| Type | Base | Rules | Words (en / de) |
|---|---|---|---|
| `EvseId` | text | the eMI3 form, `AT*ABC*E1234*1`, separators optional; capitals, trimmed | EVSE id / EVSE-ID |
| `ChargePointId` | text | 1 to 48 characters from letters, digits and `* - _ = : + \| @ .` (OCPP); trimmed | charge point id / Ladestations-ID |
| `MeterReading` | number | at least 0, in the unit the field names (kWh) | meter reading / Zählerstand |

A field is typed by its schema:

```rescript
@schema
type charger = {
  evseId: @s.matches(ValuesEnergy.EvseId.schema) string,
  chargePointId: @s.matches(ValuesEnergy.ChargePointId.schema) string,
}
```

A meter's register only counts up, which one reading cannot know. The decision that holds two
readings calls `ValuesEnergy.MeterReading.delivered(~earlier, ~later)`, which gives the energy
between them or refuses a later reading that is lower (`meterReading.wentBack`).

This package adds types and words. It cannot change core's: `Value.Make` refuses a name core
ships. An app may give the types other words of its own (*charge point* instead of *EVSE*), never
other rules.

The German words are proposals until a German reviewer has read them; `i18n/de.review.json` lists
them until then. `pnpm run check:server-catalogues` keeps `i18n/en.json` equal to the code and
each other catalogue to its English.

It is a family of value types, not a domain trait: it has no rules a host must keep, no contract a
host binds, no conformance suite and nothing to graft. It was published before as
`@reventlessdev/trait-energy`, namespace `TraitEnergy`; the modules are now `ValuesEnergy.*`.

The tests run from the repo root: `pnpm run test:file values/energy`.
