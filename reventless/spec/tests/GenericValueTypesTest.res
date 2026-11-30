open JestGlobals

// The generic value types: each rule refused with its own rule id, each lenient
// form, and a person's name in the scripts people write it in.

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

/** The rule a schema refuses a JSON value by, read from the decode error. */
let schemaRule = (json: JSON.t, schema: S.t<'a>): option<string> =>
  switch json->S.parseOrThrow(~to=schema) {
  | _ => None
  | exception e => Semantic.refusalOf(e)->Option.map(r => r.rule)
  }

describe("Name", () => {
  testSync("takes a name in its stored form", () =>
    expect(Name.fromString("Vienna North")->valueOf)->toEqual(Some("Vienna North"))
  )
  testSync("refuses each rule by its id", () =>
    expect(
      [
        "",
        "Two\nlines",
        "Bell\u0007",
        " Vienna",
        "Vienna  North",
        "x"->String.repeat(201),
      ]->Array.map(raw => Name.fromString(raw)->ruleOf),
    )->toEqual([
      Some("name.empty"),
      Some("name.oneLine"),
      Some("name.control"),
      Some("name.normalized"),
      Some("name.normalized"),
      Some("name.tooLong"),
    ])
  )
  testSync("counts characters, not UTF-16 units", () =>
    expect(Name.fromString("😀"->String.repeat(200))->ruleOf)->toEqual(None)
  )
  testSync("a typed name is trimmed and its spaces collapsed", () =>
    expect(Name.fromInput("  Vienna \t North ")->valueOf)->toEqual(Some("Vienna North"))
  )
  testSync("the schema refuses by the same rule", () =>
    expect(JSON.Encode.string("")->schemaRule(Name.schema))->toEqual(Some("name.empty"))
  )
  testSync("a reason never quotes the value", () =>
    expect(
      switch Name.fromString(" Secret ") {
      | Error({reason}) => reason->String.includes("Secret")
      | Ok(_) => true
      },
    )->toBe(false)
  )
})

describe("PersonName", () => {
  // Names from several scripts, and the shapes a stricter rule gets wrong: one
  // name only, a family name first, an apostrophe, a hyphen, a joiner.
  let names = [
    "Ada Lovelace",
    "Zoë Ångström-Ölund",
    "Seán Ó Briain",
    "N'Golo Kanté",
    "毛泽东",
    "김연아",
    "Владимир Набоков",
    "Αριστοτέλης",
    "محمد عبد الله",
    "דוד בן־גוריון",
    "अमिताभ बच्चन",
    "นายสมชาย ใจดี",
    "Nguyễn Thị Minh Khai",
    "Sukarno",
    "X Æ A-12",
    "می‌خواهم",
  ]
  testSync("takes names from many scripts", () =>
    expect(names->Array.filter(n => PersonName.fromString(n)->Result.isError))->toEqual([])
  )
  testSync("refuses only what is empty, too long or holds a control character", () =>
    expect(
      ["", "Ada\u0000", "x"->String.repeat(201)]->Array.map(
        raw => PersonName.fromString(raw)->ruleOf,
      ),
    )->toEqual([Some("personName.empty"), Some("personName.control"), Some("personName.tooLong")])
  )
  testSync("composes accents from what a person typed", () =>
    expect(PersonName.fromInput("Zoë ")->valueOf)->toEqual(Some("Zoë"))
  )
})

describe("LongText", () => {
  testSync("allows lines and tabs, and an empty text", () =>
    expect(
      ["First line\nsecond\tline", ""]->Array.map(raw => LongText.fromString(raw)->Result.isOk),
    )->toEqual([true, true])
  )
  testSync("refuses another control character, and a text over its bound", () =>
    expect((
      LongText.fromString("Bell\u0007")->ruleOf,
      LongText.check(~maxLength=5, "Too long")->ruleOf,
    ))->toEqual((Some("text.control"), Some("text.tooLong")))
  )
  testSync("a field's bound is the field's", () =>
    expect(JSON.Encode.string("123456")->schemaRule(LongText.upTo(5)))->toEqual(
      Some("text.tooLong"),
    )
  )
  testSync("typed text has \\n line ends and no space at its ends", () =>
    expect(LongText.fromInput(" one\r\ntwo\r ")->valueOf)->toEqual(Some("one\ntwo"))
  )
})

describe("Count", () => {
  testSync("zero or more", () =>
    expect((Count.fromInt(0)->valueOf, Count.fromInt(-1)->ruleOf))->toEqual((
      Some(0),
      Some("count.atLeast"),
    ))
  )
  testSync("a field may ask for more", () =>
    expect((
      JSON.Encode.int(0)->schemaRule(Count.atLeast(1)),
      JSON.Encode.int(51)->schemaRule(Count.between(3, 50)),
      JSON.Encode.int(3)->schemaRule(Count.between(3, 50)),
    ))->toEqual((Some("count.atLeast"), Some("count.atMost"), None))
  )
  testSync("a typed count", () =>
    expect(
      [" 3 ", "3.0", "3.5", "three"]->Array.map(raw => Count.fromInput(raw)->Result.isOk),
    )->toEqual([true, true, false, false])
  )
  testSync("cannot be taken below zero", () =>
    expect((Count.add(2, 3), Count.subtract(2, 3)->ruleOf))->toEqual((5, Some("count.atLeast")))
  )
})

describe("Probability", () => {
  testSync("0 to 1", () =>
    expect(
      [0.0, 1.0, 1.5, -0.1, Float.Constants.nan]->Array.map(p => Probability.fromFloat(p)->ruleOf),
    )->toEqual([
      None,
      None,
      Some("probability.atMost"),
      Some("probability.atLeast"),
      Some("probability.finite"),
    ])
  )
  testSync("a typed probability", () =>
    expect(
      ["0.4", "0,4", "40 %", "40%", "maybe"]->Array.map(raw => Probability.fromInput(raw)->valueOf),
    )->toEqual([Some(0.4), Some(0.4), Some(0.4), Some(0.4), None])
  )
})

describe("YearMonth", () => {
  testSync("YYYY-MM, month 01 to 12", () =>
    expect(
      ["2026-03", "2026-13", "2026-3", "2026-03-01"]->Array.map(
        raw => YearMonth.fromString(raw)->ruleOf,
      ),
    )->toEqual([
      None,
      Some("yearMonth.pattern"),
      Some("yearMonth.pattern"),
      Some("yearMonth.pattern"),
    ])
  )
  testSync("a typed month", () =>
    expect(
      ["2026-3", "2026/03", " 2026-12 "]->Array.map(raw => YearMonth.fromInput(raw)->valueOf),
    )->toEqual([Some("2026-03"), Some("2026-03"), Some("2026-12")])
  )
  testSync("the month after and before, across a year", () =>
    expect((YearMonth.next("2026-12"), YearMonth.previous("2026-01")))->toEqual((
      "2027-01",
      "2025-12",
    ))
  )
  testSync("the month of a day, and its first day", () =>
    expect((
      YearMonth.ofCalendarDate(CalendarDate.unsafe("2026-03-17")),
      YearMonth.firstDay("2026-03")->CalendarDate.toString,
    ))->toEqual(("2026-03", "2026-03-01"))
  )
})

describe("Language", () => {
  testSync("a well-formed tag in its canonical case", () =>
    expect(
      ["en", "de-AT", "zh-Hant-TW", "de-x-du", "de-at", "de_AT", ""]->Array.map(
        raw => Language.fromString(raw)->ruleOf,
      ),
    )->toEqual([
      None,
      None,
      None,
      None,
      Some("language.case"),
      Some("language.form"),
      Some("language.form"),
    ])
  )
  testSync("a typed tag", () =>
    expect(["de_at", " EN-us "]->Array.map(raw => Language.fromInput(raw)->valueOf))->toEqual([
      Some("de-AT"),
      Some("en-US"),
    ])
  )
  testSync("its base language", () => expect(Language.base("de-AT"))->toBe("de"))
})

describe("the generic types' words", () => {
  let wordsOf = name => {
    let fromStrings =
      Semantic.brandedStrings->Array.find(b => b.moduleName == name)->Option.flatMap(b => b.words)
    switch fromStrings {
    | Some(_) => fromStrings
    | None =>
      Semantic.valueTypes->Array.find(v => v.moduleName == name)->Option.flatMap(v => v.words)
    }
  }
  // The registry holds the English; another language is core's catalogue's
  // (`i18n/<lang>.json`), which `check:server-catalogues` keeps to it.
  testSync("each has its words in English, and in English only", () =>
    expect(
      [
        "Name",
        "PersonName",
        "LongText",
        "Count",
        "Probability",
        "YearMonth",
        "Language",
      ]->Array.filter(
        name =>
          switch wordsOf(name) {
          | Some(words) => words->Dict.keysToArray != ["en"]
          | None => true
          },
      ),
    )->toEqual([])
  )
})
