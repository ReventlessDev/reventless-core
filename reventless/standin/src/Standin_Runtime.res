// Runs stand-ins against a platform: reads the views that list its things,
// keeps a twin per row, runs each kind's timers at a speed, and posts what the
// twins send to the inbound translations' doors. A client of the public doors
// only: views are read through GraphQL, sends go through the webhook doors.

open ReventlessSeed

/** One post through a door, as the door answered it: its status, and why it was refused when
    the door said (`ChargerNotUnderSite`). */
type sent = {
  kind: string,
  id: string,
  slice: string,
  body: JSON.t,
  status: int,
  at: string,
  error?: string,
}

/** A send as JSON, as it is served and kept between runs. */
let sentToJson = (s: sent): JSON.t =>
  JSON.Encode.object(
    Dict.fromArray(
      [
        ("kind", JSON.Encode.string(s.kind)),
        ("id", JSON.Encode.string(s.id)),
        ("slice", JSON.Encode.string(s.slice)),
        ("status", JSON.Encode.int(s.status)),
        ("at", JSON.Encode.string(s.at)),
        ("body", s.body),
        ...s.error->Option.mapOr([], e => [("error", JSON.Encode.string(e))]),
      ],
    ),
  )

/** A send kept by an earlier run; none where it is not one. */
let sentOfJson = (json: JSON.t): option<sent> =>
  switch json {
  | Object(d) =>
    let str = k =>
      switch d->Dict.get(k) {
      | Some(String(v)) => Some(v)
      | _ => None
      }
    switch (str("kind"), str("id"), str("slice"), d->Dict.get("status"), str("at")) {
    | (Some(kind), Some(id), Some(slice), Some(Number(status)), Some(at)) =>
      Some({
        kind,
        id,
        slice,
        body: d->Dict.get("body")->Option.getOr(JSON.Null),
        status: status->Float.toInt,
        at,
        error: ?str("error"),
      })
    | _ => None
    }
  | _ => None
  }

/** Why a door refused a post, as its answer says (`{"error": "ChargerNotUnderSite"}`); none for
    a post it took, or an answer that says nothing. */
let refusalOf = (~status: int, body: string): option<string> =>
  if status >= 200 && status < 300 {
    None
  } else if status == 0 {
    Some(body)
  } else {
    switch JSON.parseOrThrow(body) {
    | Object(d) =>
      switch d->Dict.get("error") {
      | Some(String(e)) if e != "" => Some(e)
      | _ => None
      }
    | _ => None
    | exception _ => body == "" ? None : Some(body)
    }
  }

type t = {
  client: Seed.Client.t,
  doors: array<Standin_Doors.door>,
  commands: Seed.Commands.t,
  kinds: array<Standin_Kind.t>,
  speed: Seed.Pace.speed,
  seed: int,
  refreshMs: int,
  // Called for every post; the runtime keeps the last ones too.
  onSent: sent => unit,
  mutable recent: array<sent>,
  // Each twin's last send, by `twinKey`: kept when newer sends of others push it out of `recent`.
  mutable last: dict<sent>,
  mutable handles: array<NodeTimers.timeout>,
  mutable inFlight: array<promise<unit>>,
  mutable running: bool,
  // Kinds whose occasions are switched off: none begins or ends by itself; by hand they still do.
  mutable off: array<string>,
  // Timers switched off, by `timerKey`: they do not run; by hand the kind still sends.
  mutable timersOff: array<string>,
  // Each timer's interval where it was changed while running, by `timerKey`, in simulated ms.
  mutable every: dict<float>,
  // The running interval of each timer, by `timerKey`.
  mutable timerHandles: dict<NodeTimers.timeout>,
  // The file the twins' states are kept in between runs, `{kind: {id: state}}`; none, they start
  // afresh each run.
  keepIn?: string,
  // What the occasions draw from, as last read: each draw's values, by its view and field.
  mutable drawn: dict<array<JSON.t>>,
  // The twins' time of day, in milliseconds since the epoch: the true time when the run starts,
  // and moved on with the occasions at the run's speed, so a window of hours passes in minutes at
  // 60x. None before it starts.
  mutable clockMs: option<float>,
}

