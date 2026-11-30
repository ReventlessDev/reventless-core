/**
A value type anyone may declare: a name, a base, rules written as data, a
sample and its English words. Core's generic types are made with it, and so is
an extension's or an app's own.

The words in code are English only, the text a deployment with no catalogue
still shows. Every other language is a catalogue's: the package that declares
the types ships `i18n/<lang>.json` under the key `valueType.<name>`
(`Catalogue.valueTypeKey`), and a deployment lists it among its catalogue
sources.

The rules (`ValueRule.rule`) are data, so the JSON Schema states them and a form
applies them as a person types. A refusal names the rule it broke
(`siteCode.pattern`) and says why without quoting the value.

The value is transparent: `t` is the base's own type, so typing a field changes
nothing stored.

@example
```rescript
module SiteCode = Reventless.Value.Make({
  type t = string
  let name = "siteCode"
  let base = Reventless.ValueRule.Text
  let rules = [Reventless.ValueRule.Pattern("^[A-Z]{2}-[A-Z]{3}-[0-9]{3}$"), Normalize([Trim, Upper])]
  let sample = "AT-VIE-001"
  let words = {Reventless.Semantic.one: "site code", other: "site codes"}
})
// SiteCode.fromValue, SiteCode.fromInput, SiteCode.schema, SiteCode.def
```
*/
open ValueRule

/** A declared value as the platform publishes it. The sample is in the base's
    JSON form. `words` holds the English only, under `en`; the other languages
    are the catalogues'. `personal` is said only where it is true. */
@schema
type def = {
  name: string,
  base: base,
  rules: array<rule>,
  sample: JSON.t,
  words?: dict<words>,
  personal?: bool,
}

/** The semantic ids core gives its own types; a declared type never takes one. */
let coreIds = [
  ...Semantic.brandedStrings->Array.map(b => b.id),
  Semantic.Id.money,
  Semantic.Id.dateRange,
  Semantic.Id.geoPoint,
  Semantic.Id.duration,
  Semantic.Id.percent,
  Semantic.Id.bytes,
  Semantic.Id.count,
  Semantic.Id.probability,
  Semantic.Id.quantity,
  Semantic.Id.pricePerUnit,
  Semantic.Id.geolocation,
  Semantic.Id.identity,
  Semantic.Id.reference,
  Semantic.Id.offload,
  Semantic.Id.captionedImage,
  Semantic.Id.lifecycleTrail,
  "currency",
]

// ── Refusing ─────────────────────────────────────────────────────────────────

/** How a reason names the value: `a site code`, from the English words. */
let whatOf = (~name: string, ~words: option<dict<words>>): string => {
  let one = words->Option.flatMap(w => w->Dict.get("en"))->Option.mapOr(name, w => w.one)
  let article = /^[aeiouAEIOU]/->RegExp.test(one) ? "an" : "a"
  `${article} ${one}`
}

let count = (n: int): string => n->Int.toString

let number = (n: float): string => n->Float.toString

let normalWords = (kind: normalize): string =>
  switch kind {
  | Trim => "with no spaces at its ends"
  | CollapseSpaces => "with no two spaces in a row"
  | Upper => "in capitals"
  | Lower => "in small letters"
  | LineEnds => "with each line ending in a line feed"
  | Compose => "with its accents composed"
  }

/** Check a text against the rules, in the order a person fixes them: its
    form first, then its length, then what it must match. */
