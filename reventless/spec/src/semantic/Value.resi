/**
A value type anyone may declare. See `Value.res`.

What is not here stays inside: the maker that may take one of core's names or
a rule that is a function. Core's own types are made in `Core`; an extension or
an app declares with `Make` or `MakePersonal`, whose rules are all data.
*/
/** A declared value as the platform publishes it. The sample is in the base's
    JSON form. `words` holds the English only, under `en`; the other languages
    are the catalogues'. `personal` is said only where it is true. */
type def = {
  name: string,
  base: ValueRule.base,
  rules: array<ValueRule.rule>,
  sample: JSON.t,
  words?: dict<ValueRule.words>,
  personal?: bool,
}

let defSchema: S.t<def>

/** The semantic ids core gives its own types; a declared type never takes one. */
let coreIds: array<string>

/** How a reason names the value: `a site code`, from the English words. */
let whatOf: (~name: string, ~words: option<dict<ValueRule.words>>) => string

/** Check a text against the rules. */
let checkText: (
  ~name: string,
  ~what: string,
  ~sample: string,
  array<ValueRule.rule>,
  string,
) => result<unit, Semantic.refusal>

/** Check a number against the rules. */
let checkNumber: (
  ~name: string,
  ~what: string,
  ~whole: bool,
  array<ValueRule.rule>,
  float,
) => result<unit, Semantic.refusal>

/** A value type as it is declared, checked: a name of its own in lower camel
    case and none of core's, rules that fit the base, each kind once, and a
    sample the rules accept. */
let declare: (def, ~check: JSON.t => result<unit, Semantic.refusal>) => result<def, string>

/** A number as a person typed it: trimmed, a decimal comma read as a point. */
let readNumber: string => option<float>

/** Where a schema keeps the declared type it is of, beside the marker. */
let defId: S.Metadata.Id.t<def>

/** The declared type a schema is of, read through an optional field's wrapper. */
let defOf: S.t<unknown> => option<def>

/** The attribute on a field's type that says it is a declared value whose base
    is text: `@s.matches(SiteCode.schema) @reventless.text SiteCode.t`. The PPX
    reads one file and cannot see the base in another, so codegen writes it. */
let textAttribute: string

/** What a declaration says: the type the base holds (`string`, `float` or
    `int`), the name, the base, the rules, a sample and its English words: one
    value and many. Another language is a catalogue's, `valueType.<name>` in the
    declaring package's `i18n/<lang>.json`, never code. */
module type Def = {
  type t
  let name: string
  let base: ValueRule.base
  let rules: array<ValueRule.rule>
  let sample: t
  let words: ValueRule.words
}

/** What a maker gives. */
module type Made = {
  type t
  let toJson: t => JSON.t
  /** Check a value against the type's rules and `extra`, a field's own. */
  let fromValueWith: (array<ValueRule.rule>, t) => result<t, Semantic.refusal>
  let def: def
  /** Validate a value in its stored form, saying which rule it breaks. */
  let fromValue: t => result<t, Semantic.refusal>
  /** Validate what a person typed. */
  let fromInput: string => result<t, Semantic.refusal>
  /** The schema of a field that adds `extra` to the type's rules. */
  let schemaWith: array<ValueRule.rule> => S.t<t>
  /** The schema of a field of this type. */
  let schema: S.t<t>
  let sample: t
}

/** A value type an extension or an app declares, its rules all data. */
module Make: (D: Def) => (Made with type t = D.t)

/** `Make` for a value about a person: a customer number, an IBAN. */
module MakePersonal: (D: Def) => (Made with type t = D.t)

/** Core's generic types, made with the maker this interface does not show. */
module Core: {
  let nameMaxLength: int
  let nameRules: array<ValueRule.rule>
  let lineCheck: (~id: string, ~what: string, string) => result<string, Semantic.refusal>
  let canonicalLanguage: string => option<string>
  module Name: Made with type t = string
  module PersonName: Made with type t = string
  module LongText: Made with type t = string
  module Count: Made with type t = int
  module Probability: Made with type t = float
  module YearMonth: Made with type t = string
  module Language: Made with type t = string
  /** The seven, as declared. */
  let all: array<def>
}
