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
  mutable handles: array<NodeTimers.timeout>,
  mutable inFlight: array<promise<unit>>,
  mutable running: bool,
  // Kinds switched off: their timers do not run; by hand they still send.
  mutable off: array<string>,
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
  handles: [],
  inFlight: [],
  running: false,
  off: [],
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
    | _ => ()
    | exception _ => ()
    }
  }

/** Whether every send a kind declares has a door and a mutation to check it by;
    the first one that has not. */
let check = (r: t, ~slices: array<string>): result<unit, string> =>
  switch slices->Array.find(slice =>
    r.doors->Standin_Doors.find(~slice)->Option.isNone ||
      r.commands->Seed.Commands.fieldForSlice(~slice)->Option.isNone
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
      switch (
        r.doors->Standin_Doors.find(~slice=send.slice),
        r.commands->Seed.Commands.fieldForSlice(~slice=send.slice),
      ) {
      | (Some(door), Some(field)) =>
        switch r.commands->Seed.Commands.checkBody(~field, send.body) {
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
      if !(r.off->Array.includes(kind.name)) {
        kind.timers->Array.forEach(((timer, _)) =>
          kind.fire(~timer, ~now=Date.make(), ~elapsedMs=0., send(r))
          ->Promise.thenResolve(() => save(r))
          ->ignore
        )
      }
    )
    let timers = r.kinds->Array.flatMap(kind =>
      kind.timers->Array.map(((timer, everyMs)) =>
        NodeTimers.setInterval(
          () =>
            if r.running && !(r.off->Array.includes(kind.name)) {
              kind.fire(~timer, ~now=Date.make(), send(r))
              ->Promise.thenResolve(() => save(r))
              ->ignore
            },
          Seed.Pace.realMs(r.speed, everyMs)->Math.Int.max(1),
        )
      )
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
    r.handles = timers->Array.concat(plays)->Array.concat([reread])
  }

/** Ends every timer and waits for the sends already under way: none is left half done. */
let stop = async (r: t): unit => {
  r.running = false
  r.handles->Array.forEach(NodeTimers.clearInterval)
  r.handles = []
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

/** Switches a kind's timers on or off; by hand it still sends. */
let switchKind = (r: t, ~kind: string, ~on: bool): result<unit, string> =>
  switch r.kinds->Array.find(k => k.name == kind) {
  | None => Error(`no kind ${kind}`)
  | Some(_) =>
    r.off = on ? r.off->Array.filter(k => k != kind) : r.off->Array.concat([kind])
    Ok()
  }

let isOn = (r: t, ~kind: string): bool => !(r.off->Array.includes(kind))

/** The last sends, oldest first. */
let recent = (r: t): array<sent> => r.recent
