// Guards the typed cold-start core hoisted out of AutomationSliceEntryPoint.mjs
// — the entry point whose former shell had silently drifted from the reworked
// callback functors (single-applied curried Make, `todoItems.contents`, wrong
// phase1 shape) and threw on its first event:
//   - parseHandlerConfig — incl. the new `bodyModule` + `context` fields the
//     repaired wiring depends on.
//   - makeAutomationJsonEventsHandler — raw envelope JSONs + context into
//     phase 1, sync → awaited phase 2 → sync ordering.
//   - makeOutboundJsonEventsHandler — tolerant DcbDecode of the inner `event`
//     payload (non-consumed event types dropped silently), decoded events into
//     phase 1.

open JestGlobals

let str = JSON.Encode.string
let obj = pairs => JSON.Encode.object(Dict.fromArray(pairs))

describe("AutomationSliceEntryPoint_Ops.parseHandlerConfig", () => {
  testSync("empty raw config yields no handlers", () => {
    expect(AutomationSliceEntryPoint_Ops.parseHandlerConfig("")->Array.length)->toBe(0)
  })

  testSync("decodes a full entry incl. bodyModule and context", () => {
    let config =
      obj([
        (
          "handlers",
          JSON.Encode.array([
            obj([
              ("specModule", str("@x/plugin/src/Order/AutomationSlice/Restock.res.mjs")),
              ("bodyModule", str("@x/plugin/src/Order/AutomationSlice/Restock_Automation.res.mjs")),
              ("callbackType", str("automation")),
              ("queryDbTableName", str("RestockTodo-abc")),
              ("dcbQueueUrl", str("https://sqs/queue.fifo")),
              ("sourceUrn", str("arn:aws:dynamodb:eu-west-1:1:table/log/stream/x")),
              (
                "context",
                obj([
                  ("environment", str("alpha")),
                  ("platformName", str("OnlineShop")),
                  ("pluginName", str("Ordering")),
                  ("sliceName", str("Restock")),
                ]),
              ),
            ]),
          ]),
        ),
      ])->JSON.stringify
    let entries = AutomationSliceEntryPoint_Ops.parseHandlerConfig(config)
    expect(entries->Array.length)->toBe(1)
    let e = entries->Array.getUnsafe(0)
    expect(e.bodyModule)->toBe("@x/plugin/src/Order/AutomationSlice/Restock_Automation.res.mjs")
    expect(e.callbackType)->toBe("automation")
    expect(e.dcbQueueUrl)->toBe("https://sqs/queue.fifo")
    switch e.context {
    | Some(ctx) => {
        expect(ctx.environment)->toBe("alpha")
        expect(ctx.platformName)->toBe("OnlineShop")
        expect(ctx.pluginName)->toBe("Ordering")
        expect(ctx.sliceName)->toBe("Restock")
      }
    | None => JsError.throwWithMessage("expected Some(context)")
    }
  })

  testSync("a stale entry without bodyModule/context decodes with defaults", () => {
    let config =
      obj([
        (
          "handlers",
          JSON.Encode.array([
            obj([
              ("specModule", str("a.res.mjs")),
              ("callbackType", str("outbound")),
              ("queryDbTableName", str("t")),
              ("dcbQueueUrl", str("u")),
              ("sourceUrn", str("arn")),
            ]),
          ]),
        ),
      ])->JSON.stringify
    let e = AutomationSliceEntryPoint_Ops.parseHandlerConfig(config)->Array.getUnsafe(0)
    expect(e.bodyModule)->toBe("")
    expect(e.context->Option.isNone)->toBe(true)
  })
})

