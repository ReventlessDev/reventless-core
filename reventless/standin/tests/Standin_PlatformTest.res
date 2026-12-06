open JestGlobals
open ReventlessSeed

// The fixture app's local platform with its stand-ins handed over: it starts
// with its chargers metering, serves them, takes a by-hand send that the app
// refuses or accepts, carries a translation's tell to the twin, and starts
// quiet with REVENTLESS_STANDINS=off.

let port = 48500 + Math.Int.random(0, 300) * 10
let on = ref(None)
let off = ref(None)
let it = r => r.contents->Option.getOrThrow

let waitFor = FixturePlatform.waitFor

let instances = (state: JSON.t) =>
  switch state->Seed.Commands.get("kinds") {
  | Some(Array([kind])) => kind->Seed.Commands.items("instances")
  | _ => []
  }

let instance = (state, id) =>
  instances(state)->Array.find(i => i->Seed.Commands.str("id") == Some(id))

let stateOf = async (p: FixturePlatform.t) => {
  let (_, json) = await p->FixturePlatform.request(~path="/__inmemory/standins")
  json
}

let readings = (state, id) =>
  switch instance(state, id)->Option.flatMap(i => i->Seed.Commands.get("state")) {
  | Some(s) =>
    switch s->Seed.Commands.get("readings") {
    | Some(Number(n)) => n
    | _ => 0.
    }
  | None => 0.
  }

let powerW = (state, id) =>
  instance(state, id)
  ->Option.flatMap(i => i->Seed.Commands.get("state"))
  ->Option.flatMap(s => s->Seed.Commands.get("powerW"))

beforeAllAsyncWithTimeout(async () => {
  let (a, b) = (
    FixturePlatform.start(
      ~port,
      ~vars=[("REVENTLESS_STANDINS", "play"), ("REVENTLESS_STANDINS_SPEED", "600x")],
    ),
    FixturePlatform.start(~port=port + 5, ~vars=[("REVENTLESS_STANDINS", "off")]),
  )
  let (a, b) = (await a, await b)
  on := Some(a)
  off := Some(b)
}, 240_000)

afterAllAsyncWithTimeout(async () => {
  let _ = await Promise.all(
    [on, off]->Array.filterMap(r => r.contents)->Array.map(FixturePlatform.stop),
  )
}, 30_000)

