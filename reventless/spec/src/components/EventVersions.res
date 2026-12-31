/***
The old versions of an event type, and how a stored event of one becomes the current
shape on read.

An event type without old versions is at version 1 and is never stamped. One with old
versions is at the version one above its highest old one (or the number its versions
file gives), and each old version has a function that leads straight to the current
shape: the stored event is parsed once with the old version's schema, turned into the
current type, and written once. An upcast is pure: the same old event must always give
the same new one.

`@@reventless.versions` writes these lists from a `<Stem>_Versions.res` file; the
generated `Plugin.res` registers them for the plugin, and every decoder of a recorded
event reads through `read`.
*/

/** Where an event is stored: one aggregate's log, or the log a plugin's slices share.
    A versions file says `Slices`; registering a plugin's lists names its slices' log
    (`SlicesOf`, the service its slice events carry), so one plugin's versions never
    apply to another's event of the same name. */
type source = Aggregate(string) | Slices | SlicesOf(string)

let sourceKey = (source: source) =>
  switch source {
  | Aggregate(name) => `aggregate:${name}`
  | Slices => "slices"
  | SlicesOf(log) => `slices:${log}`
  }

/** The log a source is recorded under in a plugin's event shapes. */
let logKey = (source: source) =>
  switch source {
  | Aggregate(name) => `aggregate:${name}`
  | Slices | SlicesOf(_) => "slices"
  }

/** One old version: its number, the schema of what it stored, and the way to the
    current shape (variant JSON in, variant JSON out). */
type version = {number: int, schema: S.t<unknown>, toCurrent: JSON.t => JSON.t}

/** The versions of one event type in one log. */
type t = {
  source: source,
  eventType: string,
  current: int,
  versions: array<version>,
  /** Raised when an upcast is corrected: what was read through these before is not to
      be trusted (snapshots are set aside, views named for a rebuild). */
  corrected: int,
}

module type Shape = {
  type event
  let eventSchema: S.t<event>
}

/** An old version as written by hand: its shape, its number, and how it becomes the
    next version (`Next`: the version above, or the current type). */
module type Version = {
  include Shape
  let version: int
  module Next: Shape
  let upcast: event => Next.event
}

exception VersionsRefused(string)

let refuse = (message: string) => throw(VersionsRefused(message))

let variantName = (json: JSON.t): string =>
  switch json {
  | String(name) => name
  | Object(d) =>
    switch d->Dict.get("TAG") {
    | Some(String(tag)) => tag
    | _ => "unknown"
    }
  | _ => "unknown"
  }

let tagKeysOf = (schema: S.t<unknown>, ~eventType: string): array<string> =>
  schema
  ->DcbTag.extractTagKeysByEventType
  ->Dict.get(eventType)
  ->Option.getOr([])
  ->Array.toSorted(String.compare)

/** One step from `from` to `to_`: parsed as a recorded event (its shape is checked, not
    a value type's rule), turned, and written. Refuses a result of another event type. */
let step = (
  type a b,
  ~eventType: string,
  ~from: S.t<a>,
  ~to_: S.t<b>,
  f: a => b,
  json: JSON.t,
): JSON.t => {
  // A recorded event, both ways: a rule tightened since must not refuse an old value.
  let out = Semantic.readingRecorded(() =>
    json->S.parseOrThrow(~to=from)->f->S.convertOrThrow(~from=to_, ~to=S.json)
  )
  switch out->variantName {
  | name if name == eventType => out
  | other => refuse(`an upcast of ${eventType} returned ${other}`)
  }
}

/** A version whose way to the current shape is one typed function, as
    `@@reventless.versions` writes it: `v => v->V1.upcast->V2.upcast`. Refuses a version
    whose tag keys differ from the current shape's: stored events keep their tags. */
let direct = (
  type a b,
  ~eventType: string,
  ~version: int,
  ~from: S.t<a>,
  ~to_: S.t<b>,
  f: a => b,
): version => {
  let was = from->S.castToUnknown->tagKeysOf(~eventType)
  let now = to_->S.castToUnknown->tagKeysOf(~eventType)
  if was != now {
    refuse(
      `${eventType} version ${version->Int.toString} is tagged [${was->Array.join(
          ", ",
        )}], the current shape [${now->Array.join(", ")}]: stored events keep their tags`,
    )
  }
  {
    number: version,
    schema: from->S.castToUnknown,
    toCurrent: json => step(~eventType, ~from, ~to_, f, json),
  }
}

/** The versions of an event type, written by hand: each module's `upcast` leads to its
    `Next`, and a stored event goes through every one above its version. */
