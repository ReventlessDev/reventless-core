open JestGlobals

// The energy and charging types: each rule refused by its id, what a person
// types, their English words, and the layer rule.

module Semantic = Reventless.Semantic
module Value = Reventless.Value

let ruleOf = (result: result<'a, Semantic.refusal>): option<string> =>
  switch result {
  | Ok(_) => None
  | Error({rule}) => Some(rule)
  }

let valueOf = (result: result<'a, Semantic.refusal>): option<'a> =>
  switch result {
  | Ok(v) => Some(v)
  | Error(_) => None
  }

let schemaRule = (json: JSON.t, schema: S.t<'a>): option<string> =>
  switch json->S.parseOrThrow(~to=schema) {
  | _ => None
  | exception e => Semantic.refusalOf(e)->Option.map(r => r.rule)
  }

describe("EvseId", () => {
  testSync("takes the eMI3 form, with or without separators", () =>
    expect(
      ["AT*ABC*E1234*1", "DEABCE1234", "NL*A1B*E12AB*34"]->Array.map(
        v => EvseId.fromValue(v)->valueOf,
      ),
    )->toEqual([Some("AT*ABC*E1234*1"), Some("DEABCE1234"), Some("NL*A1B*E12AB*34")])
  )
  testSync("refuses each rule by its id", () =>
    expect(
      ["at*abc*e1234*1", " AT*ABC*E1234*1", "AT*ABC*1234", "A*ABC*E1", "AT*ABC*E"]->Array.map(
        v => EvseId.fromValue(v)->ruleOf,
      ),
    )->toEqual([
      Some("evseId.normalized"),
      Some("evseId.normalized"),
      Some("evseId.pattern"),
      Some("evseId.pattern"),
      Some("evseId.pattern"),
    ])
  )
  testSync("puts what a person types in capitals, trimmed", () =>
    expect(EvseId.fromInput(" at*abc*e1234*1 ")->valueOf)->toEqual(Some("AT*ABC*E1234*1"))
  )
  testSync("says why without quoting the value", () =>
    switch EvseId.fromValue("XX*1") {
    | Error({reason}) =>
      expect((reason, reason->String.includes("XX*1")))->toEqual((
        "an EVSE id is written like AT*ABC*E1234*1",
        false,
      ))
    | Ok(_) => expect("accepted")->toEqual("refused")
    }
  )
  testSync("a field's decode refuses by the rule", () =>
    expect(schemaRule(JSON.String("AT*ABC*1234"), EvseId.schema))->toEqual(Some("evseId.pattern"))
  )
})

describe("ChargePointId", () => {
  testSync("takes an OCPP identity, its case kept", () =>
    expect(
      ["VIE-NORTH-01", "cp_7", "a.b:c+d|e@f=g*h"]->Array.map(
        v => ChargePointId.fromValue(v)->valueOf,
      ),
    )->toEqual([Some("VIE-NORTH-01"), Some("cp_7"), Some("a.b:c+d|e@f=g*h")])
  )
  testSync("refuses each rule by its id", () =>
    expect(
      ["", " CP1", "CP 1", "CP/1", "C"->String.repeat(49)]->Array.map(
        v => ChargePointId.fromValue(v)->ruleOf,
      ),
    )->toEqual([
      Some("chargePointId.empty"),
      Some("chargePointId.normalized"),
      Some("chargePointId.pattern"),
      Some("chargePointId.pattern"),
      Some("chargePointId.tooLong"),
    ])
  )
  testSync("takes 48 characters", () =>
    expect(ChargePointId.fromValue("C"->String.repeat(48))->ruleOf)->toEqual(None)
  )
  testSync("trims what a person types", () =>
    expect(ChargePointId.fromInput("  CP-1 ")->valueOf)->toEqual(Some("CP-1"))
  )
})

describe("MeterReading", () => {
  testSync("takes zero and up", () =>
    expect([0.0, 1228.3]->Array.map(v => MeterReading.fromValue(v)->valueOf))->toEqual([
      Some(0.0),
      Some(1228.3),
    ])
  )
  testSync("refuses a negative reading", () =>
    expect(MeterReading.fromValue(-0.1)->ruleOf)->toEqual(Some("meterReading.atLeast"))
  )
  testSync("reads a decimal comma", () =>
    expect(MeterReading.fromInput(" 1228,3 ")->valueOf)->toEqual(Some(1228.3))
  )
  testSync("the energy between two readings", () =>
    expect(MeterReading.delivered(~earlier=1228.3, ~later=1240.7)->valueOf)->toEqual(Some(12.4))
  )
  testSync("refuses a register that went back, quoting neither number", () =>
    switch MeterReading.delivered(~earlier=1240.7, ~later=1228.3) {
    | Error({rule, reason}) =>
      expect((rule, reason->String.includes("1240"), reason->String.includes("1228")))->toEqual((
        "meterReading.wentBack",
        false,
        false,
      ))
    | Ok(_) => expect("accepted")->toEqual("refused")
    }
  )
  testSync("refuses a reading that is no reading", () =>
    expect(MeterReading.delivered(~earlier=-1.0, ~later=2.0)->ruleOf)->toEqual(
      Some("meterReading.atLeast"),
    )
  )
})

describe("the family", () => {
  // The German is the package's `i18n/de.json`, which `check:server-catalogues`
  // keeps to this English.
  testSync("each has its words in English, and in English only", () =>
    expect(
      EnergyValues.all->Array.map(
        d => (
          d.name,
          d.words->Option.mapOr([], Dict.keysToArray),
          d.words->Option.flatMap(w => w->Dict.get("en"))->Option.map(w => w.one),
        ),
      ),
    )->toEqual([
      ("evseId", ["en"], Some("EVSE id")),
      ("chargePointId", ["en"], Some("charge point id")),
      ("meterReading", ["en"], Some("meter reading")),
    ])
  )
  testSync("none is personal, and none takes a name core ships", () =>
    expect(
      EnergyValues.all->Array.map(d => (d.personal, Value.coreIds->Array.includes(d.name))),
    )->toEqual([(None, false), (None, false), (None, false)])
  )
  testSync("a field's schema says the type it is of", () =>
    expect(
      [EvseId.schema, ChargePointId.schema]->Array.map(
        s => s->S.castToUnknown->Value.defOf->Option.map(d => d.name),
      ),
    )->toEqual([Some("evseId"), Some("chargePointId")])
  )
  testSync("cannot redefine one of core's types", () =>
    expect(
      Value.declare(
        {
          name: "email",
          base: Text,
          rules: [Pattern("^.+$")],
          sample: JSON.String("a@b.c"),
        },
        ~check=_ => Ok(),
      )->Result.isError,
    )->toEqual(true)
  )
})