// The compact form the builder emits: module paths and context ride in the
// archive registry, and the DCB queue + source urn are hoisted out of every
// entry that does not override them. Together these are what keep the Lambda's
// environment under AWS's 4KB ceiling as a plugin gains slices.
describe("AutomationSliceEntryPoint_Ops.parseHandlerConfigWithModules", () => {
  let modules =
    obj([
      (
        "Restock",
        obj([
          ("specModule", str("@x/plugin/src/Order/AutomationSlice/Restock.res.mjs")),
          ("bodyModule", str("@x/plugin/src/Order/AutomationSlice/Restock_Automation.res.mjs")),
          ("callbackType", str("automation")),
          (
            "context",
            obj([
              ("environment", str("alpha")),
              ("platformName", str("OnlineShop")),
              ("pluginName", str("Ordering")),
              ("sliceName", str("Restock")),
            ]),
          ),
        ]),
      ),
      (
        "Ship",
        obj([
          ("specModule", str("@x/plugin/src/Order/OutboundTranslationSlice/Ship.res.mjs")),
          (
            "bodyModule",
            str("@x/plugin/src/Order/OutboundTranslationSlice/Ship_Translation.res.mjs"),
          ),
          ("callbackType", str("outbound")),
        ]),
      ),
    ])->JSON.stringify

  let compactConfig = handlers =>
    obj([
      ("queueUrl", str("https://sqs/dcb")),
      ("commandQueueIsFifo", JSON.Encode.bool(false)),
      ("urns", JSON.Encode.array([str("arn:dcb:log")])),
      ("handlers", JSON.Encode.array(handlers)),
    ])->JSON.stringify

  testSync("a compact entry takes its modules from the registry and the shared defaults", () => {
    let config = compactConfig([obj([("n", str("Restock")), ("q", str("RestockTodo-abc"))])])
    let e =
      AutomationSliceEntryPoint_Ops.parseHandlerConfigWithModules(modules, config)->Array.getUnsafe(
        0,
      )
    expect(e.specModule)->toBe("@x/plugin/src/Order/AutomationSlice/Restock.res.mjs")
    expect(e.bodyModule)->toBe("@x/plugin/src/Order/AutomationSlice/Restock_Automation.res.mjs")
    expect(e.callbackType)->toBe("automation")
    expect(e.queryDbTableName)->toBe("RestockTodo-abc")
    expect(e.dcbQueueUrl)->toBe("https://sqs/dcb")
    expect(e.commandQueueIsFifo)->toEqual(Some(false))
    expect(e.sourceUrn)->toBe("arn:dcb:log")
    switch e.context {
    | Some(ctx) => expect(ctx.sliceName)->toBe("Restock")
    | None => JsError.throwWithMessage("expected Some(context)")
    }
  })

  testSync("an entry that works through a view carries its table and indexes", () => {
    let config = compactConfig([
      obj([
        ("n", str("Restock")),
        ("q", str("RestockTodo-abc")),
        (
          "r",
          obj([("t", str("OpenBaskets-abc")), ("i", obj([("categoryId", str("byCategory"))]))]),
        ),
      ]),
    ])
    let e =
      AutomationSliceEntryPoint_Ops.parseHandlerConfigWithModules(modules, config)->Array.getUnsafe(
        0,
      )
    expect(e.rowsTable)->toEqual(Some("OpenBaskets-abc"))
    expect(e.rowsIndexes)->toEqual(Some(Dict.fromArray([("categoryId", "byCategory")])))
  })

  testSync("per-entry queue and urn override the shared defaults", () => {
    let config = compactConfig([
      obj([
        ("n", str("Ship")),
        ("q", str("ShipTodo-abc")),
        ("u", JSON.Encode.array([str("arn:aggregate:orders"), str("arn:dcb:log")])),
        ("k", str("https://sqs/orders.fifo")),
        ("f", JSON.Encode.bool(true)),
      ]),
    ])
    let e =
      AutomationSliceEntryPoint_Ops.parseHandlerConfigWithModules(modules, config)->Array.getUnsafe(
        0,
      )
    expect(e.callbackType)->toBe("outbound")
    expect(e.dcbQueueUrl)->toBe("https://sqs/orders.fifo")
    expect(e.commandQueueIsFifo)->toEqual(Some(true))
    // The first of its own urns, not the shared one.
    expect(e.sourceUrn)->toBe("arn:aggregate:orders")
    expect(e.context->Option.isNone)->toBe(true)
  })

  testSync("a compact entry with no registry match yields no bodyModule to skip on", () => {
    let config = compactConfig([obj([("n", str("Gone")), ("q", str("GoneTodo-abc"))])])
    let e =
      AutomationSliceEntryPoint_Ops.parseHandlerConfigWithModules(modules, config)->Array.getUnsafe(
        0,
      )
    expect(e.specModule)->toBe("")
    expect(e.bodyModule)->toBe("")
  })

  testSync("full-key entries still decode when a registry is present", () => {
    let config =
      obj([
        (
          "handlers",
          JSON.Encode.array([
            obj([
              ("specModule", str("a.res.mjs")),
              ("bodyModule", str("b.res.mjs")),
              ("callbackType", str("outbound")),
              ("queryDbTableName", str("t")),
              ("dcbQueueUrl", str("u")),
              ("sourceUrn", str("arn")),
            ]),
          ]),
        ),
      ])->JSON.stringify
    let e =
      AutomationSliceEntryPoint_Ops.parseHandlerConfigWithModules(modules, config)->Array.getUnsafe(
        0,
      )
    expect(e.specModule)->toBe("a.res.mjs")
    expect(e.dcbQueueUrl)->toBe("u")
  })
})