/** How often the occasions are moved on, in simulated time. */
let playEveryMs = 60_000.

/** The key a draw's values are kept under. */
let drawKey = (d: Standin_Kind.draw) => `${d.view} ${d.from}`

/** Where the occasions' settings and places are kept in the run's file, beside the kinds'. */
let playKey = "@occasions"

/** Where the timers' intervals are kept in the run's file, beside the kinds'. */
let timersKey = "@timers"

/** Where the last sends, and each twin's last one, are kept in the run's file. */
let recentKey = "@recent"
let lastKey = "@last"

/** A twin of a kind, as one key. */
let twinKey = (~kind: string, ~id: string) => `${kind}/${id}`

/** A timer of a kind, as one key. */
let timerKey = (~kind: string, ~timer: string) => `${kind}/${timer}`

let keep = 200

let make = (
  ~client,
  ~doors,
  ~commands,
  ~kinds,
  ~speed=1.,
  ~seed=1,
  ~refreshMs=60_000,
  ~onSent=_ => (),
  ~keepIn=?,
  ~off=[],
  ~timersOff=[],
  (),
): t => {
  client,
  doors,
  commands,
  kinds,
  speed,
  seed,
  refreshMs,
  onSent,
  recent: [],
  last: Dict.make(),
  handles: [],
  inFlight: [],
  running: false,
  off,
  timersOff,
  every: Dict.make(),
  timerHandles: Dict.make(),
  ?keepIn,
  drawn: Dict.make(),
  clockMs: None,
}

/** The twins' time of day: the simulated clock, or the true time before the run starts. */
let clock = (r: t): Date.t => Date.fromTime(r.clockMs->Option.getOr(Date.now()))

/** Writes every twin's state to the run's file; nothing where it keeps none, or it cannot be
    written (the next run then starts those twins afresh). */
let save = (r: t): unit =>
  switch r.keepIn {
  | None => ()
  | Some(path) =>
    let all = r.kinds->Array.map(k => (k.name, JSON.Encode.object(k.kept())))->Dict.fromArray
    all->Dict.set(
      playKey,
      r.kinds->Array.map(k => (k.name, k.keptPlay()))->Dict.fromArray->JSON.Encode.object,
    )
    all->Dict.set(timersKey, r.every->Dict.mapValues(JSON.Encode.float)->JSON.Encode.object)
    all->Dict.set(recentKey, r.recent->Array.map(sentToJson)->JSON.Encode.array)
    all->Dict.set(lastKey, r.last->Dict.mapValues(sentToJson)->JSON.Encode.object)
    try {
      NodeFs.mkdirSync(NodePath.dirname(path), {recursive: true})
      NodeFs.writeFileSync(path, JSON.stringify(JSON.Encode.object(all)))
    } catch {
    | _ => Console.error(`[Standin] the twins' states could not be kept in ${path}`)
    }
  }

/** Hands each kind the states an earlier run kept, for the twins it makes next. */
let load = (r: t): unit =>
  switch r.keepIn {
  | None => ()
  | Some(path) =>
    switch NodeFs.readFileSync(path)->JSON.parseOrThrow {
    | Object(all) =>
      r.kinds->Array.forEach(k =>
        switch all->Dict.get(k.name) {
        | Some(Object(states)) => k.restore(states)
        | _ => ()
        }
      )
      switch all->Dict.get(playKey) {
      | Some(Object(play)) =>
        r.kinds->Array.forEach(k => play->Dict.get(k.name)->Option.forEach(k.restorePlay))
      | _ => ()
      }
      switch all->Dict.get(recentKey) {
      | Some(Array(xs)) => r.recent = xs->Array.filterMap(sentOfJson)->Array.slice(~start=-keep)
      | _ => ()
      }
      switch all->Dict.get(lastKey) {
      | Some(Object(xs)) =>
        xs
        ->Dict.toArray
        ->Array.forEach(((key, x)) => sentOfJson(x)->Option.forEach(s => r.last->Dict.set(key, s)))
      | _ => ()
      }
      switch all->Dict.get(timersKey) {
      | Some(Object(every)) =>
        every
        ->Dict.toArray
        ->Array.forEach(((key, ms)) =>
          switch ms {
          | Number(ms) if ms > 0. => r.every->Dict.set(key, ms)
          | _ => ()
          }
        )
      | _ => ()
      }
    | _ => ()
    | exception _ => ()
    }
  }

