// A kind of thing or service a stand-in plays, defined once with its state, its
// timers and the messages it may send, and erased to `t` so one runtime holds
// kinds whose states differ.
//
// A thing has one twin per row of the app's view that lists it; a service has
// one. Every twin draws its random values from its own generator, seeded by the
// run's seed, the kind and the twin's id, so a run started with one seed sends
// the same values whatever order the timers fire in.

open ReventlessSeed

/** A message a twin sends: the body an inbound translation's door takes. */
type send = {slice: string, body: JSON.t}

/** What a twin's step gives back: its next state, and what it sends. */
type step<'state> = {state: 'state, sends: array<send>}

/** A timer, every `everyMs` of simulated time. `elapsedMs` is the simulated
    interval since it last ran; `now` the true time, which is the time a send carries. */
type timer<'state> = {
  name: string,
  everyMs: float,
  run: (
    ~id: string,
    'state,
    ~elapsedMs: float,
    ~random: Seed.Random.t,
    ~now: Date.t,
  ) => step<'state>,
}

/** A message a person may send for one twin by hand, with fields given or filled
    from its state. */
type message<'state> = {
  name: string,
  build: (~id: string, 'state, ~fields: dict<JSON.t>, ~now: Date.t) => result<step<'state>, string>,
}

/** What a twin does when the app tells it something: its next state and what
    it sends, or a refusal with its reason. */
type told<'state> = {
  message: string,
  run: (~id: string, 'state, ~body: JSON.t, ~now: Date.t) => result<step<'state>, string>,
}

/** How a twin answers being told something; `Devices.answer` on the platform's side. */
type answer =
  | Accepted
  | Refused(string)
  | NotReachable(string)

/** A value an occasion takes from the rows of another view, one row's at random each time it
    begins: a charging token from the drivers, for a session a driver begins by plugging in. */
type draw = {
  // The field the message that begins the occasion is given.
  field: string,
  // The view whose rows hold it, and the field of a row that does.
  view: string,
  from: string,
}

/** A stretch of simulated time, drawn anywhere from `fromMs` to `toMs` each time. */
type span = {fromMs: float, toMs: float}

/** The hours of the day an occasion begins in, by the twins' clock, in minutes since midnight; one
    whose `fromMinute` is after its `toMinute` goes over midnight. One begun inside it lasts its
    time, as a car parked at closing time is still there. */
type window = {fromMinute: int, toMinute: int}

/** Occasions begun on many twins together, as a car park fills in the morning: about every
    `every`, on `share` of a group's twins (those idle among them), each beginning within
    `spreadMs` of the others. */
type waves = {every: span, share: float, spreadMs: float}

/** How often and how long an occasion is, changed while it runs. A twin begins one on its own
    after a wait drawn from `every`, one that is never over when `every` is 0 to 0; it lasts a time
    drawn from `lasts`. */
type settings = {every: span, lasts: span, window?: window, waves?: waves}

/** Something a twin does now and then by itself, as the world around the thing does it: a
    session a driver begins when they plug in and ends when they drive off. Begun with one of the
    kind's messages and ended with another, as a person sends them by hand. Twins whose rows hold
    one `groupBy` value (a charger's site, a field the view's selection reads) are one group for
    waves; absent, all are one. */
type occasion<'state> = {
  name: string,
  begins: message<'state>,
  ends: message<'state>,
  draws?: array<draw>,
  groupBy?: string,
  settings: settings,
}

/** An occasion as a kind shows it, its messages by name, with its settings as they are now. */
type shown = {
  name: string,
  begins: string,
  ends: string,
  draws?: array<draw>,
  groupBy?: string,
  settings: settings,
}

let minutesOfDay = 24 * 60

/** Why settings cannot be played, or nothing. */
let checkSettings = (s: settings): result<unit, string> => {
  let ordered = (sp: span) => sp.fromMs <= sp.toMs
  if s.every.fromMs < 0. || !ordered(s.every) {
    Error("every runs from 0 or more up to as much or more")
  } else if s.lasts.fromMs <= 0. || !ordered(s.lasts) {
    Error("lasts runs from more than 0 up to as much or more")
  } else {
    switch s.window {
    | Some(w)
      if w.fromMinute < 0 ||
      w.fromMinute >= minutesOfDay ||
      w.toMinute < 0 ||
      w.toMinute > minutesOfDay ||
      w.fromMinute == w.toMinute =>
      Error("a window runs from one time of the day to another")
    | _ =>
      switch s.waves {
      | Some(w) if w.every.fromMs <= 0. || !ordered(w.every) =>
        Error("waves come every more than 0 up to as much or more")
      | Some(w) if w.share < 0. || w.share > 1. => Error("a wave's share is from 0 to 1")
      | Some(w) if w.spreadMs < 0. => Error("a wave's spread is 0 or more")
      | _ => Ok()
      }
    }
  }
}

/** Whether `clock` is inside the window; with none, always. */
let inWindow = (window: option<window>, ~clock: Date.t): bool =>
  switch window {
  | None => true
  | Some({fromMinute, toMinute}) =>
    let m = clock->Date.getHours * 60 + clock->Date.getMinutes
    fromMinute < toMinute ? m >= fromMinute && m < toMinute : m >= fromMinute || m < toMinute
  }

/** "07:30" for 450 minutes after midnight. */
let clockText = (minute: int): string => {
  let two = n => n < 10 ? `0${n->Int.toString}` : n->Int.toString
  `${two(minute / 60)}:${two(mod(minute, 60))}`
}

/** 450 for "07:30"; "24:00" is the day's end. */
let minuteOf = (text: string): option<int> =>
  switch text->String.split(":") {
  | [h, m] =>
    switch (Int.fromString(h), Int.fromString(m)) {
    | (Some(h), Some(m)) if h >= 0 && m >= 0 && m < 60 && h * 60 + m <= minutesOfDay =>
      Some(h * 60 + m)
    | _ => None
    }
  | _ => None
  }