// Shared stubs — the pipelines only touch phase1/phase2 plus the injected
// sync/publish, so the callback records carry empty TODO dicts.
let noopPublish: ReventlessCore.CommandTopic.publishJsons = async _ => ()

describe("AutomationSliceEntryPoint_Ops.makeAutomationJsonEventsHandler", () => {
  test("passes raw envelope JSONs + context to phase 1; sync → phase 2 → sync", async () => {
    let steps = []
    let receivedJsons = ref([])
    let receivedCtx = ref(None)
    let callback: AutomationSliceEntryPoint_Ops.automationCallback = {
      todoItems: Dict.make(),
      phase1: async (jsons, ctx, ~capabilities as _) => {
        receivedJsons := jsons
        receivedCtx := Some(ctx)
        steps->Array.push("phase1")
      },
      phase2: async (_publish, ~publishJsonsAndWait as _=?, ~readRows as _=?) =>
        steps->Array.push("phase2"),
      schedules: Dict.make(),
      takeScheduleChanges: () => [],
      rebuildSchedules: _ => (),
    }
    let context: Reventless.AutomationSlice.context = {
      environment: "test",
      platformName: "P",
      pluginName: "Pl",
      sliceName: "S",
    }
    let handler = AutomationSliceEntryPoint_Ops.makeAutomationJsonEventsHandler(
      ~context,
      ~callback,
      ~publishJsons=noopPublish,
      ~syncTodoItems=async () => steps->Array.push("sync"),
      ~loadTodoItems=async () => steps->Array.push("restore"),
    )
    let envelope = obj([("meta", obj([("service", str("Order"))])), ("event", str("Placed"))])
    await Stream.fromIterable([envelope, str("bare")])->handler->Effect.runPromise
    // Raw JSONs — the callback unwraps envelopes itself.
    expect(receivedJsons.contents)->toEqual([envelope, str("bare")])
    expect(receivedCtx.contents->Option.map(c => c.Reventless.AutomationSlice.sliceName))->toEqual(
      Some("S"),
    )
    // `restore` first: rehydrating the TODO list after phase 1 would let a stored
    // row overwrite one this batch just collected, and after phase 2 would leave
    // the reloaded backlog unprocessed until another invocation.
    expect(steps)->toEqual(["restore", "phase1", "sync", "phase2", "sync"])
  })

  // The rows are the truth: a platform told before they are stored could hold a
  // schedule no row knows of, if the store write then failed.
  test("stores a changed schedule's rows before telling the platform", async () => {
    let steps = []
    let daily = Reventless.Schedule.Calendar({calendar: Daily({hour: 6, minute: 0})})
    let callback: AutomationSliceEntryPoint_Ops.automationCallback = {
      todoItems: Dict.make(),
      phase1: async (_jsons, _ctx, ~capabilities as _) => steps->Array.push("phase1"),
      phase2: async (_publish, ~publishJsonsAndWait as _=?, ~readRows as _=?) =>
        steps->Array.push("phase2"),
      schedules: Dict.make(),
      takeScheduleChanges: () => [Put({key: "r1", time: daily})],
      rebuildSchedules: _ => (),
    }
    let schedules: AutomationSliceEntryPoint_Ops.schedulesStep = {
      load: async () => steps->Array.push("load schedules"),
      sync: async () => steps->Array.push("sync schedules"),
      platform: {
        put: async (~key, _) => steps->Array.push(`put ${key}`),
        removeName: async name => steps->Array.push(`remove ${name}`),
        names: async () => [],
        nameOf: key => key,
      },
    }
    let handler = AutomationSliceEntryPoint_Ops.makeAutomationJsonEventsHandler(
      ~context={environment: "test", platformName: "P", pluginName: "Pl", sliceName: "S"},
      ~callback,
      ~publishJsons=noopPublish,
      ~syncTodoItems=async () => steps->Array.push("sync"),
      ~loadTodoItems=async () => steps->Array.push("restore"),
      ~schedules=() => Some(schedules),
    )
    await Stream.fromIterable([str("e")])->handler->Effect.runPromise
    expect(steps)->toEqual([
      "restore",
      "load schedules",
      "phase1",
      "sync",
      "sync schedules",
      "put r1",
      "phase2",
      "sync",
    ])
  })
})

