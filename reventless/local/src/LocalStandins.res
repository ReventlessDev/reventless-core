// The stand-ins a local platform runs beside its plugins: started once the servers
// listen, unless `REVENTLESS_STANDINS=off`, and the platform's devices provider
// while they run. They stay a client of the platform: they read views through
// GraphQL and send through the inbound translations' doors, in this process only
// for convenience. Served at `/__inmemory/standins` and as domain MCP tools.
// Their timers run from the start (a charger reports its meter every minute while it charges);
// their occasions (sessions begun and ended by themselves) start switched off until they are
// switched on (the workspace's Devices tab, or `/__inmemory/standins/switch`), unless
// `REVENTLESS_STANDINS=play`. Each timer is switched, and its interval set, on its own. Off, a
// kind still sends by hand and hears what it is told.

module Standin = ReventlessStandin.Standin
module Seed = ReventlessSeed.Seed

/** What an app hands its local platform: its stand-ins' kinds, and how fast and
    with which seed they play. `REVENTLESS_STANDINS_SPEED` and
    `REVENTLESS_STANDINS_SEED` override both. */
type config = {kinds: array<Standin.Kind.t>, speed?: float, seed?: int}

/** What the app handed over, started by `Platform.startServers`. */
let handed: ref<option<config>> = ref(None)

/** Hands the app's stand-ins to the local platform; call it before `Platform.startServers()`. */
let use = (config: config): unit => handed := Some(config)

let envVar = "REVENTLESS_STANDINS"

let isOff = (~env=NodeProcess.env): bool =>
  env->Dict.get(envVar)->Option.map(String.toLowerCase) == Some("off")

/** Whether the kinds' occasions begin and end by themselves from the start: only with
    `REVENTLESS_STANDINS=play`. Without it they wait to be switched on, so a run begins nothing
    nobody asked for. */
let playsAtStart = (~env=NodeProcess.env): bool =>
  env->Dict.get(envVar)->Option.map(String.toLowerCase) == Some("play")

let running: ref<option<Standin.Runtime.t>> = ref(None)

/** The account the stand-ins read views as: their own, in the groups that see every owner's rows,
    as a device's backend sees every account it serves. In no group, an owner-scoped view (the
    drivers a session draws its token from) would show them nothing. Read when they start, once the
    app has said which groups those are. */
let identity = (): Reventless.Identity.t => {
  userId: "local-standins",
  username: "standins",
  groups: Reventless.OwnerScope.elevatedGroups(),
  provider: InMemory,
}

let log = ReventlessCore.Logger.fromEnv()
let info = message => log.info(~comp="Standins", message)
let error = message => log.error(~comp="Standins", message)

/** The doors as this process holds them: each registered route, signed with the
    secret its variable holds, so nothing is read from a file. */
let doors = (~base: string): array<Standin.Doors.door> =>
  LocalWebhookRegistry.doors()->Array.filterMap(r => {
    let url = `${base}/${r.path}`
    switch r.auth {
    | Open => Some({Standin.Doors.slice: r.slice, url, method: r.method})
    | SignedBody({secret, header, ?prefix, ?timestampHeader}) =>
      ReventlessCore.InboundTranslationSlice_Webhook.secretFromEnv(secret)
      ->Option.flatMap(raw => ReventlessCore.InboundTranslationSlice_Webhook.secretsOf(raw)[0])
      ->Option.map(value => {
        Standin.Doors.slice: r.slice,
        url,
        method: r.method,
        signing: {header, ?prefix, ?timestampHeader, secret: value},
      })
    }
  })

let devicesOf = (runtime: Standin.Runtime.t): Reventless.Devices.t => {
  tell: async (~kind, ~instance, ~message, ~body) =>
    switch await runtime->Standin.Runtime.tell(~kind, ~instance, ~message, ~body) {
    | Accepted => Accepted
    | Refused(why) => Refused(why)
    | NotReachable(why) => NotReachable(why)
    },
}

let speedFrom = (config: config, ~env) =>
  switch env->Dict.get("REVENTLESS_STANDINS_SPEED")->Option.map(Seed.Pace.parseSpeed) {
  | Some(Ok(speed)) => speed
  | Some(Error(why)) =>
    error(`REVENTLESS_STANDINS_SPEED: ${why}; playing at real time`)
    1.
  | None => config.speed->Option.getOr(1.)
  }