let make = (
  ~source: source,
  ~eventType: string,
  ~current: option<int>=?,
  ~corrected: int=0,
  modules: array<module(Version)>,
): t => {
  let sorted =
    modules->Array.toSorted((module(A: Version), module(B: Version)) =>
      Int.compare(A.version, B.version)
    )
  let steps = sorted->Array.map((module(V: Version)) => {
    let was = V.eventSchema->S.castToUnknown->tagKeysOf(~eventType)
    let next = V.Next.eventSchema->S.castToUnknown->tagKeysOf(~eventType)
    if was != next {
      refuse(
        `${eventType} version ${V.version->Int.toString} is tagged [${was->Array.join(
            ", ",
          )}], the next one [${next->Array.join(", ")}]: stored events keep their tags`,
      )
    }
    (
      V.version,
      V.eventSchema->S.castToUnknown,
      json => step(~eventType, ~from=V.eventSchema, ~to_=V.Next.eventSchema, V.upcast, json),
    )
  })
  let highest = steps->Array.reduce(0, (m, (n, _, _)) => n > m ? n : m)
  {
    source,
    eventType,
    current: current->Option.getOr(highest + 1),
    corrected,
    versions: steps->Array.mapWithIndex(((number, schema, _), i) => {
      number,
      schema,
      toCurrent: json =>
        steps
        ->Array.slice(~start=i, ~end=steps->Array.length)
        ->Array.reduce(json, (acc, (_, _, up)) => up(acc)),
    }),
  }
}

/** The versions of an event type as `@@reventless.versions` writes them. */
let ofVersions = (
  ~source: source,
  ~eventType: string,
  ~current: int,
  ~corrected: int=0,
  versions: array<version>,
): t => {source, eventType, current, corrected, versions}

// ── The table ───────────────────────────────────────────────────────────────

/** Every event type with old versions, by source and type: one lookup per event read. */
type table = dict<t>

let key = (~source, ~eventType) => `${sourceKey(source)}/${eventType}`

/** The list for a source and an event type. A slices' log not registered by name falls
    back to lists registered without one (a test's, a hand-written registration's). */
let find = (table: dict<t>, ~source, ~eventType): option<t> =>
  switch table->Dict.get(key(~source, ~eventType)) {
  | Some(_) as found => found
  | None =>
    switch source {
    | SlicesOf(_) => table->Dict.get(key(~source=Slices, ~eventType))
    | Slices =>
      table
      ->Dict.valuesToArray
      ->Array.find(l =>
        l.eventType == eventType &&
          switch l.source {
          | SlicesOf(_) => true
          | _ => false
          }
      )
    | Aggregate(_) => None
    }
  }

/** The lists of a plugin as one table. Refuses two lists for the same source and event
    type: an event type several slices produce has one versions file. */
let table = (lists: array<t>): table => {
  let out = Dict.make()
  lists->Array.forEach(l => {
    let k = key(~source=l.source, ~eventType=l.eventType)
    if out->Dict.get(k)->Option.isSome {
      refuse(
        `${l.eventType} (${sourceKey(
            l.source,
          )}) has two lists of old versions: keep one versions file for it`,
      )
    }
    out->Dict.set(k, l)
  })
  out
}

// The process's versions: the generated `Plugin.res` registers its plugin's. A local
// platform hosting several plugins holds all of theirs, and refuses two for one key.
let registered: ref<table> = ref(Dict.make())

// The names of the process's aggregates: a reader whose source names one reads that
// aggregate's log; any other source is the slices' shared log.
let aggregates: ref<array<string>> = ref([])

// The modules that registered versions, by URL: what a deploy tells each function to
// load before its first event.
let moduleUrls: ref<array<string>> = ref([])

/** Registers a plugin's versions, and its aggregates' names, for this process. `slicesLog`
    names the log its slices share (`<Plugin>DcbEventLog`), which its `Slices` lists are
    scoped to; `moduleUrl` the generated module that registers them. A list registered
    again is not a second one. */
let register = (
  ~slicesLog: option<string>=?,
  ~aggregates as names: array<string>=[],
  ~moduleUrl: option<string>=?,
  lists: array<t>,
) => {
  moduleUrl->Option.forEach(url =>
    if !(moduleUrls.contents->Array.includes(url)) {
      moduleUrls := moduleUrls.contents->Array.concat([url])
    }
  )
  let scoped = lists->Array.map(l =>
    switch (l.source, slicesLog) {
    | (Slices, Some(log)) => {...l, source: SlicesOf(log)}
    | _ => l
    }
  )
  let known = registered.contents->Dict.valuesToArray
  let fresh = scoped->Array.filter(l => !(known->Array.some(k => k.versions === l.versions)))
  registered := table(known->Array.concat(fresh))
  aggregates :=
    aggregates.contents->Array.concat(
      names->Array.filter(n => !(aggregates.contents->Array.includes(n))),
    )
}