/** Whether every send a kind declares has a door and a mutation to check it by;
    the first one that has not. */
let check = (r: t, ~slices: array<string>): result<unit, string> =>
  switch slices->Array.find(slice =>
    r.doors->Standin_Doors.find(~slice)->Option.isNone ||
      !(r.commands->Seed.Commands.describesSlice(~slice))
  ) {
  | Some(slice) =>
    Error(`no door, or no mutation to check its body by, for the inbound translation ${slice}`)
  | None => Ok()
  }

/** Posts through the doors, and answers with whether the door took it, or why not (its refusal,
    its status, or that it was not sent); `collect` also hears this call's records, which the
    kept list cannot say once it is full and every new one pushes out the oldest. */
let send = (r: t, ~collect: sent => unit=_ => ()): Standin_Kind.sendTo =>
  (~kind, ~id, send) => {
    let work = async () =>
      switch r.doors->Standin_Doors.find(~slice=send.slice) {
      | Some(door) if r.commands->Seed.Commands.describesSlice(~slice=send.slice) =>
        switch r.commands->Seed.Commands.checkDoorBody(~slice=send.slice, send.body) {
        | Error(why) =>
          Console.error(`[Standin] ${kind} ${id}: not sent — ${why}`)
          Error(`not sent: ${why}`)
        | Ok() =>
          let now = Date.now()
          let answer = try await door->Standin_Doors.post(
            ~body=JSON.stringify(send.body),
            ~nowSeconds=now /. 1000.,
          ) catch {
          | _ => {status: 0, body: "unreachable"}
          }
          let record = {
            kind,
            id,
            slice: send.slice,
            body: send.body,
            status: answer.status,
            at: Date.fromTime(now)->Date.toISOString,
            error: ?refusalOf(~status=answer.status, answer.body),
          }
          r.recent = r.recent->Array.concat([record])->Array.slice(~start=-keep)
          r.last->Dict.set(twinKey(~kind, ~id), record)
          r.onSent(record)
          collect(record)
          if answer.status >= 300 || answer.status == 0 {
            Console.error(
              `[Standin] ${kind} ${id}: ${send.slice} answered ${answer.status->Int.toString} ${answer.body}`,
            )
            Error(record.error->Option.getOr(`answered ${answer.status->Int.toString}`))
          } else {
            Ok()
          }
        }
      | _ =>
        Console.error(`[Standin] ${kind} ${id}: no door for ${send.slice}`)
        Error(`no door for ${send.slice}`)
      }
    let answer = work()
    let p = answer->Promise.thenResolve(_ => ())
    r.inFlight = r.inFlight->Array.concat([p])
    p->Promise.thenResolve(() => r.inFlight = r.inFlight->Array.filter(q => q !== p))->ignore
    answer
  }

let rowId = (row: JSON.t, ~idField: string): option<string> =>
  switch row->Seed.Commands.get(idField) {
  | Some(String(id)) => Some(id)
  | _ => None
  }

/** Reads the views again: a row with no twin gets one, a twin whose row is gone
    is forgotten. */
