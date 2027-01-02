// Guards the typed cold-start core hoisted out of StateViewSliceEntryPoint.mjs:
//   - parseHandlerConfig — the compact-v2 HANDLER_CONFIG expansion (shared
//     base / sourceUrn / pgConnection, shortened s/p/q/u/t keys) and the legacy
//     full-key pass-through; a drift here mis-routes or mis-backends every
//     view slice of a plugin at cold start.
//   - decodeEnvelope — the `{event, meta, recordedAt}` envelope rule incl. the
//     bare-event fallback.
//   - makeJsonEventsHandler — the projection stream pipeline: schema parse →
//     project → handleAction, with decode failures logged and skipped instead
//     of wedging the batch.

open JestGlobals

let str = JSON.Encode.string
let obj = pairs => JSON.Encode.object(Dict.fromArray(pairs))

@schema
type trailedLifecycle =
  | Placed
  | Shipped

// A view declaring a trail, for the pipeline cases below.
@schema
type trailedState = {
  lifecycle: trailedLifecycle,
  trail: Reventless.Lifecycle.Trail.t<trailedLifecycle>,
}

@schema
type pricedState = {total: Reventless.Money.t, note: string}

describe("StateViewSliceEntryPoint_Ops.parseHandlerConfig", () => {
  testSync("empty raw config yields no handlers", () => {
    expect(StateViewSliceEntryPoint_Ops.parseHandlerConfig("")->Array.length)->toBe(0)
  })

  testSync("expands compact-v2 entries against shared base/sourceUrn/pgConnection", () => {
    let config =
      obj([
        ("v", JSON.Encode.int(2)),
        ("base", str("@x/plugin/src/StateViewSlice/")),
        ("sourceUrn", str("arn:shared")),
        (
          "pgConnection",
          obj([
            ("host", str("db.local")),
            ("port", JSON.Encode.int(5432)),
            ("database", str("app")),
            ("username", str("master")),
            ("secretArn", str("arn:secret")),
          ]),
        ),
        (
          "handlers",
          JSON.Encode.array([
            obj([
              ("s", str("Carts.res.mjs")),
              ("p", str("Carts_Projection.res.mjs")),
              ("q", str("qdb_Carts")),
            ]),
            obj([
              ("s", str("Totals.res.mjs")),
              ("p", str("Totals_Projection.res.mjs")),
              ("q", str("qdb_Totals")),
              ("u", str("arn:override")),
              ("t", str("cartTotals")),
            ]),
          ]),
        ),
      ])->JSON.stringify
    let entries = StateViewSliceEntryPoint_Ops.parseHandlerConfig(config)
    expect(entries->Array.length)->toBe(2)
    let first = entries->Array.getUnsafe(0)
    expect(first.specModule)->toBe("@x/plugin/src/StateViewSlice/Carts.res.mjs")
    expect(first.projectionModule)->toBe("@x/plugin/src/StateViewSlice/Carts_Projection.res.mjs")
    expect(first.queryDbTableName)->toBe("qdb_Carts")
    expect(first.sourceUrn)->toBe("arn:shared")
    expect(first.stateTopicName->Option.isNone)->toBe(true)
    expect(first.pgConnection->Option.map(cc => cc.host))->toEqual(Some("db.local"))
    let second = entries->Array.getUnsafe(1)
    expect(second.sourceUrn)->toBe("arn:override")
    expect(second.stateTopicName)->toEqual(Some("cartTotals"))
  })

  testSync("passes legacy full-key entries through with per-entry fields", () => {
    let config =
      obj([
        ("base", str("ignored/")),
        ("sourceUrn", str("arn:shared")),
        (
          "handlers",
          JSON.Encode.array([
            obj([
              ("specModule", str("full/Carts.res.mjs")),
              ("projectionModule", str("full/Carts_Projection.res.mjs")),
              ("queryDbTableName", str("qdb_Carts")),
              ("sourceUrn", str("arn:own")),
            ]),
          ]),
        ),
      ])->JSON.stringify
    let e = StateViewSliceEntryPoint_Ops.parseHandlerConfig(config)->Array.getUnsafe(0)
    // Legacy entries are NOT base-prefixed and keep their own sourceUrn.
    expect(e.specModule)->toBe("full/Carts.res.mjs")
    expect(e.projectionModule)->toBe("full/Carts_Projection.res.mjs")
    expect(e.sourceUrn)->toBe("arn:own")
    expect(e.pgConnection->Option.isNone)->toBe(true)
  })
})