/** Settings as JSON, every time in `unitMs` (1 for milliseconds, 60 000 for minutes):
    `{every: {from, to}, lasts: {from, to}, window?: {from: "07:00", to: "22:00"}, waves?: {every,
    share, spread}}`. */
let settingsJson = (s: settings, ~unitMs=1.): JSON.t => {
  let n = ms => JSON.Encode.float(ms /. unitMs)
  let spanJson = (sp: span) =>
    JSON.Encode.object(Dict.fromArray([("from", n(sp.fromMs)), ("to", n(sp.toMs))]))
  JSON.Encode.object(
    Dict.fromArray(
      [
        ("every", spanJson(s.every)),
        ("lasts", spanJson(s.lasts)),
        ...s.window->Option.mapOr([], w => [
          (
            "window",
            JSON.Encode.object(
              Dict.fromArray([
                ("from", JSON.Encode.string(clockText(w.fromMinute))),
                ("to", JSON.Encode.string(clockText(w.toMinute))),
              ]),
            ),
          ),
        ]),
        ...s.waves->Option.mapOr([], w => [
          (
            "waves",
            JSON.Encode.object(
              Dict.fromArray([
                ("every", spanJson(w.every)),
                ("share", JSON.Encode.float(w.share)),
                ("spread", n(w.spreadMs)),
              ]),
            ),
          ),
        ]),
      ],
    ),
  )
}

/** `base` with what `json` says over it, in the shape `settingsJson` writes: a part left out stays
    as it is, a `window` or `waves` of null is taken away, and a span may be one number (from and
    to alike). Checked; an error says what is wrong. */
let settingsOf = (json: JSON.t, ~base: settings, ~unitMs=1.): result<settings, string> => {
  let ms = v =>
    switch v {
    | JSON.Number(n) => Some(n *. unitMs)
    | _ => None
    }
  let spanOf = (v: JSON.t, ~was: span): result<span, string> =>
    switch v {
    | Number(n) => Ok({fromMs: n *. unitMs, toMs: n *. unitMs})
    | Object(d) =>
      Ok({
        fromMs: d->Dict.get("from")->Option.flatMap(ms)->Option.getOr(was.fromMs),
        toMs: d->Dict.get("to")->Option.flatMap(ms)->Option.getOr(was.toMs),
      })
    | _ => Error("a span is a number or {from, to}")
    }
  let part = (d, key, ~was, read) =>
    switch d->Dict.get(key) {
    | None => Ok(was)
    | Some(v) => read(v, ~was)
    }
  switch json {
  | Object(d) =>
    let every = part(d, "every", ~was=base.every, spanOf)
    let lasts = part(d, "lasts", ~was=base.lasts, spanOf)
    let window = part(d, "window", ~was=base.window, (v, ~was as _) =>
      switch v {
      | Null => Ok(None)
      | Object(w) =>
        switch (
          w->Dict.get("from")->Option.flatMap(JSON.Decode.string)->Option.flatMap(minuteOf),
          w->Dict.get("to")->Option.flatMap(JSON.Decode.string)->Option.flatMap(minuteOf),
        ) {
        | (Some(fromMinute), Some(toMinute)) => Ok(Some({fromMinute, toMinute}))
        | _ => Error(`a window is {from: "07:00", to: "22:00"}`)
        }
      | _ => Error(`a window is {from: "07:00", to: "22:00"}, or null for none`)
      }
    )
    let waves = part(d, "waves", ~was=base.waves, (v, ~was) =>
      switch v {
      | Null => Ok(None)
      | Object(w) =>
        let was = was->Option.getOr({
          every: {fromMs: 0., toMs: 0.},
          share: 0.,
          spreadMs: 0.,
        })
        part(w, "every", ~was=was.every, spanOf)->Result.map(every => Some({
          every,
          share: w->Dict.get("share")->Option.flatMap(JSON.Decode.float)->Option.getOr(was.share),
          spreadMs: w->Dict.get("spread")->Option.flatMap(ms)->Option.getOr(was.spreadMs),
        }))
      | _ => Error("waves are {every, share, spread}, or null for none")
      }
    )
    switch (every, lasts, window, waves) {
    | (Ok(every), Ok(lasts), Ok(window), Ok(waves)) =>
      let s = {every, lasts, ?window, ?waves}
      checkSettings(s)->Result.map(() => s)
    | (Error(why), _, _, _)
    | (_, Error(why), _, _)
    | (_, _, Error(why), _)
    | (_, _, _, Error(why)) =>
      Error(why)
    }
  | _ => Error("settings are a JSON object")
  }
}

type thing<'state> = {
  name: string,
  // The app's view that lists the things, its id field, and what to read of a row.
  view: string,
  idField: string,
  selection: string,
  init: (~id: string, ~row: JSON.t, ~random: Seed.Random.t) => 'state,
  timers: array<timer<'state>>,
  messages: array<message<'state>>,
  // What it understands when told something; absent, it refuses everything.
  told?: array<told<'state>>,
  // What its twins do now and then by themselves; absent, nothing.
  occasions?: array<occasion<'state>>,
  // The state as the platform serves it, for a person to read.
  describe: 'state => JSON.t,
}

type service<'state> = {
  name: string,
  init: (~random: Seed.Random.t) => 'state,
  timers: array<timer<'state>>,
  messages: array<message<'state>>,
  told?: array<told<'state>>,
  describe: 'state => JSON.t,
}

// ── Behaving as things do ───────────────────────────────────────────────────
//
// A stand-in kinder than the thing makes every run green. Each rate is a chance:
// per tick, that a twin falls silent for a few ticks (and comes back, half the time
// with the readings it kept); per send, that it is sent twice, or held and sent
// after a newer one; per twin, that its own clock is off by seconds.

type rates = {silence: float, repeats: float, late: float, drift: float}