describe("AutomationSliceEntryPoint_Ops.runSweeps", () => {
  let dummyRegistered: StreamRoutedEntryPoint_Ops.registeredHandler = {
    handler: (_event, _context) => Effect.succeed(),
  }
  let sliceThat = (~comp, ~run): AutomationSliceEntryPoint_Ops.builtSlice => {
    registered: dummyRegistered,
    sweep: run,
    comp,
    name: comp,
    tick: None,
  }

  test("sweeps every slice", async () => {
    let swept = []
    await AutomationSliceEntryPoint_Ops.runSweeps([
      sliceThat(~comp="A", ~run=async () => swept->Array.push("a")),
      sliceThat(~comp="B", ~run=async () => swept->Array.push("b")),
    ])
    expect(swept)->toEqual(["a", "b"])
  })

  // A sweep exists to recover from a failing external call, so one slice whose
  // geocoder is still down must not cost every other slice on the Lambda its
  // turn — that would be a worse version of the problem being fixed.
  test("a throwing slice does not stop the others", async () => {
    let swept = []
    await AutomationSliceEntryPoint_Ops.runSweeps([
      sliceThat(~comp="A", ~run=async () => swept->Array.push("a")),
      sliceThat(~comp="Boom", ~run=async () => JsError.throwWithMessage("gateway down")),
      sliceThat(~comp="C", ~run=async () => swept->Array.push("c")),
    ])
    expect(swept)->toEqual(["a", "c"])
  })
})