let checkText = (
  ~name: string,
  ~what: string,
  ~sample: string,
  rules: array<rule>,
  raw: string,
): result<unit, Semantic.refusal> => {
  let refuse = (suffix, reason) => Semantic.refuse(~rule=`${name}.${suffix}`, reason)
  let characters = raw->Semantic.characterCount
  let normalized = rules->Array.findMap(r =>
    switch r {
    | Normalize(kinds) =>
      let strict = kinds->Array.filter(k => k != Compose)
      normalizeText(raw, strict) == raw
        ? None
        : Some(
            refuse(
              "normalized",
              `${what} is written ${strict->Array.map(normalWords)->Array.join(", ")}`,
            ),
          )
    | _ => None
    }
  )
  let failed = rules->Array.reduce(normalized, (found, r) =>
    switch found {
    | Some(_) => found
    | None =>
      switch r {
      | Length({?min}) if characters == 0 && min->Option.getOr(0) > 0 =>
        Some(refuse("empty", `${what} is not empty`))
      | Length({min: ?Some(min)}) if characters < min =>
        Some(refuse("tooShort", `${what} is at least ${count(min)} characters`))
      | Length({max: ?Some(max)}) if characters > max =>
        Some(refuse("tooLong", `${what} is at most ${count(max)} characters`))
      | Pattern(p) if !(RegExp.fromString(p, ~flags="u")->RegExp.test(raw)) =>
        Some(refuse("pattern", `${what} is written like ${sample}`))
      | Codes(codes) if !(codes->Array.includes(raw)) =>
        Some(
          refuse(
            "codes",
            codes->Array.length <= 12
              ? `${what} is one of ${codes->Array.join(", ")}`
              : `${what} is one of its codes`,
          ),
        )
      | Check(c) if !passes(raw, c) =>
        Some(refuse("check", `${what} has check digits that do not add up`))
      | _ => None
      }
    }
  )
  switch failed {
  | Some(refusal) => refusal
  | None => Ok()
  }
}

/** Check a number against the rules: finite, whole where the base says so,
    and in its range. */
let checkNumber = (
  ~name: string,
  ~what: string,
  ~whole: bool,
  rules: array<rule>,
  raw: float,
): result<unit, Semantic.refusal> => {
  let refuse = (suffix, reason) => Semantic.refuse(~rule=`${name}.${suffix}`, reason)
  if !Float.isFinite(raw) {
    refuse("finite", `${what} is a finite number`)
  } else if whole && !(Float.isFinite(raw) && Math.floor(raw) == raw) {
    refuse("whole", `${what} is a whole number`)
  } else {
    let failed = rules->Array.findMap(r =>
      switch r {
      | Range({min: ?Some(min)}) if raw < min =>
        Some(refuse("atLeast", `${what} is at least ${number(min)}`))
      | Range({max: ?Some(max)}) if raw > max =>
        Some(refuse("atMost", `${what} is at most ${number(max)}`))
      | _ => None
      }
    )
    switch failed {
    | Some(refusal) => refusal
    | None => Ok()
    }
  }
}

// ── Declaring one ────────────────────────────────────────────────────────────

let textOnly = (rule: rule): bool =>
  switch rule {
  | Pattern(_) | Length(_) | Codes(_) | Normalize(_) | Check(_) => true
  | Range(_) => false
  }

let isName = (name: string): bool => /^[a-z][A-Za-z0-9]*$/->RegExp.test(name)

let sampleFits = (base: base, sample: JSON.t): bool =>
  switch (base, sample) {
  | (Text, JSON.String(_)) => true
  | (Number, JSON.Number(n)) => Float.isFinite(n)
  | (Whole, JSON.Number(n)) => Float.isFinite(n) && Math.floor(n) == n
  | _ => false
  }

/** A rule's own sense: a pattern that compiles, bounds in order, codes that
    are some and each once. */
let ruleProblem = (rule: rule): option<string> =>
  switch rule {
  | Pattern(p) =>
    switch RegExp.fromString(p, ~flags="u") {
    | _ => None
    | exception _ => Some(`the pattern ${p} is not a regular expression`)
    }
  | Length({?min, ?max}) =>
    switch (min, max) {
    | (None, None) => Some("a length names a least or a most")
    | (Some(min), _) if min < 0 => Some("a length is not below zero")
    | (Some(min), Some(max)) if min > max => Some("a length's least is above its most")
    | _ => None
    }
  | Range({?min, ?max}) =>
    switch (min, max) {
    | (None, None) => Some("a range names a least or a most")
    | (Some(min), Some(max)) if min > max => Some("a range's least is above its most")
    | _ => None
    }
  | Codes([]) => Some("a closed set needs at least one code")
  | Codes(codes) =>
    codes->Array.someWithIndex((c, i) => codes->Array.indexOf(c) != i)
      ? Some("a closed set names each code once")
      : None
  | Normalize([]) => Some("a normal form names at least one change")
  | Normalize(_) | Check(_) => None
  }

/** A value type as it is declared, checked: a name of its own in lower camel
    case (none of core's unless it is core's), rules that fit the base, each
    kind once, and a sample the rules accept. */
