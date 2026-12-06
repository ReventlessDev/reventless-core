open JestGlobals
open ReventlessSeed

// A twin's occasions: a session a driver begins and ends, played by the kind's own messages, with
// a token drawn from another view's rows; as often and as long as its ranges say, in the hours of
// its window, and in waves over a share of a site's chargers, by themselves or by hand.

let minute = 60_000.
let minutes = (a, b): Standin.Kind.span => {fromMs: a *. minute, toMs: b *. minute}

type state = {session: option<string>}

let tokens: Standin.Kind.draw = {field: "token", view: "Drivers", from: "token"}

let begin: Standin.Kind.message<state> = {
  name: "begin",
  build: (~id, _s, ~fields, ~now) =>
    switch fields->Dict.get("token") {
    | Some(String(token)) =>
      let session = `${id}-${now->Date.getTime->Float.toString}`
      Ok({
        state: {session: Some(session)},
        sends: [
          {
            slice: "Begin",
            body: JSON.Encode.object(
              Dict.fromArray([
                ("session", JSON.Encode.string(session)),
                ("token", JSON.Encode.string(token)),
              ]),
            ),
          },
        ],
      })
    | _ => Error("begin needs token")
    },
}

let end_: Standin.Kind.message<state> = {
  name: "end",
  build: (~id as _, s, ~fields as _, ~now as _) =>
    switch s.session {
    | None => Error("no session to end")
    | Some(session) =>
      Ok({
        state: {session: None},
        sends: [
          {
            slice: "End",
            body: JSON.Encode.object(Dict.fromArray([("session", JSON.Encode.string(session))])),
          },
        ],
      })
    },
}

let own: Standin.Kind.settings = {every: minutes(10., 20.), lasts: minutes(30., 40.)}

let def = (~settings=own, ~messages=[begin, end_], ~selection="chargerId siteId") => {
  Standin.Kind.name: "Charger",
  view: "Chargers",
  idField: "chargerId",
  selection,
  init: (~id as _, ~row as _, ~random as _) => {session: None},
  timers: [],
  messages,
  occasions: [
    {name: "session", begins: begin, ends: end_, draws: [tokens], groupBy: "siteId", settings},
  ],
  describe: s =>
    JSON.Encode.object(
      Dict.fromArray([("session", s.session->Option.mapOr(JSON.Null, JSON.Encode.string))]),
    ),
}

/** A charger whose sessions begin with a driver's token and end, by hand or by themselves. */
let make = (~settings=own) => Standin.Thing.make(def(~settings))

/** Bays at sites: `[("s1", 2)]` is bay s1-1 and s1-2 at site s1. */
let at = (sites: array<(string, int)>) =>
  sites->Array.flatMap(((site, n)) =>
    Array.fromInitializer(~length=n, i => {
      let id = `${site}-${(i + 1)->Int.toString}`
      (id, JSON.parseOrThrow(`{"chargerId": "${id}", "siteId": "${site}"}`))
    })
  )

let now = Date.fromString("2026-11-20T10:00:00.000Z")
// Ten in the morning, by the twins' clock in this machine's zone.
let morning = Date.makeWithYMDHM(~year=2026, ~month=10, ~day=20, ~hours=10, ~minutes=0)

let pool = Array.fromInitializer(~length=12, i => JSON.Encode.string(`AMP-${i->Int.toString}`))
let quiet = async (~kind as _, ~id as _, _) => Ok()

/** A door that refuses every session begun with `token`, as the app refuses an unknown one, and
    takes the rest; what it was sent goes into `sent`. */
let refusing = (~token, sent) =>
  async (~kind as _, ~id, send: Standin.send) => {
    sent->Array.push((id, send))
    send.slice == "Begin" && send.body->Seed.Commands.str("token") == Some(token)
      ? Error("UnknownChargingToken")
      : Ok()
  }

/** The kind's sends over `steps` simulated minutes, a minute a step, from `from` by the twins'
    clock, with `pool` to draw from: each with the step it went out at. A begin with `refuse` is
    refused. */