let refresh = async (r: t): unit => {
  let reads = r.kinds->Array.map(async kind =>
    switch kind.view {
    | None => kind.sync(~seed=r.seed, [])->ignore
    | Some((view, idField, selection)) =>
      switch await r.client->Seed.Client.queryAllNodes(~field=view, ~selection) {
      | rows =>
        kind.sync(
          ~seed=r.seed,
          rows->Array.filterMap(row => rowId(row, ~idField)->Option.map(id => (id, row))),
        )->ignore
      | exception _ => Console.error(`[Standin] ${kind.name}: ${view} could not be read`)
      }
    }
  )
  // What the occasions draw from: each view and field once, whatever kinds draw it.
  let draws =
    r.kinds
    ->Array.flatMap(k => k.occasions()->Array.flatMap(o => o.draws->Option.getOr([])))
    ->Array.reduce([], (acc, d) =>
      acc->Array.some(x => drawKey(x) == drawKey(d)) ? acc : acc->Array.concat([d])
    )
  let drawing = draws->Array.map(async (d: Standin_Kind.draw) =>
    switch await r.client->Seed.Client.queryAllNodes(~field=d.view, ~selection=d.from) {
    | rows =>
      r.drawn->Dict.set(
        drawKey(d),
        rows->Array.filterMap(row =>
          switch row->Seed.Commands.get(d.from) {
          | None | Some(Null) => None
          | value => value
          }
        ),
      )
    | exception _ => Console.error(`[Standin] ${d.view} could not be read for its ${d.from}`)
    }
  )
  let _ = await Promise.all(Array.concat(reads, drawing))
}

/** A draw's values as last read: none before the first read, or where its view has no rows. */
let drawnFor = (r: t, d: Standin_Kind.draw): array<JSON.t> =>
  r.drawn->Dict.get(drawKey(d))->Option.getOr([])

/** Whether a kind's timer runs: it is not switched off. */
let timerOn = (r: t, ~kind: string, ~timer: string): bool =>
  !(r.timersOff->Array.includes(timerKey(~kind, ~timer)))

/** A timer's interval in simulated ms: as changed while running, else the kind's own. */
let everyOf = (r: t, ~kind: string, ~timer: string, ~own: float): float =>
  r.every->Dict.get(timerKey(~kind, ~timer))->Option.getOr(own)

/** Runs one timer of a kind at its interval, at the run's speed, in place of the one it ran at. */
let runTimer = (r: t, kind: Standin_Kind.t, ~timer: string, ~own: float): unit => {
  let key = timerKey(~kind=kind.name, ~timer)
  r.timerHandles->Dict.get(key)->Option.forEach(NodeTimers.clearInterval)
  let everyMs = everyOf(r, ~kind=kind.name, ~timer, ~own)
  r.timerHandles->Dict.set(key, NodeTimers.setInterval(() =>
      if r.running && timerOn(r, ~kind=kind.name, ~timer) {
        kind.fire(~timer, ~now=Date.make(), ~elapsedMs=everyMs, send(r))
        ->Promise.thenResolve(() => save(r))
        ->ignore
      }
    , Seed.Pace.realMs(r.speed, everyMs)->Math.Int.max(1)))
}

/** Starts every kind's timers, at the run's speed, after a first read of the views. Each runs once
    at once, with no time elapsed, as a device reports when it starts: a heartbeat every quarter
    of an hour is not first heard a quarter of an hour after the start. */
let start = async (r: t): unit =>
  if !r.running {
    r.running = true
    r.clockMs = Some(Date.now())
    load(r)
    await refresh(r)
    r.kinds->Array.forEach(kind =>
      kind.timers->Array.forEach(((timer, own)) => {
        if timerOn(r, ~kind=kind.name, ~timer) {
          kind.fire(~timer, ~now=Date.make(), ~elapsedMs=0., send(r))
          ->Promise.thenResolve(() => save(r))
          ->ignore
        }
        runTimer(r, kind, ~timer, ~own)
      })
    )
    // The clock and the occasions, moved on every simulated minute: the clock always, the
    // occasions of each kind that has any and is on.
    let playing = r.kinds->Array.filter(kind => kind.occasions() != [])
    let plays = [NodeTimers.setInterval(() =>
        if r.running {
          r.clockMs = Some(clock(r)->Date.getTime +. playEveryMs)
          playing->Array.forEach(kind =>
            if !(r.off->Array.includes(kind.name)) {
              kind.play(
                ~elapsedMs=playEveryMs,
                ~now=Date.make(),
                ~clock=clock(r),
                ~drawn=d => drawnFor(r, d),
                send(r),
              )
              ->Promise.thenResolve(() => save(r))
              ->ignore
            }
          )
        }
      , Seed.Pace.realMs(r.speed, playEveryMs)->Math.Int.max(1))]
    let reread = NodeTimers.setInterval(() =>
      if r.running {
        refresh(r)->ignore
      }
    , r.refreshMs)
    r.handles = plays->Array.concat([reread])
  }