let declareAs = (~core: bool, def: def, ~check: JSON.t => result<unit, Semantic.refusal>): result<
  def,
  string,
> => {
  let kinds = def.rules->Array.map(kindOf)
  let twice = kinds->Array.filterWithIndex((k, i) => kinds->Array.indexOf(k) != i)
  if !isName(def.name) {
    Error(`a value type's name is a word in lower camel case, as in siteCode, got "${def.name}"`)
  } else if !core && coreIds->Array.includes(def.name) {
    Error(
      `"${def.name}" is a value type core ships; a declared type never redefines one, since ` ++ `that would change what stored values mean. Use core's, or give this type another name.`,
    )
  } else if def.base != Text && def.rules->Array.some(textOnly) {
    Error(`the value type "${def.name}" is a number; only a range applies to it`)
  } else if def.base == Text && def.rules->Array.some(r => !textOnly(r)) {
    Error(`the value type "${def.name}" is text; a range applies only to a number`)
  } else if twice->Array.length > 0 {
    Error(`the value type "${def.name}" names the rule ${twice->Array.join(", ")} twice`)
  } else {
    switch def.rules->Array.findMap(ruleProblem) {
    | Some(problem) => Error(`the value type "${def.name}": ${problem}`)
    | None =>
      if !sampleFits(def.base, def.sample) {
        Error(
          `the sample of "${def.name}" is not ${def.base == Text ? "text" : "a number"}${def.base ==
              Whole
              ? " that is whole"
              : ""}`,
        )
      } else {
        switch check(def.sample) {
        | Ok() => Ok(def)
        | Error({reason}) => Error(`the sample of "${def.name}" breaks its own rule: ${reason}`)
        }
      }
    }
  }
}

let declare = (def: def, ~check): result<def, string> => declareAs(~core=false, def, ~check)

/** A number as a person typed it: trimmed, a decimal comma read as a point. */
let readNumber = (raw: string): option<float> => {
  let typed = raw->String.trim->String.replaceAll(",", ".")
  RegExp.test(/^[+-]?(\d+\.?\d*|\.\d+)$/, typed) ? typed->Float.fromString : None
}

// ── The schema ───────────────────────────────────────────────────────────────

/** Where a schema keeps the declared type it is of, beside the marker. */
let defId: S.Metadata.Id.t<def> = S.Metadata.Id.make(~namespace="reventless", ~name="value")

/** The declared type a schema is of, read through an optional field's wrapper. */
let rec defOf = (schema: S.t<unknown>): option<def> =>
  switch S.Metadata.get(schema, ~id=defId) {
  | Some(_) as found => found
  | None => schema->Semantic.unwrapOptional->Option.flatMap(defOf)
  }

/** The attribute on a field's type that says it is a declared value whose base
    is text: `@s.matches(SiteCode.schema) @reventless.text SiteCode.t`. The PPX
    reads one file and cannot see the base in another, so codegen writes it. */
let textAttribute = "reventless.text"

// ── The maker ────────────────────────────────────────────────────────────────

/** What a declaration says: the type the base holds (`string`, `float` or
    `int`), the name, the base, the rules, a sample and its English words. */
module type Def = {
  type t
  let name: string
  let base: base
  let rules: array<rule>
  let sample: t
  let words: words
}

/** A declaration with what only core's own types say: a rule that cannot be
    data (`check`, run after the data rules) and the value's nature. An
    extension or an app declares with `Make` or `MakePersonal`, whose rules
    are all data, so any client can apply every one. */
module type CoreDef = {
  include Def
  let nature: option<Semantic.nature>
  let check: t => result<t, Semantic.refusal>
}

module type Built = {
  include CoreDef
  let core: bool
}

/** What a maker gives. */
module type Made = {
  type t
  let toJson: t => JSON.t
  let fromValueWith: (array<rule>, t) => result<t, Semantic.refusal>
  let def: def
  let fromValue: t => result<t, Semantic.refusal>
  let fromInput: string => result<t, Semantic.refusal>
  let schemaWith: array<rule> => S.t<t>
  let schema: S.t<t>
  let sample: t
}

module Build = (D: Built) => {
  type t = D.t

  let toJson = (v: t): JSON.t =>
    switch D.base {
    | Text => JSON.String(v->Obj.magic)
    | Number | Whole => JSON.Number(v->Obj.magic)
    }