/** Where the twins' states are kept between runs: beside the store's file, so they live and die
    with it; none where the store keeps nothing on this disk. */
let keptFile = (): option<string> =>
  BackendState.getObjectStoreRoot()->Option.map(dir => NodePath.join([dir, "standins.json"]))

/** Starts the stand-ins against the platform on `domainPort`. A failure is logged, never thrown:
    a platform whose stand-ins could not start still serves its plugins. */
let start = async (config: config, ~domainPort: int, ~env=NodeProcess.env): unit =>
  if config.kinds == [] {
    ()
  } else if isOff(~env) {
    info(
      `off (${envVar}=off): no thing sends by itself, and every thing told something is not reachable`,
    )
  } else {
    let base = `http://localhost:${domainPort->Int.toString}`
    let client = Seed.Client.make(~config={endpoint: `${base}/graphql`})
    client->Seed.Client.useToken(LocalAuth.Login.mint(identity()))
    switch await Seed.Commands.fetch(client) {
    | exception _ => error("the API's description could not be read; the stand-ins do not run")
    | commands =>
      let runtime = Standin.Runtime.make(
        ~client,
        ~doors=doors(~base=`${base}/webhooks`),
        ~commands,
        ~kinds=config.kinds,
        ~speed=speedFrom(config, ~env),
        ~seed=env
        ->Dict.get("REVENTLESS_STANDINS_SEED")
        ->Option.flatMap(s => Int.fromString(s))
        ->Option.getOr(config.seed->Option.getOr(1)),
        ~keepIn=?keptFile(),
        ~off=playsAtStart(~env) ? [] : config.kinds->Array.map(k => k.name),
        (),
      )
      LocalCapabilities.registerDevices(devicesOf(runtime))
      await runtime->Standin.Runtime.start
      // A thing added to its view gets a twin at once, not at the next interval.
      let pending = ref(false)
      LocalEventTap.listen(_ =>
        if !pending.contents {
          pending := true
          let _ = NodeTimers.setTimeout(() => {
            pending := false
            runtime->Standin.Runtime.refresh->ignore
          }, 100)
        }
      )
      running := Some(runtime)
      info(
        `${config.kinds
          ->Array.map(k => k.name)
          ->Array.join(", ")} at ${runtime.speed->Float.toString}x, ${playsAtStart(~env)
            ? "playing"
            : "occasions switched off until switched on"}, served at ${base}/__inmemory/standins`,
      )
    }
  }

// ── Served ──────────────────────────────────────────────────────────────────

let str = JSON.Encode.string

let ratesJson = (r: Standin.Kind.rates): JSON.t =>
  JSON.Encode.object(
    Dict.fromArray([
      ("silence", JSON.Encode.float(r.silence)),
      ("repeats", JSON.Encode.float(r.repeats)),
      ("late", JSON.Encode.float(r.late)),
      ("drift", JSON.Encode.float(r.drift)),
    ]),
  )

let minute = 60_000.

/** An occasion as served: its messages, what it draws and groups by, and its settings in minutes
    and times of the day. */
let occasionJson = (o: Standin.Kind.shown): JSON.t =>
  JSON.Encode.object(
    Dict.fromArray(
      [
        ("name", str(o.name)),
        ("begins", str(o.begins)),
        ("ends", str(o.ends)),
        (
          "draws",
          o.draws
          ->Option.getOr([])
          ->Array.map(d =>
            JSON.Encode.object(
              Dict.fromArray([
                ("field", str(d.field)),
                ("view", str(d.view)),
                ("from", str(d.from)),
              ]),
            )
          )
          ->JSON.Encode.array,
        ),
        ...o.groupBy->Option.mapOr([], g => [("groupBy", str(g))]),
        ("settings", Standin.Kind.settingsJson(o.settings, ~unitMs=minute)),
      ],
    ),
  )

let sentJson = Standin.Runtime.sentToJson