/** Low, so a run that turns misbehaviour on stays calm. */
let calm = {silence: 0.002, repeats: 0.01, late: 0.01, drift: 0.05}

/** None at all: every send once, in order, on time. A kind starts with it: misbehaviour is turned
    on by hand. */
let exact = {silence: 0., repeats: 0., late: 0., drift: 0.}

// ── Erased ──────────────────────────────────────────────────────────────────

/** Where a step's sends go; the runtime's. */
type sendTo = (~kind: string, ~id: string, send) => promise<result<unit, string>>

type t = {
  name: string,
  // Some for a thing: where its twins come from.
  view: option<(string, string, string)>,
  timers: array<(string, float)>,
  messages: array<string>,
  // Makes a twin for every row that has none, forgets every twin whose row is
  // gone; the ids added and removed.
  sync: (~seed: int, array<(string, JSON.t)>) => (array<string>, array<string>),
  // Runs a timer for every twin, each twin's sends in order.
  // Runs one timer for every twin; `elapsedMs`, the simulated time since it last ran, is its
  // interval unless given (none at the start).
  fire: (~timer: string, ~now: Date.t, ~elapsedMs: float=?, sendTo) => promise<unit>,
  byHand: (
    ~id: string,
    ~message: string,
    ~fields: dict<JSON.t>,
    ~now: Date.t,
    sendTo,
  ) => promise<result<unit, string>>,
  // Answers being told something, for one twin; its sends go out after.
  tell: (~id: string, ~message: string, ~body: JSON.t, ~now: Date.t, sendTo) => promise<answer>,
  // The kind's misbehaviour, read and changed while it runs.
  rates: unit => rates,
  setRates: rates => unit,
  // Silences one twin for `ticks` of its timers, on purpose.
  silence: (~id: string, ~ticks: int) => result<unit, string>,
  // Makes one twin again from its row, as if it were new: what it remembered (a session the app
  // never recorded) forgotten, its silence and held sends dropped, idle in every occasion. Its
  // meter starts again from what a new twin's does.
  reset: (~id: string) => result<unit, string>,
  // Every twin: its state, whether it is silent (and if so on purpose), its clock's drift.
  twins: unit => array<(string, JSON.t)>,
  // Each twin's state as it is kept between runs, by id: a device keeps what it counted when it
  // restarts, so a meter never goes back.
  kept: unit => dict<JSON.t>,
  // States kept by an earlier run, by id: a twin made for one of these ids starts from it.
  restore: dict<JSON.t> => unit,
  // Its occasions, as they are set now.
  occasions: unit => array<shown>,
  // Sets how often an occasion begins and how long it lasts, while it runs.
  setOccasion: (~name: string, settings) => result<unit, string>,
  // Moves every twin's occasions on by `elapsedMs` of simulated time, `clock` being the twins'
  // time of day: a group whose wave is due begins one, an idle twin whose wait is over begins its
  // own (with a value of each draw no other twin holds; one with none waits again), and one whose
  // occasion has lasted its time ends it. `now` is the true time the sends carry.
  play: (
    ~elapsedMs: float,
    ~now: Date.t,
    ~clock: Date.t,
    ~drawn: draw => array<JSON.t>,
    sendTo,
  ) => promise<unit>,
  // Begins an occasion now on `share` of a group's idle twins (of all, with no group), within
  // `spreadMs` of simulated time; how many it chose.
  wave: (
    ~name: string,
    ~group: string=?,
    ~share: float,
    ~spreadMs: float,
    ~now: Date.t,
    ~clock: Date.t,
    ~drawn: draw => array<JSON.t>,
    sendTo,
  ) => promise<result<int, string>>,
  // Ends an occasion now on every twin of a group (of all, with no group) that is in one, and
  // calls off the beginnings a wave has yet to make; how many it ended.
  endAll: (
    ~name: string,
    ~group: string=?,
    ~now: Date.t,
    ~clock: Date.t,
    sendTo,
  ) => promise<result<int, string>>,
  // The settings and each twin's and group's place in the occasions, as kept between runs; and
  // handed back.
  keptPlay: unit => JSON.t,
  restorePlay: JSON.t => unit,
}

/** A string's 32-bit hash, so a twin's generator is seeded by its id. */
let hash = (text: string): int => {
  let h = ref(5381)
  for i in 0 to text->String.length - 1 {
    h := (h.contents * 33)->Int.bitwiseXor(text->String.charCodeAt(i)->Option.getOr(0))
  }
  h.contents
}

let randomFor = (~seed: int, ~kind: string, ~id: string): Seed.Random.t =>
  Seed.Random.make(~seed=seed->Int.bitwiseXor(hash(`${kind}/${id}`)))

/** Where a twin is in one occasion: in it or idle, and for how much longer, in simulated time;
    whether a wave has it begin when that wait is over, and the drawn values it holds while in it.
    One begun by hand (`byHand`) lasts until it is ended by hand: its time does not run. */
type phase = {
  mutable on: bool,
  mutable leftMs: float,
  mutable due: bool,
  mutable holds: array<string>,
  mutable byHand?: bool,
  // Why the app refused the last one it began, until one is taken.
  mutable refused?: string,
}

type twin<'state> = {
  mutable state: 'state,
  // The row of the view that lists it, as last read: what groups it for waves.
  mutable row: JSON.t,
  mutable random: Seed.Random.t,
  // Draws the misbehaviour, apart from `random`, so turning it up or down leaves
  // the values the kind draws unchanged.
  mischief: Seed.Random.t,
  // The twin's sends, one after another.
  mutable queue: promise<unit>,
  mutable silentFor: int,
  mutable silenceOnPurpose: bool,
  mutable kept: array<send>,
  mutable held: array<send>,
  driftMs: float,
  // Draws when its occasions begin and how long they last, apart from `random` and `mischief`.
  chance: Seed.Random.t,
  // Its place in each occasion, by name.
  phases: dict<phase>,
}