  // Published by language, as before; code gives the English only.
  let words = dict{"en": D.words}
  let what = whatOf(~name=D.name, ~words=Some(words))
  let sampleText = switch D.base {
  | Text => D.sample->Obj.magic
  | Number | Whole => D.sample->toJson->JSON.stringify
  }

  /** Check a value against the type's rules and `extra`, a field's own. */
  let fromValueWith = (extra: array<rule>, v: t): result<t, Semantic.refusal> => {
    let rules = D.rules->Array.concat(extra)
    let data = switch D.base {
    | Text => checkText(~name=D.name, ~what, ~sample=sampleText, rules, v->Obj.magic)
    | Number => checkNumber(~name=D.name, ~what, ~whole=false, rules, v->Obj.magic)
    | Whole => checkNumber(~name=D.name, ~what, ~whole=true, rules, v->Obj.magic)
    }
    data->Result.flatMap(() => D.check(v))
  }

  let def: def = {
    let declared = {
      name: D.name,
      base: D.base,
      rules: D.rules,
      sample: toJson(D.sample),
      words,
      personal: ?(D.nature == Some(Semantic.Personal) ? Some(true) : None),
    }
    switch declareAs(~core=D.core, declared, ~check=_ =>
      fromValueWith([], D.sample)->Result.map(_ => ())
    ) {
    | Ok(def) => def
    | Error(reason) => JsError.throwWithMessage(reason)
    }
  }

  /** Validate a value in its stored form, saying which rule it breaks. */
  let fromValue = (v: t): result<t, Semantic.refusal> => fromValueWith([], v)

  /** Validate what a person typed: a text put in its normal form, a number read
      with a decimal comma or point. */
  let fromInput = (raw: string): result<t, Semantic.refusal> =>
    switch D.base {
    | Text =>
      let kinds = D.rules->Array.flatMap(r =>
        switch r {
        | Normalize(kinds) => kinds
        | _ => []
        }
      )
      fromValue(normalizeText(raw, kinds)->Obj.magic)
    | Number =>
      switch readNumber(raw) {
      | Some(n) => fromValue(n->Obj.magic)
      | None => Semantic.refuse(~rule=`${D.name}.number`, `${what} is a number`)
      }
    | Whole =>
      let typed = raw->String.trim
      switch typed->Float.fromString {
      | Some(n) if /^[+-]?\d+(\.0*)?$/->RegExp.test(typed) =>
        n > 2147483647.0 || n < -2147483648.0
          ? Semantic.refuse(~rule=`${D.name}.tooLarge`, `${what} is at most 2147483647`)
          : fromValue(n->Float.toInt->Obj.magic)
      | _ => Semantic.refuse(~rule=`${D.name}.whole`, `${what} is a whole number`)
      }
    }

  let baseSchema: S.t<t> = switch D.base {
  | Text => S.string->Obj.magic
  | Number => S.float->Obj.magic
  | Whole => S.int->Obj.magic
  }

  /** The schema of a field that adds `extra` to the type's rules: a bound of its
      own (`Length({max: 500})`, `Range({min: 1.0})`). */
  let schemaWith = (extra: array<rule>): S.t<t> =>
    baseSchema
    ->Semantic.refinedBy(
      ~id=D.name,
      ~nature=?D.nature,
      ~rules=D.rules->Array.concat(extra),
      ~check=v => fromValueWith(extra, v),
    )
    ->S.Metadata.set(~id=defId, def)

  /** The schema of a field of this type. */
  let schema: S.t<t> = schemaWith([])

  let sample: t = D.sample
}

/** A value type an extension or an app declares, its rules all data. */
module Make = (D: Def) => Build({
  include D
  let nature = None
  let check = v => Ok(v)
  let core = false
})

/** `Make` for a value about a person: a customer number, an IBAN. A log line
    withholds it, as it does an email. */
module MakePersonal = (D: Def) => Build({
  include D
  let nature = Some(Semantic.Personal)
  let check = v => Ok(v)
  let core = false
})

// ── Core's own types ─────────────────────────────────────────────────────────

/** Core's generic types. They are made here, so the maker that may take one of
    core's names and a rule that is a function stays hidden in this module. */
module Core = {
  /** The longest name, in characters. */
  let nameMaxLength = 200