/** Every kind with its twins and their state, its rates and whether it runs; the last sends. */
let stateJson = (r: Standin.Runtime.t): JSON.t =>
  JSON.Encode.object(
    Dict.fromArray([
      ("speed", JSON.Encode.float(r.speed)),
      ("clock", str(r->Standin.Runtime.clock->Date.toISOString)),
      (
        "kinds",
        r.kinds
        ->Array.map(k =>
          JSON.Encode.object(
            Dict.fromArray([
              ("name", str(k.name)),
              ("on", JSON.Encode.bool(r->Standin.Runtime.isOn(~kind=k.name))),
              ("occasionsOn", JSON.Encode.bool(r->Standin.Runtime.occasionsOn(~kind=k.name))),
              (
                "timers",
                k.timers
                ->Array.map(((timer, own)) =>
                  JSON.Encode.object(
                    Dict.fromArray([
                      ("name", str(timer)),
                      (
                        "everyMinutes",
                        JSON.Encode.float(
                          r->Standin.Runtime.everyOf(~kind=k.name, ~timer, ~own) /. minute,
                        ),
                      ),
                      ("on", JSON.Encode.bool(r->Standin.Runtime.timerOn(~kind=k.name, ~timer))),
                    ]),
                  )
                )
                ->JSON.Encode.array,
              ),
              ("byHandOnly", JSON.Encode.bool(k.timers == [])),
              ("messages", k.messages->Array.map(str)->JSON.Encode.array),
              ("rates", ratesJson(k.rates())),
              ("occasions", k.occasions()->Array.map(occasionJson)->JSON.Encode.array),
              (
                "instances",
                k.twins()
                ->Array.map(((id, twin)) =>
                  switch twin {
                  | Object(d) =>
                    JSON.Encode.object(Dict.fromArray([("id", str(id))])->Dict.assign(d))
                  | other => other
                  }
                )
                ->JSON.Encode.array,
              ),
            ]),
          )
        )
        ->JSON.Encode.array,
      ),
      ("recent", r->Standin.Runtime.recent->Array.map(sentJson)->JSON.Encode.array),
    ]),
  )

let errorJson = message => JSON.Encode.object(Dict.fromArray([("error", str(message))]))

let field = (d: dict<JSON.t>, k) => d->Dict.get(k)->Option.flatMap(JSON.Decode.string)
let number = (d: dict<JSON.t>, k) => d->Dict.get(k)->Option.flatMap(JSON.Decode.float)