let play = async (kind: Standin.Kind.t, ~steps, ~pool, ~from=morning, ~refuse="") => {
  let sent = []
  for i in 1 to steps {
    await kind.play(
      ~elapsedMs=minute,
      ~now,
      ~clock=Date.fromTime(from->Date.getTime +. Int.toFloat(i) *. minute),
      ~drawn=d => d == tokens ? pool : [],
      async (~kind as _, ~id, send: Standin.send) => {
        sent->Array.push((i, id, send))
        send.slice == "Begin" && send.body->Seed.Commands.str("token") == Some(refuse)
          ? Error("UnknownChargingToken")
          : Ok()
      },
    )
  }
  sent
}

let slices = sent => sent->Array.map(((_, _, s: Standin.send)) => s.slice)
let ofSlice = (sent, slice) => sent->Array.filter(((_, _, s: Standin.send)) => s.slice == slice)
let tokenOf = (s: Standin.send) => s.body->Seed.Commands.str("token")

let occasion = (kind: Standin.Kind.t, id) =>
  kind.twins()
  ->Array.find(((twin, _)) => twin == id)
  ->Option.flatMap(((_, t)) => t->Seed.Commands.get("occasions"))
  ->Option.flatMap(o => o->Seed.Commands.get("session"))

describe("Standin.Kind occasions:", () => {
  test(
    "a twin begins one with a drawn value, lasts as long as its range, and waits as long as its own",
    async () => {
      let kind = make()
      let _ = kind.sync(~seed=3, at([("s1", 1)]))
      let sent = await play(kind, ~steps=150, ~pool)
      let begins = sent->ofSlice("Begin")
      let ends = sent->ofSlice("End")
      switch (begins[0], begins[1], ends[0]) {
      | (Some((b1, _, first)), Some((b2, _, _)), Some((e1, _, _))) =>
        // The first wait is up to the longest; the step after a wait or a length is over.
        expect(b1 <= 21)->toBe(true)
        expect((e1 - b1 >= 30 && e1 - b1 <= 41, b2 - e1 >= 10 && b2 - e1 <= 21))->toEqual((
          true,
          true,
        ))
        expect(
          pool->Array.some(t => JSON.Encode.string(tokenOf(first)->Option.getOr("")) == t),
        )->toBe(true)
      | _ => failwith("expected two sessions begun and one ended")
      }
    },
  )

  test("with nothing to draw, none begins", async () => {
    let kind = make()
    let _ = kind.sync(~seed=3, at([("s1", 1)]))
    expect(await play(kind, ~steps=60, ~pool=[]))->toEqual([])
  })

  test(
    "a value one twin holds is not drawn by another: a driver charges at one bay at a time",
    async () => {
      let kind = make(~settings={every: minutes(1., 2.), lasts: minutes(30., 40.)})
      let _ = kind.sync(~seed=3, at([("s1", 3)]))
      let sent = await play(kind, ~steps=240, ~pool=[JSON.Encode.string("AMP-0")])
      // Sessions follow each other, never two at once.
      let open_ = ref(0)
      let most = ref(0)
      sent->Array.forEach(
        ((_, _, s)) => {
          open_ := open_.contents + (s.slice == "Begin" ? 1 : -1)
          most := Math.Int.max(most.contents, open_.contents)
        },
      )
      expect((most.contents, sent->ofSlice("Begin")->Array.length > 2))->toEqual((1, true))
    },
  )

  test("outside its window none begins, and one begun inside lasts its time", async () => {
    let window: Standin.Kind.window = {fromMinute: 7 * 60, toMinute: 22 * 60}
    let kind = make(~settings={...own, window})
    let _ = kind.sync(~seed=3, at([("s1", 4)]))
    let from = Date.makeWithYMDHM(~year=2026, ~month=10, ~day=20, ~hours=21, ~minutes=0)
    let sent = await play(kind, ~steps=12 * 60, ~pool, ~from)
    let hourOf = step =>
      Date.fromTime(from->Date.getTime +. Int.toFloat(step) *. minute)->Date.getHours
    let begunAt = sent->ofSlice("Begin")->Array.map(((step, _, _)) => hourOf(step))
    expect(begunAt->Array.every(h => h >= 7 && h < 22))->toBe(true)
    expect(begunAt->Array.some(h => h == 21) && begunAt->Array.some(h => h == 7 || h == 8))->toBe(
      true,
    )
    // Some session begun before ten at night ended after it.
    expect(sent->ofSlice("End")->Array.some(((step, _, _)) => hourOf(step) == 22))->toBe(true)
  })

  test(
    "a wave begins on a share of each site's bays, together, and on none of another's",
    async () => {
      let kind = make(
        ~settings={
          every: minutes(0., 0.),
          lasts: minutes(30., 40.),
          waves: {every: minutes(60., 60.), share: 0.5, spreadMs: 0.},
        },
      )
      let _ = kind.sync(~seed=3, at([("s1", 4), ("s2", 4)]))
      let sent = await play(kind, ~steps=60, ~pool)
      let begins = sent->ofSlice("Begin")
      let site = id => id->String.slice(~start=0, ~end=2)
      ["s1", "s2"]->Array.forEach(
        s => {
          let here = begins->Array.filter(((_, id, _)) => site(id) == s)
          let steps = here->Array.map(((step, _, _)) => step)->Set.fromArray
          expect((here->Array.length, steps->Set.size))->toEqual((2, 1))
        },
      )
      expect(occasion(kind, "s1-1")->Option.flatMap(o => o->Seed.Commands.str("group")))->toEqual(
        Some("s1"),
      )
    },
  )

  test(
    "a wave by hand begins on a site's idle bays at once, and ending them all ends that site's",
    async () => {
      let kind = make(~settings={...own, every: minutes(0., 0.)})
      let _ = kind.sync(~seed=3, at([("s1", 3), ("s2", 2)]))
      let sent = []
      let to = async (~kind as _, ~id, send) => {
        sent->Array.push((id, send))
        Ok()
      }
      let wave = (~group=?, ~share=1., ~spreadMs=0.) =>
        kind.wave(
          ~name="session",
          ~group?,
          ~share,
          ~spreadMs,
          ~now,
          ~clock=morning,
          ~drawn=_ => pool,
          to,
        )
      expect(await wave(~group="s1"))->toEqual(Ok(3))
      expect(sent->Array.map(((id, s: Standin.send)) => (id, s.slice)))->toEqual([
        ("s1-1", "Begin"),
        ("s1-2", "Begin"),
        ("s1-3", "Begin"),
      ])
      // No two began with one token.
      expect(sent->Array.map(((_, s)) => tokenOf(s))->Set.fromArray->Set.size)->toBe(3)
      // Those under way are not chosen again; a share of all picks among the idle.
      expect(await wave(~share=0.4))->toEqual(Ok(2))
      expect(await wave(~group="s9"))->toEqual(Error("Charger has no instance whose siteId is s9"))
      sent->Array.splice(~start=0, ~remove=Array.length(sent), ~insert=[])
      expect(await kind.endAll(~name="session", ~group="s1", ~now, ~clock=morning, to))->toEqual(
        Ok(3),
      )
      expect(sent->Array.map(((id, s)) => (id, s.slice)))->toEqual([
        ("s1-1", "End"),
        ("s1-2", "End"),
        ("s1-3", "End"),
      ])
    },
  )

  test("a wave spread over minutes begins its bays at their own times", async () => {
    let kind = make(~settings={...own, every: minutes(0., 0.)})
    let _ = kind.sync(~seed=5, at([("s1", 4)]))
    expect(
      await kind.wave(
        ~name="session",
        ~group="s1",
        ~share=1.,
        ~spreadMs=20. *. minute,
        ~now,
        ~clock=morning,
        ~drawn=_ => pool,
        quiet,
      ),
    )->toEqual(Ok(4))
    let begins = (await play(kind, ~steps=20, ~pool))->ofSlice("Begin")
    expect((
      begins->Array.length,
      begins->Array.map(((step, _, _)) => step)->Set.fromArray->Set.size > 1,
    ))->toEqual((4, true))
  })

  test(
    "a begin the app refuses is not under way: the twin says why, never ends it, and tries again",
    async () => {
      let kind = make(~settings={every: minutes(5., 10.), lasts: minutes(30., 40.)})
      let _ = kind.sync(~seed=3, at([("s1", 1)]))
      let sent = await play(kind, ~steps=120, ~pool=[JSON.Encode.string("AMP-0")], ~refuse="AMP-0")
      expect((sent->ofSlice("Begin")->Array.length > 3, sent->ofSlice("End")))->toEqual((true, []))
      let o = occasion(kind, "s1-1")
      expect((
        o->Option.flatMap(o => o->Seed.Commands.get("on")),
        o->Option.flatMap(o => o->Seed.Commands.str("refused")),
      ))->toEqual((Some(JSON.Boolean(false)), Some("UnknownChargingToken")))
    },
  )

  test(
    "a refused token is let go at once, and every session ended is one the app took",
    async () => {
      let kind = make(~settings={every: minutes(1., 2.), lasts: minutes(30., 40.)})
      let _ = kind.sync(~seed=3, at([("s1", 2)]))
      let pool = ["AMP-0", "AMP-1"]->Array.map(JSON.Encode.string)
      let sent = await play(kind, ~steps=60, ~pool, ~refuse="AMP-0")
      let taken =
        sent
        ->ofSlice("Begin")
        ->Array.filter(((_, _, s)) => tokenOf(s) == Some("AMP-1"))
        ->Array.length
      expect(taken >= 1 && sent->ofSlice("End")->Array.length <= taken)->toBe(true)
    },
  )

  test("begun by hand and refused, it is not under way, and the state is as before", async () => {
    let kind = make()
    let _ = kind.sync(~seed=3, at([("s1", 1)]))
    let sent = []
    let door = refusing(~token="AMP-0", sent)
    let begin = token =>
      kind.byHand(
        ~id="s1-1",
        ~message="begin",
        ~fields=Dict.fromArray([("token", JSON.Encode.string(token))]),
        ~now,
        door,
      )
    let seen = () => {
      let twin = kind.twins()->Array.find(((id, _)) => id == "s1-1")->Option.map(((_, t)) => t)
      let o = occasion(kind, "s1-1")
      (
        twin
        ->Option.flatMap(t => t->Seed.Commands.get("state"))
        ->Option.flatMap(s => s->Seed.Commands.get("session")),
        o->Option.flatMap(o => o->Seed.Commands.get("on")),
        o->Option.flatMap(o => o->Seed.Commands.str("refused")),
      )
    }
    expect(await begin("AMP-0"))->toEqual(Ok())
    expect(seen())->toEqual((
      Some(JSON.Null),
      Some(JSON.Boolean(false)),
      Some("UnknownChargingToken"),
    ))
    expect(await begin("AMP-1"))->toEqual(Ok())
    switch seen() {
    | (Some(String(_)), Some(Boolean(true)), None) => ()
    | other =>
      failwith(`expected a session under way, not ${JSON.stringifyAny(other)->Option.getOr("")}`)
    }
  })

  test("in a wave, a bay whose begin is refused drops out, and the others go on", async () => {
    let kind = make(~settings={...own, every: minutes(0., 0.)})
    let _ = kind.sync(~seed=3, at([("s1", 3)]))
    let sent = []
    let pool = ["AMP-0", "AMP-1", "AMP-2"]->Array.map(JSON.Encode.string)
    expect(
      await kind.wave(
        ~name="session",
        ~group="s1",
        ~share=1.,
        ~spreadMs=0.,
        ~now,
        ~clock=morning,
        ~drawn=_ => pool,
        refusing(~token="AMP-0", sent),
      ),
    )->toEqual(Ok(3))
    let on =
      ["s1-1", "s1-2", "s1-3"]->Array.filter(
        id =>
          occasion(kind, id)->Option.flatMap(o => o->Seed.Commands.get("on")) ==
            Some(JSON.Boolean(true)),
      )
    expect(on->Array.length)->toBe(2)
  })

  test(
    "one set to begin every 0 begins none, an ongoing one still ends, and wrong settings are refused",
    async () => {
      let kind = make()
      let _ = kind.sync(~seed=3, at([("s1", 1)]))
      expect(
        await kind.wave(
          ~name="session",
          ~share=1.,
          ~spreadMs=0.,
          ~now,
          ~clock=morning,
          ~drawn=_ => pool,
          quiet,
        ),
      )->toEqual(Ok(1))
      expect(kind.setOccasion(~name="session", {...own, every: minutes(0., 0.)}))->toEqual(Ok())
      expect(slices(await play(kind, ~steps=120, ~pool)))->toEqual(["End"])
      expect(kind.setOccasion(~name="visit", own))->toEqual(Error("Charger has no occasion visit"))
      expect(
        kind.setOccasion(~name="session", {...own, lasts: minutes(20., 10.)})->Result.isError,
      )->toBe(true)
      expect(
        kind.setOccasion(
          ~name="session",
          {...own, waves: {every: minutes(60., 60.), share: 2., spreadMs: 0.}},
        ),
      )->toEqual(Error("a wave's share is from 0 to 1"))
    },
  )

  test(
    "a session begun by hand shows in the twin as begun by hand, and lasts until it is ended by hand",
    async () => {
      let kind = make()
      let _ = kind.sync(~seed=3, at([("s1", 1)]))
      let fields = Dict.fromArray([("token", JSON.Encode.string("AMP-2"))])
      let _ = await kind.byHand(~id="s1-1", ~message="begin", ~fields, ~now, quiet)
      let field = name => occasion(kind, "s1-1")->Option.flatMap(o => o->Seed.Commands.get(name))
      expect((field("on"), field("byHand")))->toEqual((
        Some(JSON.Boolean(true)),
        Some(JSON.Boolean(true)),
      ))
      expect(slices(await play(kind, ~steps=600, ~pool=[])))->toEqual([])
      expect(field("on"))->toEqual(Some(JSON.Boolean(true)))
      let _ = await kind.byHand(~id="s1-1", ~message="end", ~fields=Dict.make(), ~now, quiet)
      expect((field("on"), field("byHand")))->toEqual((Some(JSON.Boolean(false)), None))
    },
  )

  test(
    "its settings, each twin's place and each site's wave are kept, and handed to the next run",
    async () => {
      let settings: Standin.Kind.settings = {
        ...own,
        window: {fromMinute: 22 * 60, toMinute: 6 * 60},
        waves: {every: minutes(90., 120.), share: 0.25, spreadMs: 5. *. minute},
      }
      let kind = make()
      let _ = kind.sync(~seed=3, at([("s1", 2)]))
      let fields = Dict.fromArray([("token", JSON.Encode.string("AMP-1"))])
      let _ = await kind.byHand(~id="s1-1", ~message="begin", ~fields, ~now, quiet)
      expect(kind.setOccasion(~name="session", settings))->toEqual(Ok())
      let _ = await play(kind, ~steps=3, ~pool)
      let kept = kind.keptPlay()
      let next = make()
      next.restorePlay(kept)
      let _ = next.sync(~seed=3, at([("s1", 2)]))
      expect(next.occasions()->Array.map(o => o.settings))->toEqual([settings])
      expect(next.keptPlay())->toEqual(kept)
    },
  )

  test("settings are read as a person writes them, in minutes and times of the day", async () => {
    let json = JSON.parseOrThrow(`{"every": {"from": 60, "to": 240}, "lasts": 45, "window": {"from": "07:00", "to": "22:30"}, "waves": {"every": {"from": 120, "to": 180}, "share": 0.3, "spread": 15}}`)
    let read = Standin.Kind.settingsOf(json, ~base=own, ~unitMs=minute)
    expect(read)->toEqual(
      Ok({
        Standin.Kind.every: minutes(60., 240.),
        lasts: minutes(45., 45.),
        window: {fromMinute: 7 * 60, toMinute: 22 * 60 + 30},
        waves: {every: minutes(120., 180.), share: 0.3, spreadMs: 15. *. minute},
      }),
    )
    switch read {
    | Ok(s) =>
      expect(
        Standin.Kind.settingsJson(s, ~unitMs=minute)->Standin.Kind.settingsOf(
          ~base=own,
          ~unitMs=minute,
        ),
      )->toEqual(read)
      expect(
        Standin.Kind.settingsOf(JSON.parseOrThrow(`{"window": null, "waves": null}`), ~base=s),
      )->toEqual(Ok({Standin.Kind.every: s.every, lasts: s.lasts}))
    | Error(_) => ()
    }
    expect(
      Standin.Kind.settingsOf(
        JSON.parseOrThrow(`{"window": {"from": "7", "to": "22:00"}}`),
        ~base=own,
      )->Result.isError,
    )->toBe(true)
  })

  test("a thing whose occasion cannot be played is not made", async () => {
    let other: Standin.Kind.message<state> = {...begin, name: "plugIn"}
    let refusal = d =>
      switch Standin.Thing.make(d) {
      | _ => None
      | exception Failure(why) => Some(why)
      }
    expect(refusal(def(~messages=[other, end_])))->toEqual(
      Some("Charger's occasion session begins with begin, which is not one of its messages"),
    )
    expect(refusal(def(~selection="chargerId")))->toEqual(
      Some("Charger's occasion session groups by siteId, which Chargers's selection does not read"),
    )
  })
})