let drifted = (now: Date.t, ~driftMs: float): Date.t =>
  driftMs == 0. ? now : Date.fromTime(now->Date.getTime +. driftMs)

let phaseJson = (p: phase): JSON.t =>
  JSON.Encode.object(
    Dict.fromArray(
      [
        ("on", JSON.Encode.bool(p.on)),
        ("leftMs", JSON.Encode.float(p.leftMs)),
        ("due", JSON.Encode.bool(p.due)),
        ("holds", p.holds->Array.map(JSON.Encode.string)->JSON.Encode.array),
        ...p.byHand == Some(true) ? [("byHand", JSON.Encode.bool(true))] : [],
      ],
    ),
  )

let phaseOfJson = (json: JSON.t): option<phase> =>
  switch json {
  | Object(v) =>
    switch (v->Dict.get("on"), v->Dict.get("leftMs")) {
    | (Some(Boolean(on)), Some(Number(leftMs))) =>
      Some({
        on,
        leftMs,
        due: v->Dict.get("due") == Some(Boolean(true)),
        byHand: ?(v->Dict.get("byHand") == Some(Boolean(true)) ? Some(true) : None),
        holds: switch v->Dict.get("holds") {
        | Some(Array(items)) => items->Array.filterMap(JSON.Decode.string)
        | _ => []
        },
      })
    | _ => None
    }
  | _ => None
  }