/** Sends one message for one twin by hand: what each door answered. */
let sendByHand = async (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch (field(d, "kind"), field(d, "id"), field(d, "message")) {
  | (Some(kind), Some(id), Some(message)) =>
    let fields =
      d->Dict.get("fields")->Option.flatMap(JSON.Decode.object)->Option.getOr(Dict.make())
    switch await r->Standin.Runtime.byHand(~kind, ~id, ~message, ~fields) {
    | Error(why) => (400, errorJson(why))
    | Ok(answers) => (
        200,
        JSON.Encode.object(
          Dict.fromArray([("sent", answers->Array.map(sentJson)->JSON.Encode.array)]),
        ),
      )
    }
  | _ => (400, errorJson("give kind, id and message"))
  }

/** Makes one twin again from its row, as if it were new: `{kind, id}`. */
let resetTwin = (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch (field(d, "kind"), field(d, "id")) {
  | (Some(kind), Some(id)) =>
    switch r->Standin.Runtime.reset(~kind, ~id) {
    | Ok() => (200, stateJson(r))
    | Error(why) => (404, errorJson(why))
    }
  | _ => (400, errorJson("give kind and id"))
  }

/** Switches what a kind plays by itself: with `timer`, that timer; with `occasions: true`, its
    occasions; else all of it. */
let switchKind = (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch (field(d, "kind"), d->Dict.get("on")->Option.flatMap(JSON.Decode.bool)) {
  | (Some(kind), Some(on)) =>
    let switched = switch (field(d, "timer"), d->Dict.get("occasions")) {
    | (Some(timer), _) => r->Standin.Runtime.switchTimer(~kind, ~timer, ~on)
    | (None, Some(Boolean(true))) => r->Standin.Runtime.switchOccasions(~kind, ~on)
    | _ => r->Standin.Runtime.switchKind(~kind, ~on)
    }
    switch switched {
    | Ok() => (200, stateJson(r))
    | Error(why) => (404, errorJson(why))
    }
  | _ => (400, errorJson("give kind and on"))
  }

/** Sets how often one of a kind's timers runs, in simulated minutes. */
let setTimer = (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch (field(d, "kind"), field(d, "timer"), number(d, "everyMinutes")) {
  | (Some(kind), Some(timer), Some(minutes)) =>
    switch r->Standin.Runtime.setTimer(~kind, ~timer, ~everyMs=minutes *. minute) {
    | Ok() => (200, stateJson(r))
    | Error(why) => (400, errorJson(why))
    }
  | _ => (400, errorJson("give kind, timer and everyMinutes"))
  }

/** Changes a kind's misbehaviour (any of its four rates), and with `silenceInstance` and
    `ticks` silences that twin on purpose. */
let misbehave = (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch field(d, "kind") {
  | None => (400, errorJson("give kind"))
  | Some(kind) =>
    switch r.kinds->Array.find(k => k.name == kind) {
    | None => (404, errorJson(`no kind ${kind}`))
    | Some(k) =>
      let now = k.rates()
      let rate = (name, current) =>
        switch number(d, name) {
        | Some(p) if p >= 0. && p <= 1. => p
        | _ => current
        }
      let rates: Standin.Kind.rates = {
        silence: rate("silence", now.silence),
        repeats: rate("repeats", now.repeats),
        late: rate("late", now.late),
        drift: rate("drift", now.drift),
      }
      let silenced = switch (field(d, "silenceInstance"), number(d, "ticks")) {
      | (Some(id), Some(ticks)) => r->Standin.Runtime.silence(~kind, ~id, ~ticks=ticks->Float.toInt)
      | _ => Ok()
      }
      switch silenced {
      | Error(why) => (400, errorJson(why))
      | Ok() =>
        let _ = r->Standin.Runtime.setRates(~kind, rates)
        (200, stateJson(r))
      }
    }
  }

let occasionOf = (r: Standin.Runtime.t, d: dict<JSON.t>) =>
  switch (field(d, "kind"), field(d, "occasion")) {
  | (Some(kind), Some(name)) =>
    switch r.kinds->Array.find(k => k.name == kind) {
    | None => Error((404, errorJson(`no kind ${kind}`)))
    | Some(k) =>
      switch k.occasions()->Array.find(o => o.name == name) {
      | None => Error((404, errorJson(`${kind} has no occasion ${name}`)))
      | Some(o) => Ok((kind, o))
      }
    }
  | _ => Error((400, errorJson("give kind and occasion")))
  }

/** Changes an occasion's settings, in minutes and times of the day, each part given over the one
    it has: `{kind, occasion, every: {from, to}, lasts: {from, to}, window: {from: "07:00", to:
    "22:00"} | null, waves: {every: {from, to}, share, spread} | null}`. */
let setOccasion = (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch occasionOf(r, d) {
  | Error(answer) => answer
  | Ok((kind, o)) =>
    switch JSON.Encode.object(d)
    ->Standin.Kind.settingsOf(~base=o.settings, ~unitMs=minute)
    ->Result.flatMap(settings => r->Standin.Runtime.setOccasion(~kind, ~name=o.name, settings)) {
    | Ok() => (200, stateJson(r))
    | Error(why) => (400, errorJson(why))
    }
  }

/** Begins an occasion now on a share of a group's idle instances (of all, with no group), within
    `spread` simulated minutes: `{kind, occasion, group?, share?, spread?}`, share 1 and spread 0
    when not given. */
let wave = async (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch occasionOf(r, d) {
  | Error(answer) => answer
  | Ok((kind, o)) =>
    switch await r->Standin.Runtime.wave(
      ~kind,
      ~name=o.name,
      ~group=?field(d, "group"),
      ~share=number(d, "share")->Option.getOr(1.),
      ~spreadMs=number(d, "spread")->Option.getOr(0.) *. minute,
    ) {
    | Error(why) => (400, errorJson(why))
    | Ok((n, sent)) => (
        200,
        JSON.Encode.object(
          Dict.fromArray([
            ("chosen", JSON.Encode.int(n)),
            ("sent", sent->Array.map(sentJson)->JSON.Encode.array),
          ]),
        ),
      )
    }
  }

/** Ends an occasion now on every instance of a group (of all, with no group) that is in one:
    `{kind, occasion, group?}`. */
let endAll = async (r: Standin.Runtime.t, d: dict<JSON.t>): (int, JSON.t) =>
  switch occasionOf(r, d) {
  | Error(answer) => answer
  | Ok((kind, o)) =>
    switch await r->Standin.Runtime.endAll(~kind, ~name=o.name, ~group=?field(d, "group")) {
    | Error(why) => (400, errorJson(why))
    | Ok((n, sent)) => (
        200,
        JSON.Encode.object(
          Dict.fromArray([
            ("ended", JSON.Encode.int(n)),
            ("sent", sent->Array.map(sentJson)->JSON.Encode.array),
          ]),
        ),
      )
    }
  }

let prefix = "/__inmemory/standins"

/** Answers a request under `/__inmemory/standins`, or `None` for any other path. */
let route = async (~method: string, ~path: string, ~body: string): option<(int, JSON.t)> =>
  if !(path->String.startsWith(prefix)) {
    None
  } else {
    switch running.contents {
    | None => Some((404, errorJson("no stand-ins are running on this platform")))
    | Some(r) =>
      let parsed = try JSON.parseOrThrow(body)->JSON.Decode.object catch {
      | _ => None
      }
      Some(
        switch (method, path->String.slice(~start=String.length(prefix)), parsed) {
        | ("GET", "" | "/", _) => (200, stateJson(r))
        | ("POST", "/send", Some(d)) => await sendByHand(r, d)
        | ("POST", "/switch", Some(d)) => switchKind(r, d)
        | ("POST", "/reset", Some(d)) => resetTwin(r, d)
        | ("POST", "/timer", Some(d)) => setTimer(r, d)
        | ("POST", "/misbehave", Some(d)) => misbehave(r, d)
        | ("POST", "/occasion", Some(d)) => setOccasion(r, d)
        | ("POST", "/wave", Some(d)) => await wave(r, d)
        | ("POST", "/end", Some(d)) => await endAll(r, d)
        | ("POST", _, None) => (400, errorJson("body is not a JSON object"))
        | _ => (404, errorJson(`no ${method} ${path}`))
        },
      )
    }
  }

// ── MCP ─────────────────────────────────────────────────────────────────────

let tool = (~name, ~description, ~properties, ~required, ~run) =>
  DomainMCP_Server.registerTool(
    ~name,
    ~definition={
      name,
      description,
      inputSchema: JSON.parseOrThrow(
        `{"type": "object", "properties": ${properties}, "required": ${required}}`,
      ),
    },
    ~handler=async (args, _) =>
      switch running.contents {
      | None => McpSdk_Helpers.toolError("No stand-ins are running on this platform.")
      | Some(r) =>
        let (status, json) = await run(r, args->JSON.Decode.object->Option.getOr(Dict.make()))
        status < 300
          ? McpSdk_Helpers.toolResult(JSON.stringify(json, ~space=2))
          : McpSdk_Helpers.toolError(JSON.stringify(json))
      },
  )

/** The stand-ins as tools of the domain MCP server, as the routes serve them. */
let registerTools = () => {
  tool(
    ~name="local_standins",
    ~description="The stand-ins of this local platform: each kind with its instances and their state, its misbehaviour and whether it runs, and the last sends with the doors' answers.",
    ~properties="{}",
    ~required="[]",
    ~run=async (r, _) => (200, stateJson(r)),
  )
  tool(
    ~name="local_standin_send",
    ~description="Sends one of a kind's messages for one instance now, through the door the real thing uses, and says what the door answered.",
    ~properties=`{"kind": {"type": "string"}, "id": {"type": "string"}, "message": {"type": "string"}, "fields": {"type": "object"}}`,
    ~required=`["kind", "id", "message"]`,
    ~run=sendByHand,
  )
  tool(
    ~name="local_standin_reset",
    ~description="Makes one instance again from its row, as if it were new: what it remembered (a session the app never recorded, which its timers go on reading) is forgotten, its silence and held sends dropped, and it is idle in every occasion. Its meter starts again as a new instance's does.",
    ~properties=`{"kind": {"type": "string"}, "id": {"type": "string"}}`,
    ~required=`["kind", "id"]`,
    ~run=async (r, d) => resetTwin(r, d),
  )
  tool(
    ~name="local_standin_switch",
    ~description="Switches what a kind plays by itself on or off: with timer, that timer (such as a meter reading every minute); with occasions: true, its occasions (sessions begun and ended by themselves); with neither, all of it. By hand it still sends.",
    ~properties=`{"kind": {"type": "string"}, "on": {"type": "boolean"}, "timer": {"type": "string"}, "occasions": {"type": "boolean"}}`,
    ~required=`["kind", "on"]`,
    ~run=async (r, d) => switchKind(r, d),
  )
  tool(
    ~name="local_standin_timer",
    ~description="Sets how often one of a kind's timers runs, in simulated minutes. The kinds' timers are listed by local_standins.",
    ~properties=`{"kind": {"type": "string"}, "timer": {"type": "string"}, "everyMinutes": {"type": "number"}}`,
    ~required=`["kind", "timer", "everyMinutes"]`,
    ~run=async (r, d) => setTimer(r, d),
  )
  tool(
    ~name="local_standin_misbehave",
    ~description="Changes how a kind misbehaves: the chance (0 to 1) of silence, repeats, late sends and clock drift; with silenceInstance and ticks, silences that instance on purpose.",
    ~properties=`{"kind": {"type": "string"}, "silence": {"type": "number"}, "silenceInstance": {"type": "string"}, "repeats": {"type": "number"}, "late": {"type": "number"}, "drift": {"type": "number"}, "ticks": {"type": "number"}}`,
    ~required=`["kind"]`,
    ~run=async (r, d) => misbehave(r, d),
  )
  let span = `{"oneOf": [{"type": "number"}, {"type": "object", "properties": {"from": {"type": "number"}, "to": {"type": "number"}}}]}`
  tool(
    ~name="local_standin_occasion",
    ~description="Sets how one of a kind's occasions (such as a charging session) plays by itself, in simulated minutes and times of the day; each part given replaces the one it has. every: the wait before an instance begins one on its own, drawn from {from, to} (0 to 0: none on their own). lasts: how long one lasts, drawn from {from, to}. window: {from: \"07:00\", to: \"22:00\"}, the hours they begin in, or null for all day. waves: {every: {from, to}, share, spread}, one begun every so often on a share (0 to 1) of each group's idle instances (a charger's site), within spread minutes, or null for none. The kinds' occasions and their settings are listed by local_standins.",
    ~properties=`{"kind": {"type": "string"}, "occasion": {"type": "string"}, "every": ${span}, "lasts": ${span}, "window": {"type": ["object", "null"]}, "waves": {"type": ["object", "null"]}}`,
    ~required=`["kind", "occasion"]`,
    ~run=async (r, d) => setOccasion(r, d),
  )
  tool(
    ~name="local_standin_wave",
    ~description="Begins one of a kind's occasions now on a share (0 to 1, default 1) of a group's idle instances (all instances with no group; a group is the value of the occasion's groupBy field, such as a site id), within spread simulated minutes (default 0: at once). Says how many it chose and what the doors answered.",
    ~properties=`{"kind": {"type": "string"}, "occasion": {"type": "string"}, "group": {"type": "string"}, "share": {"type": "number"}, "spread": {"type": "number"}}`,
    ~required=`["kind", "occasion"]`,
    ~run=wave,
  )
  tool(
    ~name="local_standin_end",
    ~description="Ends one of a kind's occasions now on every instance of a group (all with no group) that is in one, and calls off the beginnings a wave has yet to make.",
    ~properties=`{"kind": {"type": "string"}, "occasion": {"type": "string"}, "group": {"type": "string"}}`,
    ~required=`["kind", "occasion"]`,
    ~run=endAll,
  )
}
