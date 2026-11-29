// Test fixture spec for collecting value types onto the structure.
//
// A name in the command and the event, a count with a bound of its own, and a
// declared type inside a list of records, so the structure lists each value
// type once and finds one nested in a list.

@@reventless.spec("NameSite")

module SiteCode = Reventless.Value.Make({
  type t = string
  let name = "siteCode"
  let base = Reventless.ValueRule.Text
  let rules: array<Reventless.ValueRule.rule> = [Pattern("^[A-Z]{2}-[0-9]{3}$")]
  let sample = "AT-001"
  let words = dict{
    "en": {Reventless.Semantic.one: "site code", other: "site codes"},
    "de": {one: "Standortcode", other: "Standortcodes"},
  }
})

type state = bool
let initialState = false

@schema
type consumedEvent = SiteOpened

let evolve = (_state, _event) => true

@schema
type neighbour = {code: @s.matches(SiteCode.schema) string}

@schema
type command =
  | NameSite({
      siteId: string,
      name: Reventless.Name.t,
      chargers: @s.matches(Reventless.Count.atLeast(1)) int,
      neighbours: array<neighbour>,
    })

@schema
type error = SiteNotFound

@schema
type event = SiteNamed({siteId: string, name: Reventless.Name.t})

let decide = (_state, _command): result<array<event>, error> => Ok([])