let erase = (
  ~name: string,
  ~view: option<(string, string, string)>,
  ~init: (~id: string, ~row: JSON.t, ~random: Seed.Random.t) => 'state,
  ~timers: array<timer<'state>>,
  ~messages: array<message<'state>>,
  ~told: array<told<'state>>,
  ~occasions: array<occasion<'state>>,
  ~describe: 'state => JSON.t,
): t => {
  let twins: dict<twin<'state>> = Dict.make()
  // Each occasion's settings as they are now, by name.
  let settings: dict<settings> = occasions->Array.map(o => (o.name, o.settings))->Dict.fromArray
  let setFor = (o: occasion<'state>) => settings->Dict.get(o.name)->Option.getOr(o.settings)
  // Each twin's place in the occasions as an earlier run kept it, taken by the twin made for it.
  let restoredPhases: dict<dict<phase>> = Dict.make()
  // Each group's wait for its next wave, by `occasion/group`, and the generator it is drawn from.
  let waveLeft: dict<float> = Dict.make()
  let waveChance: dict<Seed.Random.t> = Dict.make()
  let seeded = ref(1)
  let waveRandom = key =>
    switch waveChance->Dict.get(key) {
    | Some(r) => r
    | None =>
      let r = randomFor(~seed=seeded.contents->Int.bitwiseXor(0x3a7e), ~kind=name, ~id=key)
      waveChance->Dict.set(key, r)
      r
    }
  let between = (random, sp: span) =>
    sp.fromMs +. (sp.toMs -. sp.fromMs) *. Seed.Random.float(random)
  // The wait before a twin begins one on its own; one that is never over while `every` is 0 to 0.
  let wait = (twin: twin<'state>, o: occasion<'state>) => {
    let every = setFor(o).every
    every.toMs <= 0. ? 0. : between(twin.chance, every)
  }
  let phaseOf = (twin: twin<'state>, o: occasion<'state>): phase =>
    switch twin.phases->Dict.get(o.name) {
    | Some(p) => p
    | None =>
      // A twin's first wait is anywhere up to the longest, so twins made together do not all
      // begin together.
      let p = {
        on: false,
        leftMs: setFor(o).every.toMs *. Seed.Random.float(twin.chance),
        due: false,
        holds: [],
      }
      twin.phases->Dict.set(o.name, p)
      p
    }
  let groupOf = (twin: twin<'state>, o: occasion<'state>): string =>
    switch (o.groupBy, twin.row) {
    | (Some(field), Object(d)) =>
      switch d->Dict.get(field) {
      | None | Some(Null) => ""
      | Some(String(v)) => v
      | Some(v) => JSON.stringify(v)
      }
    | _ => ""
    }
  let sorted = () => twins->Dict.toArray->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
  // The values drawn for occasions under way, as text: no other twin begins one with them, as a
  // driver charges at one charger at a time.
  let held = () =>
    twins
    ->Dict.valuesToArray
    ->Array.flatMap(t => t.phases->Dict.valuesToArray->Array.flatMap(p => p.holds))
  let holdsOf = (o: occasion<'state>, fields: dict<JSON.t>) =>
    o.draws
    ->Option.getOr([])
    ->Array.filterMap(d => fields->Dict.get(d.field)->Option.map(v => JSON.stringify(v)))
  // A message by hand that ends an occasion moves the twin's place in it: it waits as after one
  // it ended itself.
  let endedByHand = (twin: twin<'state>, ~message: string) =>
    occasions->Array.forEach(o =>
      if o.ends.name == message {
        let p = phaseOf(twin, o)
        p.on = false
        p.due = false
        p.holds = []
        p.leftMs = wait(twin, o)
      }
    )
  // States an earlier run kept, taken by the twin made for their id. A state is plain data (a
  // record of numbers, strings, options and JSON), so it is kept as its JSON.
  let restored: dict<JSON.t> = Dict.make()
  let rates = ref(exact)
  // Sends one after another, after the twin's earlier ones: taken, or the first refusal.
  let deliver = (twin: twin<'state>, ~id, sends: array<send>, sendTo: sendTo): promise<
    result<unit, string>,
  > => {
    let next = twin.queue->Promise.then(async () => {
      let refused = ref(None)
      for i in 0 to sends->Array.length - 1 {
        switch await sendTo(~kind=name, ~id, sends->Array.getUnsafe(i)) {
        | Error(why) if refused.contents == None => refused := Some(why)
        | _ => ()
        }
      }
      switch refused.contents {
      | Some(why) => Error(why)
      | None => Ok()
      }
    })
    twin.queue = next->Promise.thenResolve(_ => ())->Promise.catch(_ => Promise.resolve())
    next
  }
  // Ends an occasion: its message built from the twin's state and sent as it is, with no
  // mischief; what went out, or none where it would not be built.
  let sendEnd = (twin: twin<'state>, ~id, o: occasion<'state>, ~now, sendTo) =>
    switch o.ends.build(
      ~id,
      twin.state,
      ~fields=Dict.make(),
      ~now=drifted(now, ~driftMs=twin.driftMs),
    ) {
    | Error(_) => None
    | Ok(step) =>
      twin.state = step.state
      Some(deliver(twin, ~id, step.sends, sendTo)->Promise.thenResolve(_ => ()))
    }
  // Begins an occasion with `fields`, as a thing does once the app has taken it: the twin is in it,
  // and holds what it drew, while the app is asked, so no other begins with them; it takes the
  // state the message gives only once the app has taken it. Refused, it is not in it, lets go of
  // what it drew, says why, and waits as after one it ended (a wave's beginning is not made again).
  // What went out, or why the message would not be built. Begun `byHand`, it lasts until it is
  // ended by hand.
  let sendBegin = (
    twin: twin<'state>,
    ~id,
    o: occasion<'state>,
    fields,
    ~now,
    ~byHand=false,
    sendTo,
  ): result<promise<unit>, string> =>
    switch o.begins.build(~id, twin.state, ~fields, ~now=drifted(now, ~driftMs=twin.driftMs)) {
    | Error(why) => Error(why)
    | Ok(step) =>
      let p = phaseOf(twin, o)
      let holds = holdsOf(o, fields)
      p.on = true
      p.due = false
      p.byHand = byHand ? Some(true) : None
      p.leftMs = byHand ? 0. : between(twin.chance, setFor(o).lasts)
      p.holds = holds
      Ok(
        deliver(twin, ~id, step.sends, sendTo)->Promise.thenResolve(answer =>
          switch answer {
          | Ok() =>
            twin.state = step.state
            p.refused = None
          | Error(why) =>
            p.refused = Some(why)

            // Unless something else has moved it on meanwhile (ended it by hand).
            if p.holds === holds {
              p.on = false
              p.holds = []
              p.leftMs = wait(twin, o)
            }
          }
        ),
      )
    }
  // Moves one twin's place in one occasion on by `elapsedMs`: ends it when it has lasted its time,
  // or begins it when its wait is over (a wave's whatever the window and `every`, its own only
  // inside the window). What it sent, if anything.
  let step = (
    ~id,
    twin: twin<'state>,
    o: occasion<'state>,
    ~elapsedMs,
    ~now,
    ~clock,
    ~drawn: draw => array<JSON.t>,
    sendTo,
  ): option<promise<unit>> => {
    let s = setFor(o)
    let p = phaseOf(twin, o)
    if p.on && p.byHand == Some(true) {
      // Begun by hand, it is ended by hand.
      None
    } else {
      p.leftMs = p.leftMs -. elapsedMs
      if p.leftMs > 0. {
        None
      } else if p.on {
        p.on = false
        p.holds = []
        p.leftMs = wait(twin, o)
        sendEnd(twin, ~id, o, ~now, sendTo)
      } else if !p.due && s.every.toMs <= 0. {
        p.leftMs = 0.
        None
      } else if !p.due && !inWindow(s.window, ~clock) {
        p.leftMs = wait(twin, o)
        None
      } else {
        p.due = false
        let taken = held()
        let values =
          o.draws
          ->Option.getOr([])
          ->Array.map(d => (
            d.field,
            drawn(d)->Array.filter(v => !(taken->Array.includes(JSON.stringify(v)))),
          ))
        if values->Array.some(((_, pool)) => pool == []) {
          // Nothing free to begin it with (no driver has a token, or every one is charging): it
          // waits again.
          p.leftMs = wait(twin, o)
          None
        } else {
          let fields =
            values
            ->Array.map(((field, pool)) => (
              field,
              pool->Array.getUnsafe(
                Seed.Random.int(twin.chance, ~min=0, ~max=Array.length(pool) - 1),
              ),
            ))
            ->Dict.fromArray
          switch sendBegin(twin, ~id, o, fields, ~now, sendTo) {
          | Ok(sent) => Some(sent)
          | Error(_) =>
            p.leftMs = wait(twin, o)
            None
          }
        }
      }
    }
  }
  // Has `share` of `members` (at least one, while the share is above 0) begin `o` within
  // `spreadMs`, chosen among those idle; how many.
  let startWave = (o: occasion<'state>, members, ~share, ~spreadMs, random) => {
    let idle = members->Array.filter(((_, t)) => {
      let p = phaseOf(t, o)
      !p.on && !p.due
    })
    let n =
      share <= 0.
        ? 0
        : Math.Int.min(
            idle->Array.length,
            Math.Int.max(1, Math.round(share *. Int.toFloat(members->Array.length))->Float.toInt),
          )
    let pool = idle->Array.copy
    for i in 0 to n - 1 {
      let j = Seed.Random.int(random, ~min=i, ~max=Array.length(pool) - 1)
      let picked = pool->Array.getUnsafe(j)
      pool->Array.setUnsafe(j, pool->Array.getUnsafe(i))
      pool->Array.setUnsafe(i, picked)
    }
    pool
    ->Array.slice(~start=0, ~end=n)
    ->Array.forEach(((_, t)) => {
      let p = phaseOf(t, o)
      p.due = true
      p.leftMs = spreadMs *. Seed.Random.float(random)
    })
    n
  }
  let membersOf = (o, ~group) =>
    sorted()->Array.filter(((_, t)) => group->Option.mapOr(true, g => groupOf(t, o) == g))
  let occasionNamed = named =>
    switch occasions->Array.find(o => o.name == named) {
    | Some(o) => Ok(o)
    | None => Error(`${name} has no occasion ${named}`)
    }
  // What a tick's sends become: kept while silent, sent again or held back now and then.
  let misbehave = (twin: twin<'state>, sends: array<send>): array<send> => {
    let r = rates.contents
    let chance = p => p > 0. && Seed.Random.float(twin.mischief) < p
    if twin.silentFor > 0 {
      twin.silentFor = twin.silentFor - 1
      twin.kept = twin.kept->Array.concat(sends)
      if twin.silentFor > 0 {
        []
      } else {
        let back = chance(0.5) ? twin.kept : []
        twin.kept = []
        twin.silenceOnPurpose = false
        back
      }
    } else if chance(r.silence) {
      twin.silentFor = Seed.Random.int(twin.mischief, ~min=2, ~max=5)
      twin.kept = sends
      []
    } else {
      let late = twin.held
      twin.held = []
      let now = sends->Array.flatMap(send =>
        if chance(r.late) {
          twin.held = twin.held->Array.concat([send])
          []
        } else if chance(r.repeats) {
          [send, send]
        } else {
          [send]
        }
      )
      now->Array.concat(late)
    }
  }
  {
    name,
    view,
    timers: timers->Array.map(t => (t.name, t.everyMs)),
    messages: messages->Array.map(m => m.name),
    sync: (~seed, rows) => {
      seeded := seed
      let present = rows->Array.map(((id, _)) => id)
      let removed = twins->Dict.keysToArray->Array.filter(id => !(present->Array.includes(id)))
      removed->Array.forEach(id => twins->Dict.delete(id))
      let added = rows->Array.filterMap(((id, row)) =>
        switch twins->Dict.get(id) {
        | Some(twin) =>
          twin.row = row
          None
        | None =>
          let random = randomFor(~seed, ~kind=name, ~id)
          let mischief = randomFor(~seed=seed->Int.bitwiseXor(0x6d15), ~kind=name, ~id)
          let driftMs =
            Seed.Random.float(mischief) < rates.contents.drift
              ? Int.toFloat(Seed.Random.int(mischief, ~min=1, ~max=30) * 1000) *. (
                  Seed.Random.float(mischief) < 0.5 ? -1. : 1.
                )
              : 0.
          twins->Dict.set(
            id,
            {
              state: switch restored->Dict.get(id) {
              | Some(kept) =>
                restored->Dict.delete(id)
                (Obj.magic(kept): 'state)
              | None => init(~id, ~row, ~random)
              },
              row,
              random,
              mischief,
              queue: Promise.resolve(),
              silentFor: 0,
              silenceOnPurpose: false,
              kept: [],
              held: [],
              driftMs,
              chance: randomFor(~seed=seed->Int.bitwiseXor(0x0cca), ~kind=name, ~id),
              phases: switch restoredPhases->Dict.get(id) {
              | Some(kept) =>
                restoredPhases->Dict.delete(id)
                kept
              | None => Dict.make()
              },
            },
          )
          Some(id)
        }
      )
      (added, removed)
    },
    fire: async (~timer, ~now, ~elapsedMs=?, sendTo) =>
      switch timers->Array.find(t => t.name == timer) {
      | None => ()
      | Some(t) =>
        let runs = sorted()->Array.map(((id, twin)) => {
          let step = t.run(
            ~id,
            twin.state,
            ~elapsedMs=elapsedMs->Option.getOr(t.everyMs),
            ~random=twin.random,
            ~now=drifted(now, ~driftMs=twin.driftMs),
          )
          twin.state = step.state
          deliver(twin, ~id, misbehave(twin, step.sends), sendTo)
        })
        let _ = await Promise.all(runs)
      },
    byHand: async (~id, ~message, ~fields, ~now, sendTo) =>
      switch (twins->Dict.get(id), messages->Array.find(m => m.name == message)) {
      | (None, _) => Error(`${name} has no instance ${id}`)
      | (_, None) => Error(`${name} sends no message ${message}`)
      | (Some(twin), Some(m)) =>
        // Begun by hand, an occasion is begun as the twin begins one, and refused alike, but
        // lasts until it is ended by hand; the door's answer goes back with the run's records.
        switch occasions->Array.find(o => o.begins.name == message) {
        | Some(o) =>
          switch sendBegin(twin, ~id, o, fields, ~now, ~byHand=true, sendTo) {
          | Error(why) => Error(why)
          | Ok(sent) =>
            await sent
            Ok()
          }
        | None =>
          switch m.build(~id, twin.state, ~fields, ~now=drifted(now, ~driftMs=twin.driftMs)) {
          | Error(why) => Error(why)
          | Ok(step) =>
            twin.state = step.state
            endedByHand(twin, ~message)
            let _ = await deliver(twin, ~id, step.sends, sendTo)
            Ok()
          }
        }
      },
    tell: async (~id, ~message, ~body, ~now, sendTo) =>
      switch (twins->Dict.get(id), told->Array.find(t => t.message == message)) {
      | (None, _) => NotReachable(`${name} ${id} is not played by any stand-in`)
      | (_, None) => Refused(`${name} does not understand ${message}`)
      | (Some(twin), Some(t)) =>
        switch t.run(~id, twin.state, ~body, ~now=drifted(now, ~driftMs=twin.driftMs)) {
        | Error(why) => Refused(why)
        | Ok(step) =>
          twin.state = step.state
          deliver(twin, ~id, step.sends, sendTo)->ignore
          Accepted
        }
      },
    rates: () => rates.contents,
    setRates: r => rates := r,
    kept: () =>
      twins
      ->Dict.toArray
      ->Array.filterMap(((id, twin)) =>
        JSON.stringifyAny(twin.state)->Option.map(text => (id, JSON.parseOrThrow(text)))
      )
      ->Dict.fromArray,
    restore: states => states->Dict.forEachWithKey((state, id) => restored->Dict.set(id, state)),
    occasions: () =>
      occasions->Array.map((o): shown => {
        name: o.name,
        begins: o.begins.name,
        ends: o.ends.name,
        draws: ?o.draws,
        groupBy: ?o.groupBy,
        settings: setFor(o),
      }),
    setOccasion: (~name as named, s) =>
      switch (occasionNamed(named), checkSettings(s)) {
      | (Error(why), _) | (_, Error(why)) => Error(why)
      | (Ok(o), Ok()) =>
        settings->Dict.set(named, s)
        // A twin that waited for nothing (no `every`) waits anew, and is not begun at once.
        twins->Dict.forEach(twin => {
          let p = phaseOf(twin, o)
          if !p.on && !p.due && p.leftMs <= 0. {
            p.leftMs = wait(twin, o)
          }
        })
        Ok()
      },
    play: async (~elapsedMs, ~now, ~clock, ~drawn, sendTo) => {
      // Each group whose wave is due begins one, inside the window; outside it, at its opening.
      occasions->Array.forEach(o => {
        let s = setFor(o)
        switch s.waves {
        | Some(w) if w.share > 0. =>
          let groups: dict<array<(string, twin<'state>)>> = Dict.make()
          sorted()->Array.forEach(((id, t)) => {
            let g = groupOf(t, o)
            groups->Dict.set(g, groups->Dict.get(g)->Option.getOr([])->Array.concat([(id, t)]))
          })
          groups
          ->Dict.toArray
          ->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
          ->Array.forEach(((group, members)) => {
            let key = `${o.name}/${group}`
            let random = waveRandom(key)
            let left =
              waveLeft
              ->Dict.get(key)
              ->Option.getOr(w.every.toMs *. Seed.Random.float(random)) -. elapsedMs
            if left > 0. {
              waveLeft->Dict.set(key, left)
            } else if inWindow(s.window, ~clock) {
              startWave(o, members, ~share=w.share, ~spreadMs=w.spreadMs, random)->ignore
              waveLeft->Dict.set(key, between(random, w.every))
            } else {
              waveLeft->Dict.set(key, 0.)
            }
          })
        | _ => ()
        }
      })
      let runs =
        sorted()->Array.flatMap(((id, twin)) =>
          occasions->Array.filterMap(o =>
            step(~id, twin, o, ~elapsedMs, ~now, ~clock, ~drawn, sendTo)
          )
        )
      let _ = await Promise.all(runs)
    },
    wave: async (~name as named, ~group=?, ~share, ~spreadMs, ~now, ~clock, ~drawn, sendTo) =>
      switch occasionNamed(named) {
      | Error(why) => Error(why)
      | Ok(_) if share < 0. || share > 1. => Error("a wave's share is from 0 to 1")
      | Ok(_) if spreadMs < 0. => Error("a wave's spread is 0 or more")
      | Ok(o) =>
        switch membersOf(o, ~group) {
        | [] =>
          Error(
            switch group {
            | Some(g) => `${name} has no instance whose ${o.groupBy->Option.getOr("group")} is ${g}`
            | None => `${name} has no instance`
            },
          )
        | members =>
          let n = startWave(o, members, ~share, ~spreadMs, waveRandom(`${o.name}/@byHand`))
          let runs =
            members->Array.filterMap(((id, twin)) =>
              phaseOf(twin, o).due
                ? step(~id, twin, o, ~elapsedMs=0., ~now, ~clock, ~drawn, sendTo)
                : None
            )
          let _ = await Promise.all(runs)
          Ok(n)
        }
      },
    endAll: async (~name as named, ~group=?, ~now, ~clock, sendTo) =>
      switch occasionNamed(named) {
      | Error(why) => Error(why)
      | Ok(o) =>
        let ending = membersOf(o, ~group)->Array.filter(((_, twin)) => {
          let p = phaseOf(twin, o)
          if p.due {
            p.due = false
            p.leftMs = wait(twin, o)
          }
          p.on
        })
        let runs = ending->Array.filterMap(((id, twin)) => {
          phaseOf(twin, o).leftMs = 0.
          step(~id, twin, o, ~elapsedMs=0., ~now, ~clock, ~drawn=_ => [], sendTo)
        })
        let _ = await Promise.all(runs)
        Ok(ending->Array.length)
      },
    keptPlay: () =>
      JSON.Encode.object(
        Dict.fromArray([
          (
            "settings",
            occasions
            ->Array.map(o => (o.name, settingsJson(setFor(o))))
            ->Dict.fromArray
            ->JSON.Encode.object,
          ),
          (
            "twins",
            twins
            ->Dict.toArray
            ->Array.map(((id, twin)) => (
              id,
              twin.phases->Dict.mapValues(phaseJson)->JSON.Encode.object,
            ))
            ->Dict.fromArray
            ->JSON.Encode.object,
          ),
          ("waves", waveLeft->Dict.mapValues(JSON.Encode.float)->JSON.Encode.object),
        ]),
      ),
    restorePlay: kept =>
      switch kept {
      | Object(d) =>
        switch d->Dict.get("settings") {
        | Some(Object(set)) =>
          occasions->Array.forEach(o =>
            switch set
            ->Dict.get(o.name)
            ->Option.map(v => v->settingsOf(~base=o.settings)) {
            | Some(Ok(s)) => settings->Dict.set(o.name, s)
            | _ => ()
            }
          )
        | _ => ()
        }
        switch d->Dict.get("twins") {
        | Some(Object(all)) =>
          all->Dict.forEachWithKey((phases, id) =>
            switch phases {
            | Object(byName) =>
              restoredPhases->Dict.set(
                id,
                byName
                ->Dict.toArray
                ->Array.filterMap(((o, p)) => phaseOfJson(p)->Option.map(p => (o, p)))
                ->Dict.fromArray,
              )
            | _ => ()
            }
          )
        | _ => ()
        }
        switch d->Dict.get("waves") {
        | Some(Object(all)) =>
          all->Dict.forEachWithKey((left, key) =>
            switch left {
            | Number(ms) => waveLeft->Dict.set(key, ms)
            | _ => ()
            }
          )
        | _ => ()
        }
      | _ => ()
      },
    silence: (~id, ~ticks) =>
      switch twins->Dict.get(id) {
      | None => Error(`${name} has no instance ${id}`)
      | Some(_) if ticks < 1 => Error("a silence lasts at least one tick")
      | Some(twin) =>
        twin.silentFor = ticks
        twin.silenceOnPurpose = true
        Ok()
      },
    reset: (~id) =>
      switch twins->Dict.get(id) {
      | None => Error(`${name} has no instance ${id}`)
      | Some(twin) =>
        // Seeded again as a twin made for its id is, so it draws what a new one would.
        twin.random = randomFor(~seed=seeded.contents, ~kind=name, ~id)
        twin.state = init(~id, ~row=twin.row, ~random=twin.random)
        twin.silentFor = 0
        twin.silenceOnPurpose = false
        twin.kept = []
        twin.held = []
        // Idle in every occasion, each waiting again as a twin just made does.
        twin.phases->Dict.keysToArray->Array.forEach(name => twin.phases->Dict.delete(name))
        Ok()
      },
    twins: () =>
      sorted()->Array.map(((id, twin)) => {
        let fields = [
          ("state", describe(twin.state)),
          ("driftSeconds", JSON.Encode.float(twin.driftMs /. 1000.)),
        ]
        // Where it is in each occasion: in one, due to begin one with a wave, or waiting, and for
        // how many simulated seconds more; and the group it is in for waves.
        let shownOccasions =
          occasions == []
            ? []
            : [
                (
                  "occasions",
                  occasions
                  ->Array.map(o => {
                    let p = phaseOf(twin, o)
                    (
                      o.name,
                      JSON.Encode.object(
                        Dict.fromArray(
                          [
                            ("on", JSON.Encode.bool(p.on)),
                            ("due", JSON.Encode.bool(p.due)),
                            ("leftSeconds", JSON.Encode.float(Math.max(0., p.leftMs) /. 1000.)),
                            ...p.on && p.byHand == Some(true)
                              ? [("byHand", JSON.Encode.bool(true))]
                              : [],
                            ...p.refused->Option.mapOr(
                              [],
                              why => [("refused", JSON.Encode.string(why))],
                            ),
                            ...o.groupBy->Option.mapOr(
                              [],
                              _ => [("group", JSON.Encode.string(groupOf(twin, o)))],
                            ),
                          ],
                        ),
                      ),
                    )
                  })
                  ->Dict.fromArray
                  ->JSON.Encode.object,
                ),
              ]
        let silence =
          twin.silentFor > 0
            ? [
                (
                  "silent",
                  JSON.Encode.object(
                    Dict.fromArray([
                      ("ticks", JSON.Encode.int(twin.silentFor)),
                      ("onPurpose", JSON.Encode.bool(twin.silenceOnPurpose)),
                    ]),
                  ),
                ),
              ]
            : []
        (
          id,
          JSON.Encode.object(
            Dict.fromArray(fields->Array.concat(silence)->Array.concat(shownOccasions)),
          ),
        )
      }),
  }
}

/** Why a thing's occasions cannot be played, if they cannot: each begins and ends with messages
    of the thing's own, groups by a field its view's selection reads, and is set as `checkSettings`
    takes. */
let checkOccasions = (def: thing<'state>): result<unit, string> => {
  let read = def.selection->String.splitByRegExp(/[\s{}]+/)->Array.filterMap(x => x)
  let ownMessage = (m: message<'state>) => def.messages->Array.some(x => x.name == m.name)
  def.occasions
  ->Option.getOr([])
  ->Array.reduce(Ok(), (acc, o) =>
    switch acc {
    | Error(_) => acc
    | Ok() =>
      let about = `${def.name}'s occasion ${o.name}`
      if !ownMessage(o.begins) {
        Error(`${about} begins with ${o.begins.name}, which is not one of its messages`)
      } else if !ownMessage(o.ends) {
        Error(`${about} ends with ${o.ends.name}, which is not one of its messages`)
      } else {
        switch o.groupBy {
        | Some(field) if !(read->Array.includes(field)) =>
          Error(`${about} groups by ${field}, which ${def.view}'s selection does not read`)
        | _ => checkSettings(o.settings)->Result.mapError(why => `${about}: ${why}`)
        }
      }
    }
  )
}

/** A kind of thing, one twin per row of `view`. Throws where its occasions cannot be played, as a
    mistake in the definition, found when the app starts and not as twins that never begin one. */
let thing = (def: thing<'state>): t =>
  switch checkOccasions(def) {
  | Error(why) => failwith(why)
  | Ok() =>
    erase(
      ~name=def.name,
      ~view=Some((def.view, def.idField, def.selection)),
      ~init=def.init,
      ~timers=def.timers,
      ~messages=def.messages,
      ~told=def.told->Option.getOr([]),
      ~occasions=def.occasions->Option.getOr([]),
      ~describe=def.describe,
    )
  }

/** A kind of service: one twin, named as the kind. */
let service = (def: service<'state>): t => {
  let kind = erase(
    ~name=def.name,
    ~view=None,
    ~init=(~id as _, ~row as _, ~random) => def.init(~random),
    ~timers=def.timers,
    ~messages=def.messages,
    ~told=def.told->Option.getOr([]),
    ~occasions=[],
    ~describe=def.describe,
  )
  {
    ...kind,
    sync: (~seed, _) => kind.sync(~seed, [(def.name, JSON.Encode.null)]),
  }
}
