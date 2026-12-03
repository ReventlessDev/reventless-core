# @reventlessdev/reventless-standin

Stand-ins for the things and services at an app's edge: a charger that sends its meter readings,
a payment provider that confirms. In development none of them is there; a stand-in plays one.

A stand-in is a client of the platform's public doors only. It reads the app's views through
GraphQL, and sends what the real thing sends **through the door the real thing will use**: the
inbound translation's webhook, signed with the door's secret.

## Kinds and twins

A **kind** is defined once, for a thing or a service, with its state, its timers and the messages
it may send:

```rescript
let charger = Standin.Thing.make({
  name: "Charger",
  view: "Charging_Chargers",        // one twin per row
  idField: "chargerId",
  selection: "chargerId maxPowerKw",
  init: (~id, ~row, ~random) => {...},
  timers: [{name: "meter", everyMs: 60_000., run: (~id, state, ~elapsedMs, ~random, ~now) => {...}}],
  messages: [],                     // sent by hand, for one twin
  describe: state => ...,           // the state as a person reads it
})
```

A **thing** has one twin per row of the view that lists it; a row added later gets a twin at the
next read, one removed loses it. A **service** has one twin.

## Time

Timers run forward only. A **speed** (`Seed.Pace.parseSpeed`, `10x`) shortens every interval; a
step is told the simulated interval it covers, so a value that grows with time (energy from power)
is computed from it, while every time a send carries is the true one.

Every twin draws its random values from its own generator, seeded by the run's seed, the kind and
its id, so a run started with one seed sends the same values.

## Occasions

Some of what a thing sends comes in pairs around a stretch of time: a charging session begins when
a driver plugs in and ends when they leave. A thing's **occasions** name such a pair of its own
messages, and the runtime plays them by itself on each twin:

```rescript
let minutes = (a, b): Standin.Kind.span => {fromMs: a *. 60_000., toMs: b *. 60_000.}

occasions: [{
  name: "session",
  begins: startSession,             // the kind's own messages, built as by hand
  ends: endSession,
  draws: [{field: "chargingToken", view: "Charging_Drivers", from: "chargingToken"}],
  groupBy: "siteId",                // a field the view's selection reads
  settings: {
    every: minutes(120., 480.),     // a bay begins one on its own after 2 to 8 hours idle
    lasts: minutes(20., 90.),       // and it lasts 20 to 90 minutes
    window: {fromMinute: 7 * 60, toMinute: 22 * 60},
    waves: {every: minutes(180., 300.), share: 0.4, spreadMs: 15. *. 60_000.},
  },
}],
```

- **every** and **lasts** are ranges, each wait and length drawn anywhere in them from the twin's
  own generator; `every` of 0 to 0 begins none on their own.
- A **draw** fills a field the begin message needs from a value another view lists, so a session
  begins with a driver's real token. A value one twin holds while its occasion is under way is not
  drawn by another, so a driver charges at one bay at a time; with none free, none begins.
- A **window** keeps beginnings to the hours of the day, by the runtime's clock: the true time when
  it starts, moved on at the run's speed, so at 60x a day passes in 24 minutes. One begun inside
  lasts its time.
- **Waves** begin many together, as a car park fills: every so often each group (the twins whose
  rows hold one `groupBy` value: a site) begins one on a `share` of its idle twins, within
  `spreadMs` of each other, inside the window.

A twin is in an occasion once the app has taken its beginning, as a charger only charges once the
backend has said yes. While the app is asked, it holds what it drew; refused (an unknown token, a
bay out of order), it lets go of it, keeps the state it had, says why in its state (`refused`),
never sends the end, and waits as after one it ended; in a wave, it drops out. A beginning sent by
hand is taken or refused alike.

`Standin.Runtime.wave` begins one by hand on a share of a group (or of all), at once or spread;
`Standin.Runtime.endAll` ends every one under way in a group. A session begun or ended by hand is
one the runtime knows of, and ends by itself in its time. `Standin.Runtime.setOccasion` changes the
settings while it runs; they are kept with the twins' states, with each twin's and group's place.

`Thing.make` refuses an occasion whose messages are not the thing's own, or whose `groupBy` the
view's selection does not read: a mistake found when the app starts, not as twins that never
begin one.

A local platform serves them under `/__inmemory/standins`: `POST /occasion` (`{kind, occasion,
every?, lasts?, window?, waves?}`, in minutes and `"07:00"` times; a part left out stays, a
`window` or `waves` of null is taken away), `POST /wave` (`{kind, occasion, group?, share?,
spread?}`) and `POST /end` (`{kind, occasion, group?}`), and as the `local_standin_occasion`,
`local_standin_wave` and `local_standin_end` tools. Its stand-ins read the views in the groups that
see every owner's rows, so a draw from an owner-scoped view sees them all.

## Behaving as things do

A stand-in kinder than the thing makes every run green. Each kind has four rates, on by default
and low (`Standin.Kind.calm`), changed while it runs with `Standin.Runtime.setRates`:

- **silence**: a twin stops sending for a few ticks and comes back, half the time with the
  readings it kept; `Standin.Runtime.silence` silences one on purpose, which its state says;
- **repeats**: a send goes out twice;
- **late**: a send is held and goes out after a newer one;
- **drift**: a twin's own clock is off by seconds, in the times it writes, never in the signature.

Each twin draws them from a generator of its own, so a run is the same under one seed, and
`Standin.Kind.exact` turns all four off.

## Running

```rescript
let runtime = Standin.Runtime.make(~client, ~doors, ~commands, ~kinds=[charger], ~speed=10., ())
await runtime->Standin.Runtime.start
await runtime->Standin.Runtime.stop   // ends every timer, waits for the sends under way
```

`Standin.Doors.fromRegistryEntry` reads what a running local platform publishes: where to read
views and log in, and each door with its secret. `Seed.Commands.checkBody` checks every body
against the API's description before it is sent.

## License

Apache-2.0