describe("StateViewSliceEntryPoint_Ops.decodeEnvelope", () => {
  testSync("surfaces event/recordedAt from the envelope", () => {
    let envelope = obj([
      ("id", str("evt-1")),
      ("event", str("payload")),
      ("meta", obj([("service", str("Carts"))])),
      ("recordedAt", str("2026-07-27T00:00:00Z")),
    ])
    let decoded = StateViewSliceEntryPoint_Ops.decodeEnvelope(envelope)
    expect(decoded.event)->toEqual(str("payload"))
    expect(decoded.recordedAt)->toBe("2026-07-27T00:00:00Z")
  })

  testSync("falls back to the whole json for bare / null-event records", () => {
    let bare = obj([("kind", str("CartCreated"))])
    expect(StateViewSliceEntryPoint_Ops.decodeEnvelope(bare).event)->toEqual(bare)
    let nullEvent = obj([("event", JSON.Null), ("recordedAt", str("t"))])
    expect(StateViewSliceEntryPoint_Ops.decodeEnvelope(nullEvent).event)->toEqual(nullEvent)
    expect(StateViewSliceEntryPoint_Ops.decodeEnvelope(bare).recordedAt)->toBe("")
  })
})

@val external console: {@set "log": string => unit} = "console"

@schema
type shelfEvent = ShelfAdded({shelfId: string}) | ShelvesCleared