describe("a local platform's stand-ins, in the fixture app:", () => {
  testPromiseWithTimeout(
    "chargers meter from the start, and the registry entry says where they are served",
    async () => {
      let p = it(on)
      let client = await FixturePlatform.admin(p)
      await client->FixturePlatform.registerCharger("bay-1", ~maxPowerKw=22.)
      await client->FixturePlatform.registerCharger("bay-2", ~maxPowerKw=11.)
      await waitFor(async () => {
        let state = await stateOf(p)
        readings(state, "bay-1") >= 3. && readings(state, "bay-2") >= 3.
      }, ~until=Date.now() +. 60_000., ~what="both chargers to meter")
      let entry = NodeFs.readFileSync(p.entry)->JSON.parseOrThrow
      expect(entry->Seed.Commands.str("standins"))->toEqual(
        Some(`${FixturePlatform.base(p)}/__inmemory/standins`),
      )
      let state = await stateOf(p)
      expect(
        state
        ->Seed.Commands.items("recent")
        ->Array.every(s =>
          switch s->Seed.Commands.get("status") {
          | Some(Number(n)) => n >= 200. && n < 300.
          | _ => false
          }
        ),
      )->toBe(true)
    },
    120_000,
  )

  testPromiseWithTimeout(
    "a send by hand is answered as the app decides",
    async () => {
      let p = it(on)
      let send = async message => {
        let (status, json) = await p->FixturePlatform.request(
          ~method="POST",
          ~path="/__inmemory/standins/send",
          ~body=`{"kind": "Charger", "id": "bay-1", "message": "${message}", "fields": {"energyWh": 2}}`,
        )
        expect(status)->toBe(200)
        switch json->Seed.Commands.items("sent") {
        | [s] =>
          switch s->Seed.Commands.get("status") {
          | Some(Number(n)) => n
          | _ => 0.
          }
        | _ => 0.
        }
      }
      expect(await send("fault"))->toBe(422.)
      expect(await send("reading"))->toBe(200.)
      let (status, _) = await p->FixturePlatform.request(
        ~method="POST",
        ~path="/__inmemory/standins/send",
        ~body=`{"kind": "Charger", "id": "bay-9", "message": "reading"}`,
      )
      expect(status)->toBe(400)
    },
    120_000,
  )

  testPromiseWithTimeout(
    "a translation's tell reaches the twin, which meters at the power it was told",
    async () => {
      let p = it(on)
      let client = await FixturePlatform.admin(p)
      let _ = await client->Seed.Client.send(
        Seed.mutation("Charging_LimitPower", [("chargerId", Id("bay-1")), ("powerKw", Float(7.))]),
      )
      await waitFor(
        async () => powerW(await stateOf(p), "bay-1") == Some(Number(7000.)),
        ~until=Date.now() +. 60_000.,
        ~what="bay-1 to be told 7 kW",
      )
    },
    120_000,
  )

  testPromiseWithTimeout(
    "a kind switched off sends nothing by itself",
    async () => {
      let p = it(on)
      let (status, _) = await p->FixturePlatform.request(
        ~method="POST",
        ~path="/__inmemory/standins/switch",
        ~body=`{"kind": "Charger", "on": false}`,
      )
      expect(status)->toBe(200)
      await Seed.Client.sleep(300)
      let before = readings(await stateOf(p), "bay-2")
      await Seed.Client.sleep(600)
      expect(readings(await stateOf(p), "bay-2"))->toBe(before)
      let _ = await p->FixturePlatform.request(
        ~method="POST",
        ~path="/__inmemory/standins/switch",
        ~body=`{"kind": "Charger", "on": true}`,
      )
    },
    120_000,
  )

  testPromiseWithTimeout(
    "a timer is switched and set on its own, and served with its interval and whether it runs",
    async () => {
      let p = it(on)
      let timers = async () =>
        switch (await stateOf(p))->Seed.Commands.items("kinds") {
        | [kind] => kind->Seed.Commands.get("timers")
        | _ => None
        }
      let post = (path, body) =>
        p->FixturePlatform.request(~method="POST", ~path=`/__inmemory/standins${path}`, ~body)
      expect(await timers())->toEqual(
        Some(JSON.parseOrThrow(`[{"name": "meter", "everyMinutes": 1, "on": true}]`)),
      )
      let (status, _) = await post("/switch", `{"kind": "Charger", "timer": "meter", "on": false}`)
      expect(status)->toBe(200)
      await Seed.Client.sleep(300)
      let before = readings(await stateOf(p), "bay-2")
      await Seed.Client.sleep(600)
      expect(readings(await stateOf(p), "bay-2"))->toBe(before)
      let (status, _) = await post(
        "/timer",
        `{"kind": "Charger", "timer": "meter", "everyMinutes": 5}`,
      )
      expect(status)->toBe(200)
      expect(await timers())->toEqual(
        Some(JSON.parseOrThrow(`[{"name": "meter", "everyMinutes": 5, "on": false}]`)),
      )
      let (status, _) = await post(
        "/timer",
        `{"kind": "Charger", "timer": "meter", "everyMinutes": 0}`,
      )
      expect(status)->toBe(400)
      let (status, _) = await post("/switch", `{"kind": "Charger", "timer": "pulse", "on": true}`)
      expect(status)->toBe(404)
      let _ = await post("/timer", `{"kind": "Charger", "timer": "meter", "everyMinutes": 1}`)
      let _ = await post("/switch", `{"kind": "Charger", "timer": "meter", "on": true}`)
    },
    120_000,
  )

  testPromiseWithTimeout(
    "each kind's occasions are served, and one it does not have cannot be set",
    async () => {
      let p = it(on)
      let kinds = (await stateOf(p))->Seed.Commands.items("kinds")
      expect(kinds->Array.map(k => k->Seed.Commands.get("occasions")))->toEqual([
        Some(JSON.Encode.array([])),
      ])
      let (status, json) = await p->FixturePlatform.request(
        ~method="POST",
        ~path="/__inmemory/standins/occasion",
        ~body=`{"kind": "Charger", "occasion": "session", "everyMinutes": 30}`,
      )
      expect((status, json->Seed.Commands.str("error")))->toEqual((
        404,
        Some("Charger has no occasion session"),
      ))
    },
    120_000,
  )

  testPromiseWithTimeout(
    "with REVENTLESS_STANDINS=off the platform starts quiet, and a told thing is not reachable",
    async () => {
      let p = it(off)
      let (status, _) = await p->FixturePlatform.request(~path="/__inmemory/standins")
      expect(status)->toBe(404)
      expect(NodeFs.readFileSync(p.entry)->JSON.parseOrThrow->Seed.Commands.str("standins"))->toBe(
        None,
      )
      let client = await FixturePlatform.admin(p)
      await client->FixturePlatform.registerCharger("bay-1", ~maxPowerKw=22.)
      await Seed.Client.sleep(600)
      expect(await client->Seed.Client.countNodes(~field="Charging_Sessions"))->toBe(0)
    },
    120_000,
  )

  testPromiseWithTimeout(
    "a door of several messages takes each through one URL, and each as a mutation of its own",
    async () => {
      let p = it(off)
      let client = await FixturePlatform.admin(p)
      let commands = await client->Seed.Commands.fetch
      expect(commands->Seed.Commands.casesForSlice(~slice="TakeFromCharger"))->toEqual([
        ("Joined", "Charging_TakeFromCharger_Joined"),
        ("Reading", "Charging_TakeFromCharger_Reading"),
      ])
      let door = switch Seed.Doors.fromRegistryEntry(~path=p.entry) {
      | Ok(platform) => platform.doors->Seed.Doors.find(~slice="TakeFromCharger")->Option.getOrThrow
      | Error(why) => failwith(why)
      }
      let post = async body => {
        let answer = await door->Seed.Doors.post(~body, ~nowSeconds=Date.now() /. 1000.)
        answer.status
      }
      let joined = `{"TAG": "Joined", "chargerId": "bay-7", "name": "bay-7", "maxPowerKw": 11}`
      // The second is the register decision's own refusal: the message reached it.
      expect((await post(joined), await post(joined), await post(`{"TAG": "Reboot"}`)))->toEqual((
        200,
        422,
        422,
      ))
      let before = await client->Seed.Client.countNodes(~field="Charging_Sessions")
      let _ = await client->Seed.Client.send(
        Seed.mutation(
          "Charging_TakeFromCharger_Reading",
          [
            ("readingId", String("bay-7-r1")),
            ("chargerId", String("bay-7")),
            ("sessionId", String("bay-7-s1")),
            ("energyWh", Float(2.)),
            ("powerW", Float(7000.)),
            ("at", String("2026-01-01T00:00:00.000Z")),
          ],
        ),
      )
      await waitFor(
        async () =>
          (await client->Seed.Client.countNodes(~field="Charging_Sessions")) == before + 1,
        ~until=Date.now() +. 30_000.,
        ~what="the reading sent as a mutation to be recorded",
      )
    },
    120_000,
  )
})
