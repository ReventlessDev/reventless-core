/**
Marks a `string` field as a month of a year — `2026-03` — with no day in it: a
settlement month, the month a report covers.

## The rule

`YYYY-MM`, the month 01 to 12. ISO 8601's form, so it sorts as text.

`fromInput` takes what a person typed: `"2026-3"`, `"2026/03"`.

@example
```rescript
@schema type command =
  | SettleMonth({
      siteId: @s.matches(DcbTag.string) string,
      month: Reventless.YearMonth.t,
    })
```
*/
/** The month's representation. Transparent `string`; see `Name.t`. */
type t = string

external unsafe: string => t = "%identity"
external toString: t => string = "%identity"

module V = Value.MakeCore({
  type t = t
  let name = Semantic.Id.yearMonth
  let base = ValueRule.Text
  let rules: array<ValueRule.rule> = [Pattern("^\\d{4}-(0[1-9]|1[0-2])$")]
  let sample = "2024-01"
  let words = dict{
    "en": {Semantic.one: "month", other: "months"},
    "de": {one: "Monat", other: "Monate"},
  }
  let nature = None
  let check = v => Ok(v)
})

/** The declared type, as the platform publishes it. */
let def = V.def

/** Validate a month in its stored form, saying which rule it breaks. */
let fromString = V.fromValue

/** Validate a month as a person typed it: `/` between year and month,
    and a month of one digit. */
let fromInput = (raw: string): result<t, Semantic.refusal> =>
  switch raw->String.trim->String.split("-")->Array.flatMap(p => p->String.split("/")) {
  | [year, month] if month->String.length == 1 => fromString(`${year}-0${month}`)
  | [year, month] => fromString(`${year}-${month}`)
  | _ => fromString(raw->String.trim)
  }

/** The sury schema for a month field. Write the field's type as
    `Reventless.YearMonth.t` and sury-ppx resolves it. */
let schema: S.t<t> = V.schema

let parts = (m: t): (int, int) =>
  switch m->String.split("-")->Array.map(p => p->Int.fromString->Option.getOr(0)) {
  | [year, month] => (year, month)
  | _ => (0, 0)
  }

let make = (~year: int, ~month: int): t =>
  `${year->Int.toString->String.padStart(4, "0")}-${month->Int.toString->String.padStart(2, "0")}`

/** The month after. */
let next = (m: t): t => {
  let (year, month) = parts(m)
  month == 12 ? make(~year=year + 1, ~month=1) : make(~year, ~month=month + 1)
}

/** The month before. */
let previous = (m: t): t => {
  let (year, month) = parts(m)
  month == 1 ? make(~year=year - 1, ~month=12) : make(~year, ~month=month - 1)
}

/** The month a day is in. */
let ofCalendarDate = (day: CalendarDate.t): t =>
  day->CalendarDate.toString->String.slice(~start=0, ~end=7)

/** The month's first day. */
let firstDay = (m: t): CalendarDate.t => CalendarDate.unsafe(`${m}-01`)
