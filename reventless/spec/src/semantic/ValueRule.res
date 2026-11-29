/**
The rules of a declared value, written as data.

A rule written as a function runs only in ReScript; a rule written as data runs
wherever the value is entered. Each rule here has its JSON Schema keyword, so a
form, the kit or any client applies it without new code. `Value.Make` declares a
type with them; the marker carries a field's rules to the JSON Schema.
*/
/** What a declared value is on the wire: text, a number, or a whole number. */
@schema
type base = Text | Number | Whole

/** How a value is put in its stored form. `fromInput` applies these; a value
    stored otherwise is refused, except for `Compose`, since two spellings of
    one accent are the same text. */
@schema
type normalize =
  /** No spaces at the ends. */
  | Trim
  /** No two spaces in a row. */
  | CollapseSpaces
  | Upper
  | Lower
  /** Every line ends in `\n`. */
  | LineEnds
  /** Accents composed (NFC). */
  | Compose

/** A named checksum, a closed set the kit implements too. */
@schema
type checksum =
  /** ISO 7064 mod 97-10, as an IBAN: the first four characters moved to the
      end, letters read as 10 to 35, the number modulo 97 is 1. */
  | Mod97
  /** The Luhn digit, as a card number. */
  | Luhn
  /** The GS1 check digit of a GTIN-8, -12, -13 or -14. */
  | GtinDigit

/** One rule. A text's: `Pattern`, `Length`, `Codes`, `Normalize`, `Check`. A
    number's: `Range`. Lengths count characters as people do (code points). */
@schema
type rule =
  /** A regular expression the whole value matches, as JSON Schema's `pattern`. */
  | Pattern(string)
  | Length({min?: int, max?: int})
  | Range({min?: float, max?: float})
  /** One of a closed set. */
  | Codes(array<string>)
  | Normalize(array<normalize>)
  | Check(checksum)

/** A type's name as people say it in one language: for one value and for many. */
@schema
type words = {one: string, other: string}

// ── Normal form ──────────────────────────────────────────────────────────────

let spaces = /[ \t ]+/g

let normalizeOne = (raw: string, kind: normalize): string =>
  switch kind {
  | Trim => raw->String.trim
  | CollapseSpaces => raw->String.replaceRegExp(spaces, " ")
  | Upper => raw->String.toUpperCase
  | Lower => raw->String.toLowerCase
  | LineEnds => raw->String.replaceRegExp(/\r\n?/g, "\n")
  | Compose => raw->String.normalize
  }

/** `raw` in the form the kinds give, applied in a fixed order so a list's
    order never matters. */
let normalizeText = (raw: string, kinds: array<normalize>): string =>
  [Compose, LineEnds, CollapseSpaces, Trim, Upper, Lower]->Array.reduce(raw, (value, kind) =>
    kinds->Array.includes(kind) ? normalizeOne(value, kind) : value
  )

// ── Checksums ────────────────────────────────────────────────────────────────

let digitsOf = (raw: string): option<array<int>> =>
  /^\d+$/->RegExp.test(raw)
    ? Some(raw->String.split("")->Array.map(d => d->Int.fromString->Option.getOr(0)))
    : None

let luhn = (raw: string): bool =>
  switch digitsOf(raw) {
  | Some(digits) if digits->Array.length >= 2 =>
    let sum =
      digits
      ->Array.toReversed
      ->Array.reduceWithIndex(0, (sum, d, i) =>
        sum + (mod(i, 2) == 1 ? d * 2 > 9 ? d * 2 - 9 : d * 2 : d)
      )
    mod(sum, 10) == 0
  | _ => false
  }

let gtinDigit = (raw: string): bool =>
  switch digitsOf(raw) {
  | Some(digits) if [8, 12, 13, 14]->Array.includes(digits->Array.length) =>
    // From the right, the check digit weighs 1, then 3 and 1 in turn.
    let sum =
      digits
      ->Array.toReversed
      ->Array.reduceWithIndex(0, (sum, d, i) => sum + d * (mod(i, 2) == 1 ? 3 : 1))
    mod(sum, 10) == 0
  | _ => false
  }