/** Ends every timer and waits for the sends already under way: none is left half done. */
let stop = async (r: t): unit => {
  r.running = false
  r.handles->Array.forEach(NodeTimers.clearInterval)
  r.handles = []
  r.timerHandles->Dict.valuesToArray->Array.forEach(NodeTimers.clearInterval)
  r.timerHandles = Dict.make()
  let _ = await Promise.all(r.inFlight)
  save(r)
}

/** Sends one of a kind's messages for one twin, now, and answers with what each
    door said to it: this send's own posts, whatever the timers send meanwhile. */
let byHand = async (
  r: t,
  ~kind: string,
  ~id: string,
  ~message: string,
  ~fields=Dict.make(),
): result<array<sent>, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) =>
    let answers = []
    switch await k.byHand(
      ~id,
      ~message,
      ~fields,
      ~now=Date.make(),
      send(r, ~collect=s => answers->Array.push(s)),
    ) {
    | Ok() =>
      save(r)
      Ok(answers)
    | Error(why) => Error(why)
    }
  }

/** Every kind with its twins and their state. */
let state = (r: t): array<(string, array<(string, JSON.t)>)> =>
  r.kinds->Array.map(k => (k.name, k.twins()))

/** Tells one twin something, as the app's devices capability does: accepted,
    refused with its reason, or not reachable when no stand-in plays it. */
let tell = (r: t, ~kind: string, ~instance: string, ~message: string, ~body: JSON.t) =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Promise.resolve(Standin_Kind.NotReachable(`no stand-in plays ${kind}`))
  | Some(k) =>
    k.tell(
      ~id=instance,
      ~message,
      ~body,
      ~now=Date.make(),
      send(r),
    )->Promise.thenResolve(answer => {
      save(r)
      answer
    })
  }

/** Changes a kind's misbehaviour while it runs. */
let setRates = (r: t, ~kind: string, rates: Standin_Kind.rates): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) => Ok(k.setRates(rates))
  }

/** Sets how often a kind's occasion begins, how long it lasts, in which hours and in which
    waves, while it runs; kept with the twins' states. */
let setOccasion = (r: t, ~kind: string, ~name: string, settings: Standin_Kind.settings): result<
  unit,
  string,
> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) => k.setOccasion(~name, settings)->Result.map(() => save(r))
  }

/** Begins a kind's occasion now on `share` of a group's idle twins (of all, with no group), within
    `spreadMs` of simulated time: what each door said to the beginnings made at once, and how many
    twins were chosen. */
let wave = async (r: t, ~kind: string, ~name: string, ~group=?, ~share=1., ~spreadMs=0.): result<
  (int, array<sent>),
  string,
> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) =>
    let answers = []
    let result = await k.wave(
      ~name,
      ~group?,
      ~share,
      ~spreadMs,
      ~now=Date.make(),
      ~clock=clock(r),
      ~drawn=d => drawnFor(r, d),
      send(r, ~collect=s => answers->Array.push(s)),
    )
    save(r)
    result->Result.map(n => (n, answers))
  }

/** Ends a kind's occasion now on every twin of a group (of all, with no group) that is in one,
    and calls off the beginnings a wave has yet to make: how many it ended, and what each door
    said. */
let endAll = async (r: t, ~kind: string, ~name: string, ~group=?): result<
  (int, array<sent>),
  string,
> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) =>
    let answers = []
    let result = await k.endAll(
      ~name,
      ~group?,
      ~now=Date.make(),
      ~clock=clock(r),
      send(r, ~collect=s => answers->Array.push(s)),
    )
    save(r)
    result->Result.map(n => (n, answers))
  }

/** Silences one twin on purpose, for `ticks` of its timers. */
let silence = (r: t, ~kind: string, ~id: string, ~ticks: int): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) => k.silence(~id, ~ticks)
  }

/** Makes one twin again from its row, as if it were new, and keeps that: the way out for a twin
    whose state the app never took (a session its door accepted and its decision refused, read on
    by its timers with no session to end). Its last send is forgotten with it. */
let reset = (r: t, ~kind: string, ~id: string): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) =>
    k.reset(~id)->Result.map(() => {
      r.last->Dict.delete(twinKey(~kind, ~id))
      save(r)
    })
  }

/** Switches a kind's occasions on or off: whether they begin and end by themselves. By hand they
    still do, and its timers run as they are switched. Switched on, they play from the next minute. */
let switchOccasions = (r: t, ~kind: string, ~on: bool): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(_) =>
    r.off = r.off->Array.filter(k => k != kind)->Array.concat(on ? [] : [kind])
    Ok()
  }

/** Switches one of a kind's timers on or off; by hand the kind still sends. Switched on, it runs
    from its next tick. */
let switchTimer = (r: t, ~kind: string, ~timer: string, ~on: bool): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) if !(k.timers->Array.some(((name, _)) => name == timer)) =>
    Error(`${kind} has no timer ${timer}`)
  | Some(_) =>
    let key = timerKey(~kind, ~timer)
    r.timersOff = r.timersOff->Array.filter(k => k != key)->Array.concat(on ? [] : [key])
    Ok()
  }

/** Sets how often one of a kind's timers runs, in simulated ms; running, it runs at it from now. */
let setTimer = (r: t, ~kind: string, ~timer: string, ~everyMs: float): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(k) =>
    switch k.timers->Array.find(((name, _)) => name == timer) {
    | None => Error(`${kind} has no timer ${timer}`)
    | Some(_) if everyMs <= 0. => Error("a timer runs every so many minutes, more than 0")
    | Some((_, own)) =>
      r.every->Dict.set(timerKey(~kind, ~timer), everyMs)
      if r.running {
        runTimer(r, k, ~timer, ~own)
      }
      save(r)
      Ok()
    }
  }

/** Switches all a kind plays by itself, its occasions and every timer, on or off; by hand it still
    sends. */
let switchKind = (r: t, ~kind: string, ~on: bool): result<unit, string> =>
  switchOccasions(r, ~kind, ~on)->Result.map(() =>
    r.kinds
    ->Array.find(k => k.name == kind)
    ->Option.forEach(k =>
      k.timers->Array.forEach(((timer, _)) => switchTimer(r, ~kind, ~timer, ~on)->ignore)
    )
  )

/** Whether a kind's occasions begin and end by themselves. */
let occasionsOn = (r: t, ~kind: string): bool => !(r.off->Array.includes(kind))

/** Whether a kind plays anything by itself: its occasions, or any of its timers. */
let isOn = (r: t, ~kind: string): bool =>
  r.kinds
  ->Array.find(k => k.name == kind)
  ->Option.mapOr(false, k =>
    (k.occasions() != [] && occasionsOn(r, ~kind)) ||
      k.timers->Array.some(((timer, _)) => timerOn(r, ~kind, ~timer))
  )

/** The last sends, oldest first. */
/** The last sends, oldest first, kept between runs; with each twin's last one where newer sends
    of others pushed it out, so every twin that ever sent says when it last did. */
let recent = (r: t): array<sent> => {
  let listed = (s: sent) => r.recent->Array.some(x => x.kind == s.kind && x.id == s.id)
  switch r.last->Dict.valuesToArray->Array.filter(s => !listed(s)) {
  | [] => r.recent
  | older => Array.concat(older, r.recent)->Array.toSorted((a, b) => String.compare(a.at, b.at))
  }
}