describe("AutomationSliceEntryPoint_Ops.runTick", () => {
  let dummyRegistered: StreamRoutedEntryPoint_Ops.registeredHandler = {
    handler: (_event, _context) => Effect.succeed(),
  }
  let ticks = []
  let slice = (~name, ~tick): AutomationSliceEntryPoint_Ops.builtSlice => {
    registered: dummyRegistered,
    sweep: async () => (),
    comp: name,
    name,
    tick,
  }
  let slices = [
    slice(~name="Outbound", ~tick=None),
    slice(~name="DemandReport", ~tick=Some(async (~key, ~at) => ticks->Array.push((key, at)))),
  ]

  test("delivers the scheduled time to the named slice", async () => {
    await AutomationSliceEntryPoint_Ops.runTick(
      slices,
      {slice: "DemandReport", key: "default", at: "2026-10-16T06:00:00Z"},
    )
    expect(ticks)->toEqual([("default", Date.fromString("2026-10-16T06:00:00Z")->Date.getTime)])
  })

  // A throw makes the Scheduler retry, and leaves a log line to find.
  test("refuses a slice it does not host, or one that maps no Clock", async () => {
    let refused = async invocation =>
      switch await AutomationSliceEntryPoint_Ops.runTick(slices, invocation) {
      | () => false
      | exception _ => true
      }
    expect(await refused({slice: "Nobody", key: "default", at: "2026-10-16T06:00:00Z"}))->toBe(true)
    expect(await refused({slice: "Outbound", key: "default", at: "2026-10-16T06:00:00Z"}))->toBe(
      true,
    )
    expect(await refused({slice: "DemandReport", key: "default", at: "soon"}))->toBe(true)
  })
})

// Consumed-event fixture for the outbound decode: one consumed variant with a
// payload, one payload-less, decoded from a source that also emits types this
// slice does not consume.
@schema
type outboundEvent =
  | OrderPlaced({orderId: string})
  | OrderArchived

describe("AutomationSliceEntryPoint_Ops.makeOutboundJsonEventsHandler", () => {
  test("decodes inner event payloads, drops non-consumed types silently", async () => {
    let steps = []
    let received = ref([])
    let callback: AutomationSliceEntryPoint_Ops.outboundCallback<outboundEvent> = {
      todoItems: Dict.make(),
      phase1: async (events, ~metas as _=?, ~capabilities as _) => {
        received := events
        steps->Array.push("phase1")
      },
      phase2: async (_publish, ~capabilities as _, ~publishJsonsAndWait as _=?, ~claim as _=?) =>
        steps->Array.push("phase2"),
    }
    let handler = AutomationSliceEntryPoint_Ops.makeOutboundJsonEventsHandler(
      ~consumedEventSchema=outboundEventSchema,
      ~callback,
      ~publishJsons=noopPublish,
      ~syncTodoItems=async () => steps->Array.push("sync"),
      ~loadTodoItems=async () => steps->Array.push("restore"),
      ~claim=async (_, _) => true,
    )
    // `id` is the envelope's subject — the entity the event was published for.
    // An Aggregate's event payload does not repeat it, so this is the only place
    // `collect` can learn which customer/order an event belongs to.
    let placed = obj([
      ("id", str("ord-1")),
      ("meta", obj([("service", str("Order"))])),
      ("event", obj([("TAG", str("OrderPlaced")), ("orderId", str("ord-1"))])),
    ])
    // Not consumed by this slice — dropped without an error.
    let ignored = obj([("event", obj([("TAG", str("OrderShipped")), ("orderId", str("ord-1"))]))])
    // Bare payload-less variant, no envelope and therefore no id.
    let archived = str("OrderArchived")
    await Stream.fromIterable([placed, ignored, archived])->handler->Effect.runPromise
    // Pairs, not bare events. Asserting the bare shape is what let the AWS entry
    // point ship a phase1 that destructured `undefined` out of a non-tuple: the
    // test agreed with the drifted local type instead of with the callback.
    expect(received.contents)->toEqual([
      ("ord-1", OrderPlaced({orderId: "ord-1"})),
      ("", OrderArchived),
    ])
    // `restore` first: rehydrating the TODO list after phase 1 would let a stored
    // row overwrite one this batch just collected, and after phase 2 would leave
    // the reloaded backlog unprocessed until another invocation.
    expect(steps)->toEqual(["restore", "phase1", "sync", "phase2", "sync"])
  })
})
