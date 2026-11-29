/**
Marks a `string` field as a language: a person's preferred language, the
language a text is written in.

## The rule

A well-formed BCP 47 tag in its canonical case: `en`, `de-AT`, `zh-Hant-TW`,
and a register such as `de-x-du`, the form the catalogues use. The tag's form
is checked, not a list of languages: every well-formed tag is somebody's
language, and a list would refuse the ones it forgot.

`fromInput` takes what a person typed: `"de_at"` becomes `de-AT`.

@example
```rescript
@schema type command =
  | ChooseLanguage({
      driverId: @s.matches(DcbTag.string) string,
      language: Reventless.Language.t,
    })
```
*/
/** The tag's representation. Transparent `string`; see `Name.t`. */
type t = string

external unsafe: string => t = "%identity"
external toString: t => string = "%identity"

/** The canonical form of a tag, if it is a well-formed one. */
let canonical = (raw: string): option<string> =>
  switch Intl.getCanonicalLocalesExn(raw) {
  | [tag] => Some(tag)
  | _ => None
  | exception _ => None
  }

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.language
  let base = ValueRule.Text
  let rules = []
  let sample = "en"
  let words = dict{
    "en": {Semantic.one: "language", other: "languages"},
    "de": {one: "Sprache", other: "Sprachen"},
  }
  let nature = None
  // A tag's form is BCP 47's grammar, which is not one pattern.
  let check = (raw: string): result<t, Semantic.refusal> =>
    switch canonical(raw) {
    | Some(tag) if tag == raw => Ok(raw)
    | Some(_) =>
      Semantic.refuse(
        ~rule=`${name}.case`,
        "a language tag is written in its canonical case, as in de-AT",
      )
    | None => Semantic.refuse(~rule=`${name}.form`, "a language is a BCP 47 tag, as in en or de-AT")
    }
})

/** The declared type, as the platform publishes it. */
let def = V.def

/** Validate a tag in its stored form, saying which rule it breaks. */
let fromString = V.fromValue

/** Validate a tag as a person typed it: trimmed, `_` read as `-`, and put in
    its canonical case. */
let fromInput = (raw: string): result<t, Semantic.refusal> => {
  let typed = raw->String.trim->String.replaceAll("_", "-")
  fromString(canonical(typed)->Option.getOr(typed))
}

/** The sury schema for a language field. Write the field's type as
    `Reventless.Language.t` and sury-ppx resolves it. */
let schema: S.t<t> = V.schema

/** The language without its region or script: `de-AT` is `de`. */
let base = (tag: t): t => tag->String.split("-")->Array.get(0)->Option.getOr(tag)
