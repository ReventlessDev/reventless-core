open JestGlobals

// A value type declared with rules as data: each rule refused by its id, the
// declaration checked, and core's own types made the same way.

let ruleOf = (result: result<'a, Semantic.refusal>): option<string> =>
  switch result {
  | Ok(_) => None
  | Error({rule}) => Some(rule)
  }

let schemaRule = (json: JSON.t, schema: S.t<'a>): option<string> =>
  switch json->S.parseOrThrow(~to=schema) {
  | _ => None
  | exception e => Semantic.refusalOf(e)->Option.map(r => r.rule)
  }

module SiteCode = Value.Make({
  type t = string
  let name = "siteCode"
  let base = ValueRule.Text
  let rules: array<ValueRule.rule> = [
    Pattern("^[A-Z]{2}-[A-Z]{3}-[0-9]{3}$"),
    Normalize([Trim, Upper]),
  ]
  let sample = "AT-VIE-001"
  let words = {Semantic.one: "site code", other: "site codes"}
})

module Iban = Value.MakePersonal({
  type t = string
  let name = "iban"
  let base = ValueRule.Text
  let rules: array<ValueRule.rule> = [
    Normalize([Trim, Upper]),
    Length({min: 15, max: 34}),
    Check(Mod97),
  ]
  let sample = "DE89370400440532013000"
  let words = {Semantic.one: "IBAN", other: "IBANs"}
})

module Tariff = Value.Make({
  type t = string
  let name = "tariff"
  let base = ValueRule.Text
  let rules: array<ValueRule.rule> = [Codes(["day", "night"])]
  let sample = "day"
  let words = {Semantic.one: "tariff", other: "tariffs"}
})

module Seats = Value.Make({
  type t = int
  let name = "seats"
  let base = ValueRule.Whole
  let rules: array<ValueRule.rule> = [Range({min: 1.0, max: 9.0})]
  let sample = 4
  let words = {Semantic.one: "seat count", other: "seat counts"}
})

describe("Value.Make", () => {
  testSync("takes a value its rules accept", () =>
    expect(SiteCode.fromValue("AT-VIE-001"))->toEqual(Ok("AT-VIE-001"))
  )
  testSync("refuses each rule by its id", () =>
    expect([
      SiteCode.fromValue("AT-VIE-1")->ruleOf,
      SiteCode.fromValue("at-vie-001")->ruleOf,
      Tariff.fromValue("noon")->ruleOf,
      Iban.fromValue("DE88370400440532013000")->ruleOf,
      Iban.fromValue("DE89")->ruleOf,
      Seats.fromValue(0)->ruleOf,
      Seats.fromValue(10)->ruleOf,
    ])->toEqual([
      Some("siteCode.pattern"),
      Some("siteCode.normalized"),
      Some("tariff.codes"),
      Some("iban.check"),
      Some("iban.tooShort"),
      Some("seats.atLeast"),
      Some("seats.atMost"),
    ])
  )
  testSync("a typed value is put in its normal form first", () =>
    expect((SiteCode.fromInput(" at-vie-001 "), Seats.fromInput(" 4 ")))->toEqual((
      Ok("AT-VIE-001"),
      Ok(4),
    ))
  )
  testSync("the schema refuses by the same rule, and a field may add its own", () =>
    expect((
      JSON.Encode.string("AT-VIE-1")->schemaRule(SiteCode.schema),
      JSON.Encode.int(8)->schemaRule(Seats.schemaWith([Range({max: 6.0})])),
      JSON.Encode.int(5)->schemaRule(Seats.schemaWith([Range({max: 6.0})])),
    ))->toEqual((Some("siteCode.pattern"), Some("seats.atMost"), None))
  )
  testSync("a reason names the type by its words and never quotes the value", () =>
    switch SiteCode.fromValue("XX-SECRET") {
    | Error({reason}) =>
      expect((reason->String.includes("SECRET"), reason))->toEqual((
        false,
        "a site code is written like AT-VIE-001",
      ))
    | Ok(_) => expect("accepted")->toBe("refused")
    }
  )
  testSync("the marker carries the rules, and a personal type its nature", () =>
    expect((
      Semantic.get(SiteCode.schema)->Option.flatMap(s => s.rules),
      Semantic.isPersonal(Iban.schema),
      Semantic.isPersonal(SiteCode.schema),
    ))->toEqual((Some(SiteCode.def.rules), true, false))
  )
  testSync("the declaration rides on the schema, as the platform publishes it", () =>
    expect((
      Value.defOf(S.option(SiteCode.schema)->S.castToUnknown)->Option.map(d => d.name),
      Iban.def.personal,
      Seats.def.sample,
    ))->toEqual((Some("siteCode"), Some(true), JSON.Encode.int(4)))
  )
})

describe("Value.declare", () => {
  let declared = (def: Value.def) => Value.declare(def, ~check=_ => Ok())->Result.isOk
  let text = (~name="siteCode", rules): Value.def => {
    name,
    base: Text,
    rules,
    sample: JSON.Encode.string("AT"),
  }
  testSync("takes a declaration that makes sense", () =>
    expect(declared(text([Length({max: 4})])))->toBe(true)
  )
  testSync("refuses one that does not", () =>
    expect([
      declared(text(~name="Site code", [])),
      declared(text(~name="email", [])),
      declared(text([Range({min: 0.0})])),
      declared({...text([Pattern("^\\d+$")]), base: Whole, sample: JSON.Encode.int(1)}),
      declared(text([Length({max: 4}), Length({max: 2})])),
      declared(text([Pattern("(")])),
      declared(text([Length({min: 3, max: 2})])),
      declared(text([Codes(["a", "a"])])),
      declared({...text([]), sample: JSON.Encode.int(1)}),
    ])->toEqual([false, false, false, false, false, false, false, false, false])
  )
  testSync("refuses a sample its own rules refuse", () =>
    expect(
      Value.declare(
        text([Length({max: 1})]),
        ~check=_ => Semantic.refuse(~rule="siteCode.tooLong", "too long"),
      )->Result.isOk,
    )->toBe(false)
  )
})

describe("the checksums", () => {
  testSync("mod 97, Luhn and the GTIN digit", () =>
    expect([
      ValueRule.passes("GB82WEST12345698765432", Mod97),
      ValueRule.passes("GB82WEST12345698765433", Mod97),
      ValueRule.passes("79927398713", Luhn),
      ValueRule.passes("79927398710", Luhn),
      ValueRule.passes("4006381333931", GtinDigit),
      ValueRule.passes("4006381333932", GtinDigit),
    ])->toEqual([true, false, true, false, true, false])
  )
})

describe("the JSON Schema of the rules", () => {
  testSync("JSON Schema's keywords, the tightest bound, and the two extensions", () =>
    expect(
      ValueRule.toJsonSchema([
        Pattern("^[A-Z]+$"),
        Length({min: 1, max: 200}),
        Length({max: 50}),
        Normalize([Trim]),
        Check(Luhn),
      ])->Dict.fromArray,
    )->toEqual(
      dict{
        "pattern": JSON.Encode.string("^[A-Z]+$"),
        "minLength": JSON.Encode.int(1),
        "maxLength": JSON.Encode.int(50),
        "x-reventless-normalize": JSON.Encode.array([JSON.Encode.string("trim")]),
        "x-reventless-check": JSON.Encode.string("luhn"),
      },
    )
  )
})

describe("core's generic types are made in Value.Core", () => {
  // Their words are said once in the module and once in the registry a tool
  // reads; the two agree.
  let registered = (moduleName: string) =>
    switch Semantic.brandedStrings->Array.find(b => b.moduleName == moduleName) {
    | Some(b) => b.words
    | None =>
      Semantic.valueTypes->Array.find(v => v.moduleName == moduleName)->Option.flatMap(v => v.words)
    }
  testSync("each publishes its declaration, with the registry's words", () =>
    expect(
      [
        ("Name", Name.def),
        ("PersonName", PersonName.def),
        ("LongText", LongText.def),
        ("Count", Count.def),
        ("Probability", Probability.def),
        ("YearMonth", YearMonth.def),
        ("Language", Language.def),
      ]->Array.filter(((moduleName, def)) => registered(moduleName) != def.words),
    )->toEqual([])
  )
  testSync("each gives its words in English only; other languages are catalogues", () =>
    expect(
      Value.Core.all->Array.map(d => d.words->Option.mapOr([], Dict.keysToArray))->Array.flat,
    )->toEqual(Array.make(~length=7, "en"))
  )
  testSync("a person's name is personal by its declaration", () =>
    expect((PersonName.def.personal, Name.def.personal))->toEqual((Some(true), None))
  )
  testSync("a count field's bound is in its marker", () =>
    expect(Semantic.get(Count.atLeast(1))->Option.flatMap(s => s.rules))->toEqual(
      Some([ValueRule.Range({min: 0.0}), Range({min: 1.0})]),
    )
  )
})

// The maker that may take one of core's names, or a rule that is a function,
// is not part of the module's interface: an extension cannot call it.
@val external testAsync: (string, unit => promise<unit>) => unit = "test"
type matcher
@val external expectRaw: 'a => matcher = "expect"
@send external toEqualRaw: (matcher, 'a) => unit = "toEqual"

let exportedNames: unit => promise<array<string>> = %raw(`
  async () => Object.keys(await import("../src/semantic/Value.res.mjs")).sort()
`)

describe("only core makes a type with core's names", () => {
  testAsync("the module exports no maker but Make and MakePersonal", async () => {
    let names = await exportedNames()
    expectRaw((
      ["Build", "MakeCore", "declareAs"]->Array.filter(n => names->Array.includes(n)),
      ["Make", "MakePersonal", "Core", "declare"]->Array.every(n => names->Array.includes(n)),
    ))->toEqualRaw(([], true))
  })
  testSync("an extension's type with one of core's names fails where it is made", () => {
    let made = try {
      module Count = Value.Make({
        type t = int
        let name = "count"
        let base = ValueRule.Whole
        let rules: array<ValueRule.rule> = []
        let sample = -1
        let words = {Semantic.one: "count", other: "counts"}
      })
      Some(Count.def.name)
    } catch {
    | JsExn(_) => None
    }
    expect(made)->toEqual(None)
  })
  testSync("core's own types are still core's", () =>
    expect((Name.def == Value.Core.Name.def, Count.fromInt(-1)->ruleOf))->toEqual((
      true,
      Some("count.atLeast"),
    ))
  )
})
