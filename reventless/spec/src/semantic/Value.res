/**
A value type anyone may declare: a name, a base, rules written as data, a
sample and its words. Core's generic types are made with it, and so is an
extension's or an app's own.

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
  let words = dict{"en": {Reventless.Semantic.one: "site code", other: "site codes"}}
})
// SiteCode.fromValue, SiteCode.fromInput, SiteCode.schema, SiteCode.def
```
*/
open ValueRule

/** A declared value as the platform publishes it. The sample is in the base's
    JSON form. `personal` is said only where it is true. */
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
let declare = (
  ~core: bool=false,
  def: def,
  ~check: JSON.t => result<unit, Semantic.refusal>,
): result<def, string> => {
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

// ── The maker ────────────────────────────────────────────────────────────────

/** What a declaration says: the type the base holds (`string`, `float` or
    `int`), the name, the base, the rules, a sample and the words by language. */
module type Def = {
  type t
  let name: string
  let base: base
  let rules: array<rule>
  let sample: t
  let words: dict<words>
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

module Build = (D: Built) => {
  type t = D.t

  let toJson = (v: t): JSON.t =>
    switch D.base {
    | Text => JSON.String(v->Obj.magic)
    | Number | Whole => JSON.Number(v->Obj.magic)
    }

  let what = whatOf(~name=D.name, ~words=Some(D.words))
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
      words: D.words,
      personal: ?(D.nature == Some(Semantic.Personal) ? Some(true) : None),
    }
    switch declare(~core=D.core, declared, ~check=_ =>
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

/** Core's own types, which may add a rule that cannot be data. */
module MakeCore = (D: CoreDef) => Build({
  include D
  let core = true
})