/** The process's versions, as every decoder of a recorded event is given them. */
let current = (): table => registered.contents

/** The URLs of the modules that registered versions in this process. */
let modules = (): array<string> => moduleUrls.contents

/** No versions: for a reader of another plugin's published events, which are a
    contract of their own and are not upcast. */
let none = (): table => Dict.make()

/** Where the events of a source (`meta.service`, a mapping's `sourceName`) are stored:
    a registered aggregate's log, else the slices' log of that name. */
let sourceOf = (name: string): source =>
  aggregates.contents->Array.includes(name) ? Aggregate(name) : SlicesOf(name)

/** The lists of one plugin among the process's: its slices' log and its aggregates. */
let ofPlugin = (table: table, ~slicesLog: string, ~aggregates as names: array<string>): array<t> =>
  table
  ->Dict.valuesToArray
  ->Array.filter(l =>
    switch l.source {
    | SlicesOf(log) => log == slicesLog
    | Slices => true
    | Aggregate(name) => names->Array.includes(name)
    }
  )

/** Resets the process's versions; for tests. */
let reset = () => {
  registered := Dict.make()
  aggregates := []
  moduleUrls := []
}

/** The current version of an event type: what an event written now is stamped with.
    `None` for version 1, which is never stamped. */
let stampOf = (table: table, ~source, ~eventType): option<int> =>
  table
  ->find(~source, ~eventType)
  ->Option.flatMap(l => l.current > 1 ? Some(l.current) : None)

/** The `corrected` number of an event type, 0 where none is given. */
let correctedOf = (table: table, ~source, ~eventType): int =>
  table->find(~source, ~eventType)->Option.mapOr(0, l => l.corrected)

// ── Reading ─────────────────────────────────────────────────────────────────

/** Why a stored event cannot be brought to the current shape. Names the event type and
    the versions, never a value. */
type error =
  /** Stamped with a version this code does not have yet: newer code wrote it. */
  | Newer({eventType: string, version: int, current: int})
  /** An old version this code has no upcast from. */
  | NoUpcast({eventType: string, version: int})
  /** The upcast did not take the stored event: its shape is not the version's. */
  | Failed({eventType: string, version: int, reason: string})

let errorMessage = (e: error): string =>
  switch e {
  | Newer({eventType, version, current}) =>
    `${eventType} is stored at version ${version->Int.toString}, newer than this code's ${current->Int.toString}`
  | NoUpcast({eventType, version}) =>
    `${eventType} is stored at version ${version->Int.toString}, and this code has no upcast from it`
  | Failed({eventType, version, reason}) =>
    `${eventType} at version ${version->Int.toString} could not be brought to the current shape: ${reason}`
  }

/** The old version an event was stored at, if it is behind the current one. */
let oldVersion = (table: table, ~source, ~eventType, ~version: option<int>): result<
  option<version>,
  error,
> => {
  let stored = version->Option.getOr(1)
  switch table->find(~source, ~eventType) {
  | None if stored == 1 => Ok(None)
  | None => Error(Newer({eventType, version: stored, current: 1}))
  | Some(l) if stored == l.current => Ok(None)
  | Some(l) if stored > l.current => Error(Newer({eventType, version: stored, current: l.current}))
  | Some(l) =>
    switch l.versions->Array.find(v => v.number == stored) {
    | Some(v) => Ok(Some(v))
    | None => Error(NoUpcast({eventType, version: stored}))
    }
  }
}

/** A stored event (its variant JSON) in the current shape. At the current version it is
    returned as it is: one lookup and one comparison. */
let read = (table: table, ~source, ~eventType, ~version: option<int>, json: JSON.t): result<
  JSON.t,
  error,
> =>
  switch oldVersion(table, ~source, ~eventType, ~version) {
  | Ok(None) => Ok(json)
  | Ok(Some(v)) =>
    switch v.toCurrent(json) {
    | out => Ok(out)
    | exception VersionsRefused(reason) => Error(Failed({eventType, version: v.number, reason}))
    | exception exn =>
      Error(Failed({eventType, version: v.number, reason: exn->Util_Sury.exnMessage}))
    }
  | Error(_) as e => e
  }

/** The schema a stored event's sealed fields are found by: its old version's, where it
    is behind. */
let schemaOf = (table: table, ~source, ~eventType, ~version: option<int>, current: S.t<'e>): S.t<
  unknown,
> =>
  switch oldVersion(table, ~source, ~eventType, ~version) {
  | Ok(Some(v)) => v.schema
  | _ => current->S.castToUnknown
  }