  /** The rules that are data, for a type with a name's shape. */
  let nameRules: array<rule> = [
    Normalize([Trim, CollapseSpaces, Compose]),
    Length({min: 1, max: nameMaxLength}),
  ]

  /** The rule that is not data: one line and no control characters. `id`
      prefixes each rule id (`name.oneLine`), `what` starts each reason. */
  let lineCheck = (~id: string, ~what: string, raw: string): result<string, Semantic.refusal> =>
    if raw->Semantic.hasLineBreak {
      Semantic.refuse(~rule=`${id}.oneLine`, `${what} is one line`)
    } else if raw->Semantic.hasControlCharacter {
      Semantic.refuse(~rule=`${id}.control`, `${what} holds no control characters`)
    } else {
      Ok(raw)
    }

  /** The canonical form of a language tag, if it is a well-formed one. */
  let canonicalLanguage = (raw: string): option<string> =>
    switch Intl.getCanonicalLocalesExn(raw) {
    | [tag] => Some(tag)
    | _ => None
    | exception _ => None
    }

  module Name = Build({
    type t = string
    let name = Semantic.Id.name
    let base = Text
    let rules = nameRules
    let sample = "Example"
    let words = {Semantic.one: "name", other: "names"}
    let nature = None
    let check = lineCheck(~id=name, ~what="a name", ...)
    let core = true
  })

  module PersonName = Build({
    type t = string
    let name = Semantic.Id.personName
    let base = Text
    let rules = nameRules
    let sample = "Ada Example"
    let words = {Semantic.one: "person's name", other: "people's names"}
    let nature = Some(Semantic.Personal)
    let check = lineCheck(~id=name, ~what="a person's name", ...)
    let core = true
  })

  module LongText = Build({
    type t = string
    let name = Semantic.Id.text
    let base = Text
    // The bound is the field's, so the type has none of its own.
    let rules: array<rule> = [Normalize([LineEnds, Trim, Compose])]
    let sample = "An example text."
    let words = {Semantic.one: "text", other: "texts"}
    let nature = None
    let check = raw =>
      raw->Semantic.hasControlCharacter(~allowLines=true)
        ? Semantic.refuse(
            ~rule=`${name}.control`,
            "a text holds no control characters but line breaks and tabs",
          )
        : Ok(raw)
    let core = true
  })

  module Count = Build({
    type t = int
    let name = Semantic.Id.count
    let base = Whole
    let rules: array<rule> = [Range({min: 0.0})]
    let sample = 3
    let words = {Semantic.one: "count", other: "counts"}
    let nature = None
    let check = v => Ok(v)
    let core = true
  })

  module Probability = Build({
    type t = float
    let name = Semantic.Id.probability
    let base = Number
    let rules: array<rule> = [Range({min: 0.0, max: 1.0})]
    let sample = 0.5
    let words = {Semantic.one: "probability", other: "probabilities"}
    let nature = None
    let check = v => Ok(v)
    let core = true
  })

  module YearMonth = Build({
    type t = string
    let name = Semantic.Id.yearMonth
    let base = Text
    let rules: array<rule> = [Pattern("^\\d{4}-(0[1-9]|1[0-2])$")]
    let sample = "2024-01"
    let words = {Semantic.one: "month", other: "months"}
    let nature = None
    let check = v => Ok(v)
    let core = true
  })

  module Language = Build({
    type t = string
    let name = Semantic.Id.language
    let base = Text
    let rules = []
    let sample = "en"
    let words = {Semantic.one: "language", other: "languages"}
    let nature = None
    // A tag's form is BCP 47's grammar, which is not one pattern.
    let check = (raw: string): result<t, Semantic.refusal> =>
      switch canonicalLanguage(raw) {
      | Some(tag) if tag == raw => Ok(raw)
      | Some(_) =>
        Semantic.refuse(
          ~rule=`${name}.case`,
          "a language tag is written in its canonical case, as in de-AT",
        )
      | None =>
        Semantic.refuse(~rule=`${name}.form`, "a language is a BCP 47 tag, as in en or de-AT")
      }
    let core = true
  })

  /** The seven, as declared: what core's catalogue `i18n/en.json` is made from. */
  let all: array<def> = [
    Name.def,
    PersonName.def,
    LongText.def,
    Count.def,
    Probability.def,
    YearMonth.def,
    Language.def,
  ]
}