describe("StateViewSliceEntryPoint_Ops.makeJsonEventsHandler", () => {
  // Capturing stub operation set — Set actions land as saves.
  let makeStub = (saved: array<(string, JSON.t)>): ReventlessCore.QueryDb_Adapter.operations => {
    load: async _ => Ok([]),
    loadStream: _ => Stream.fromIterable([]),
    save: async (id, state, _mode, _ttl) => {
      saved->Array.push((id, state))
      Ok()
    },
    saveBatch: async items => {
      items->Array.forEach(((id, state, _ttl)) => saved->Array.push((id, state)))
      Ok()
    },
    count: async (_, _, _) => Ok(0),
    delete: async (_, _) => Ok(),
    deleteBatch: async _ => Ok(),
  }

  // String-typed consumed events keep the pipeline test independent of any
  // real slice: each event value becomes the row id, `recordedAt` the state.
  let project = ({event, recordedAt, _}: Reventless.StateViewSlice.consumed<string>): array<
    Reventless.Projection.action<string, JSON.t>,
  > => [Set(event, str(recordedAt))]

  test("decodes envelopes, projects, and runs actions against the ops", async () => {
    let saved = []
    let handler = StateViewSliceEntryPoint_Ops.makeJsonEventsHandler(
      ~sliceName="TestSlice",
      ~eventSchema=S.string,
      ~project,
      ~queryDbOps=makeStub(saved),
      ~subIdConfig=None,
      ~stateSchema=None,
    )
    let envelope = obj([("event", str("row-1")), ("recordedAt", str("2026-07-27"))])
    let bare = str("row-2")
    await Stream.fromIterable([envelope, bare])->handler->Effect.runPromise
    expect(saved)->toEqual([("row-1", str("2026-07-27")), ("row-2", str(""))])
  })

  test("a decode failure yields no actions and does not wedge the batch", async () => {
    let saved = []
    let handler = StateViewSliceEntryPoint_Ops.makeJsonEventsHandler(
      ~sliceName="TestSlice",
      ~eventSchema=S.string,
      ~project,
      ~queryDbOps=makeStub(saved),
      ~subIdConfig=None,
      ~stateSchema=None,
    )
    // A number cannot parse as S.string → logged and skipped; the following
    // record still projects.
    await Stream.fromIterable([JSON.Encode.int(42), str("row-after")])
    ->handler
    ->Effect.runPromise
    expect(saved)->toEqual([("row-after", str(""))])
  })

  // Money is minor units inside and an amount where it is written. A row stored
  // in the inner form has no `amount`, and the list that reads it fails whole.
  describe("of a state holding money", () => {
    let eur = minorUnits => Reventless.Money.ofMinorUnits(~minorUnits, ~currency=EUR)
    let stored = (~amount, ~note) =>
      obj([
        ("total", obj([("amount", JSON.Encode.float(amount)), ("currency", str("EUR"))])),
        ("note", str(note)),
      ])
    let run = async (ops, project) => {
      let handler = StateViewSliceEntryPoint_Ops.makeJsonEventsHandler(
        ~sliceName="PricedSlice",
        ~eventSchema=S.string,
        ~project,
        ~queryDbOps=ops,
        ~subIdConfig=None,
        ~stateSchema=Some(pricedStateSchema),
      )
      await Stream.fromIterable([str("row-1")])->handler->Effect.runPromise
    }

    test(
      "a new row is stored with the amount",
      async () => {
        let saved = []
        await run(
          makeStub(saved),
          ({event, _}) => [Set(event, {total: eur(2865400.0), note: "new"})],
        )
        expect(saved)->toEqual([("row-1", stored(~amount=28654.0, ~note="new"))])
      },
    )

    test(
      "an update reads the stored amount as money and stores it as one",
      async () => {
        let saved = []
        let ops = {
          ...makeStub(saved),
          loadStream: _ => Stream.fromIterable([stored(~amount=10.5, ~note="old")]),
        }
        await run(
          ops,
          ({event, _}) => [
            Update(
              event,
              state => {
                total: eur(state.total.minorUnits *. 2.0),
                note: state.note ++ "+",
              },
            ),
          ],
        )
        expect(saved)->toEqual([("row-1", stored(~amount=21.0, ~note="old+"))])
      },
    )
  })

  test("appends a trail entry from the envelope's producer time, and its dates", async () => {
    let saved = []
    let handler = StateViewSliceEntryPoint_Ops.makeJsonEventsHandler(
      ~sliceName="TrailSlice",
      ~eventSchema=S.string,
      ~project=({event, _}) => [Set(event, {lifecycle: Placed, trail: []})],
      ~queryDbOps=makeStub(saved),
      ~subIdConfig=None,
      ~stateSchema=Some(trailedStateSchema),
    )
    await Stream.fromIterable([
      obj([("event", str("row-1")), ("meta", obj([("time", str("2026-03-02T09:00:00Z"))]))]),
    ])
    ->handler
    ->Effect.runPromise
    expect(saved)->toEqual([
      (
        "row-1",
        obj([
          ("lifecycle", str("Placed")),
          (
            "trail",
            JSON.Encode.array([
              obj([("state", str("Placed")), ("at", str("2026-03-02T09:00:00Z"))]),
            ]),
          ),
          ("_entered_Placed", str("2026-03-02T09:00:00Z")),
          ("_entered_Placed_first", str("2026-03-02T09:00:00Z")),
          ("_visits_Placed", JSON.Encode.int(1)),
          ("_entered_current", str("2026-03-02T09:00:00Z")),
          ("_trail", str("1")),
        ]),
      ),
    ])
  })

  // Without a producer time there is no instant to stamp, so the row is written
  // as the projection produced it rather than with an entry the read path would
  // refuse.
  test("appends nothing when the envelope carries no producer time", async () => {
    let saved = []
    let handler = StateViewSliceEntryPoint_Ops.makeJsonEventsHandler(
      ~sliceName="TrailSlice",
      ~eventSchema=S.string,
      ~project=({event, _}) => [Set(event, {lifecycle: Placed, trail: []})],
      ~queryDbOps=makeStub(saved),
      ~subIdConfig=None,
      ~stateSchema=Some(trailedStateSchema),
    )
    await Stream.fromIterable([obj([("event", str("row-1"))])])->handler->Effect.runPromise
    expect(saved)->toEqual([
      ("row-1", obj([("lifecycle", str("Placed")), ("trail", JSON.Encode.array([]))])),
    ])
  })

  // A view reads a stream that carries every event of its plugin's log.
  describe("of a view that consumes some of the log's event types", () => {
    let errorsOf = async run => {
      let logged = []
      let original = console["log"]
      console["log"] = line => logged->Array.push(line)
      try {
        await run()
      } catch {
      | exn =>
        console["log"] = original
        throw(exn)
      }
      console["log"] = original
      logged->Array.filter(line => line->String.includes("failed to decode event"))
    }
    let variant = (tag, fields) =>
      obj([("event", obj([("TAG", str(tag))]->Array.concat(fields))), ("recordedAt", str("t"))])
    let run = async (saved, events) => {
      let handler = StateViewSliceEntryPoint_Ops.makeJsonEventsHandler(
        ~sliceName="Shelves",
        ~eventSchema=shelfEventSchema,
        ~project=({event, _}) =>
          switch event {
          | ShelfAdded({shelfId}) => [Set(shelfId, str("added"))]
          | ShelvesCleared => [Set("all", str("cleared"))]
          },
        ~queryDbOps=makeStub(saved),
        ~subIdConfig=None,
        ~stateSchema=None,
      )
      await Stream.fromIterable(events)->handler->Effect.runPromise
    }

    test(
      "an event type it does not consume is passed over without an error",
      async () => {
        let saved = []
        let errors = await errorsOf(
          () =>
            run(
              saved,
              [
                variant("ShelfPainted", [("color", str("red"))]),
                obj([("event", str("ShopOpened"))]),
                variant("ShelfAdded", [("shelfId", str("s1"))]),
              ],
            ),
        )
        expect(saved)->toEqual([("s1", str("added"))])
        expect(errors)->toEqual([])
      },
    )

    test(
      "an event consumed by its name alone is read, whatever details it has",
      async () => {
        let saved = []
        await run(saved, [variant("ShelvesCleared", [("reason", str("move"))])])
        expect(saved)->toEqual([("all", str("cleared"))])
      },
    )

    test(
      "a consumed event that does not fit is an error naming the type and field",
      async () => {
        let saved = []
        let errors = await errorsOf(
          () =>
            run(
              saved,
              [variant("ShelfAdded", []), variant("ShelfAdded", [("shelfId", str("s2"))])],
            ),
        )
        expect(saved)->toEqual([("s2", str("added"))])
        expect(errors->Array.length)->toBe(1)
        let line = errors->Array.getUnsafe(0)
        expect(line->String.includes("ShelfAdded"))->toBe(true)
        expect(line->String.includes("shelfId"))->toBe(true)
      },
    )
  })
})