let mod97 = (raw: string): bool =>
  if !(/^[0-9A-Z]{5,}$/->RegExp.test(raw)) {
    false
  } else {
    let moved = raw->String.slice(~start=4) ++ raw->String.slice(~start=0, ~end=4)
    // Digit by digit, so no number grows past what a float holds exactly.
    let rest =
      moved
      ->String.split("")
      ->Array.reduce(0, (rest, c) => {
        let code = c->String.charCodeAt(0)->Option.getOr(0)
        let value = code >= 65 ? code - 55 : code - 48
        value >= 10 ? mod(rest * 100 + value, 97) : mod(rest * 10 + value, 97)
      })
    rest == 1
  }

let passes = (raw: string, checksum: checksum): bool =>
  switch checksum {
  | Mod97 => mod97(raw)
  | Luhn => luhn(raw)
  | GtinDigit => gtinDigit(raw)
  }

// ── Names on the wire ────────────────────────────────────────────────────────

let baseName = (base: base): string =>
  switch base {
  | Text => "text"
  | Number => "number"
  | Whole => "whole"
  }

let normalizeName = (kind: normalize): string =>
  switch kind {
  | Trim => "trim"
  | CollapseSpaces => "collapseSpaces"
  | Upper => "upper"
  | Lower => "lower"
  | LineEnds => "lineEnds"
  | Compose => "compose"
  }

let checksumName = (checksum: checksum): string =>
  switch checksum {
  | Mod97 => "mod97"
  | Luhn => "luhn"
  | GtinDigit => "gtinDigit"
  }

/** The rule's kind, as a word: `pattern`, `length`, … */
let kindOf = (rule: rule): string =>
  switch rule {
  | Pattern(_) => "pattern"
  | Length(_) => "length"
  | Range(_) => "range"
  | Codes(_) => "codes"
  | Normalize(_) => "normalize"
  | Check(_) => "check"
  }

/** The rules as JSON Schema keywords. Several bounds of one kind (a type's and
    a field's) give the tightest; `Normalize` and `Check` are the
    `x-reventless-normalize` and `x-reventless-check` extensions. */
let toJsonSchema = (rules: array<rule>): array<(string, JSON.t)> => {
  let tightest = (values, pick) =>
    values->Array.reduce(None, (acc, v) =>
      switch acc {
      | None => Some(v)
      | Some(a) => Some(pick(a, v))
      }
    )
  let minLength = rules->Array.filterMap(r =>
    switch r {
    | Length({?min}) => min
    | _ => None
    }
  )
  let maxLength = rules->Array.filterMap(r =>
    switch r {
    | Length({?max}) => max
    | _ => None
    }
  )
  let minimum = rules->Array.filterMap(r =>
    switch r {
    | Range({?min}) => min
    | _ => None
    }
  )
  let maximum = rules->Array.filterMap(r =>
    switch r {
    | Range({?max}) => max
    | _ => None
    }
  )
  let int = n => n->Int.toFloat->JSON.Encode.float
  [
    rules
    ->Array.findMap(r =>
      switch r {
      | Pattern(p) => Some(p)
      | _ => None
      }
    )
    ->Option.map(p => ("pattern", JSON.Encode.string(p))),
    minLength->tightest(Math.Int.max)->Option.map(n => ("minLength", int(n))),
    maxLength->tightest(Math.Int.min)->Option.map(n => ("maxLength", int(n))),
    minimum->tightest(Math.max)->Option.map(n => ("minimum", JSON.Encode.float(n))),
    maximum->tightest(Math.min)->Option.map(n => ("maximum", JSON.Encode.float(n))),
    rules
    ->Array.findMap(r =>
      switch r {
      | Codes(codes) => Some(codes)
      | _ => None
      }
    )
    ->Option.map(codes => ("enum", codes->Array.map(JSON.Encode.string)->JSON.Encode.array)),
    rules
    ->Array.findMap(r =>
      switch r {
      | Normalize(kinds) => Some(kinds)
      | _ => None
      }
    )
    ->Option.map(kinds => (
      "x-reventless-normalize",
      kinds->Array.map(k => k->normalizeName->JSON.Encode.string)->JSON.Encode.array,
    )),
    rules
    ->Array.findMap(r =>
      switch r {
      | Check(c) => Some(c)
      | _ => None
      }
    )
    ->Option.map(c => ("x-reventless-check", c->checksumName->JSON.Encode.string)),
  ]->Array.filterMap(x => x)
}
