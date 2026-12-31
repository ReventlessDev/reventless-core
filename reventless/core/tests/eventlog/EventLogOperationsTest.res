open JestGlobals
open EventLogFixtures

// Wire up EventLog_Operations with mock storage and mock EventTopic
module TestOps: EventLog_Operations.Ops with module Spec = ItemEventLogSpec = {
  module Spec = ItemEventLogSpec
  module EventTopic = MockEventTopic
  let eventTopic = mockEventTopicOps
  let storage = mockStorage
}

module Ops = EventLog_Operations.Make(ItemEventLogSpec, TestOps)

let _ = beforeEach(() => reset())

describe("EventLog_Operations:", () => {
  describe("append", () => {
    testPromise(
      "stores encoded events in storage",
      async () => {
        let event = ItemEventLogSpec.ItemCreated({name: "Widget"})
        let event' = makeEvent'("item-1", event)
        let _ = await Ops.append(1, "item-1", [event'])
        let stored = storedEvents.contents->Dict.get("item-1")->Option.getOr([])
        expect(stored->Array.length)->toBe(1)
      },
    )

    testPromise(
      "publishes events to event topic",
      async () => {
        let event = ItemEventLogSpec.ItemCreated({name: "Widget"})
        let event' = makeEvent'("item-1", event)
        let _ = await Ops.append(1, "item-1", [event'])
        expect(capturedPublishes.contents->Array.length)->toBe(1)
      },
    )

    testPromise(
      "storage failure returns Error result",
      async () => {
        failNextAppend := true
        let event = ItemEventLogSpec.ItemCreated({name: "Widget"})
        let event' = makeEvent'("item-1", event)
        let result = await Ops.append(1, "item-1", [event'])
        // When storage returns Error (not throws), the operation still publishes
        // but the Error result is propagated back to the caller.
        expect(Result.isError(result))->toBe(true)
      },
    )

    testPromise(
      "multiple events all stored and published",
      async () => {
        let events' = [
          makeEvent'("item-1", ItemEventLogSpec.ItemCreated({name: "First"})),
          makeEvent'("item-2", ItemEventLogSpec.ItemCreated({name: "Second"})),
        ]
        let _ = await Ops.append(1, "agg-1", events')
        let stored = storedEvents.contents->Dict.get("agg-1")->Option.getOr([])
        expect((stored->Array.length, capturedPublishes.contents->Array.length))->toEqual((2, 2))
      },
    )

    testPromise(
      "returns Ok on success",
      async () => {
        let event' = makeEvent'("item-1", ItemEventLogSpec.ItemCreated({name: "Widget"}))
        let result = await Ops.append(1, "item-1", [event'])
        expect(Result.isOk(result))->toBe(true)
      },
    )
  })

  describe("replay", () => {
    testPromise(
      "returns empty array for unknown id",
      async () => {
        let events = await Ops.replay("unknown-id")
        expect(events->Array.length)->toBe(0)
      },
    )

    testPromise(
      "decodes stored events back to typed events",
      async () => {
        let event = ItemEventLogSpec.ItemCreated({name: "Widget"})
        let event' = makeEvent'("item-1", event)
        let _ = await Ops.append(1, "item-1", [event'])
        let replayed = await Ops.replay("item-1")
        expect(replayed->Array.length)->toBe(1)
        let first = replayed->Array.getUnsafe(0)
        expect(first)->toEqual(event)
      },
    )

    testPromise(
      "decodes multiple events in order",
      async () => {
        let events = [
          ItemEventLogSpec.ItemCreated({name: "Widget"}),
          ItemEventLogSpec.ItemDeleted({id: "item-1"}),
        ]
        let events' = events->Array.map(event => makeEvent'("item-1", event))
        let _ = await Ops.append(1, "item-1", events')
        let replayed = await Ops.replay("item-1")
        expect(replayed->Array.length)->toBe(2)
        expect(replayed)->toEqual(events)
      },
    )

    testPromise(
      "separate aggregates have independent event logs",
      async () => {
        let _ = await Ops.append(
          1,
          "agg-A",
          [makeEvent'("agg-A", ItemEventLogSpec.ItemCreated({name: "A"}))],
        )
        let _ = await Ops.append(
          1,
          "agg-B",
          [makeEvent'("agg-B", ItemEventLogSpec.ItemDeleted({id: "B"}))],
        )
        let eventsA = await Ops.replay("agg-A")
        let eventsB = await Ops.replay("agg-B")
        expect((eventsA->Array.length, eventsB->Array.length))->toEqual((1, 1))
      },
    )

    testPromise(
      "stops at an event that does not fit, naming the aggregate, the type and the field",
      async () => {
        // `name` is missing: an older shape. No empty name is invented for it.
        storedEvents.contents->Dict.set(
          "item-1",
          [`{"event":"ItemCreated","data":{"title":"Widget"}}`->JSON.parseOrThrow],
        )
        let message = switch await Ops.replay("item-1") {
        | _ => None
        | exception JsExn(e) => e->JsExn.message
        }->Option.getOr("")
        expect(message->String.includes("TestItemEventLog(item-1)"))->toBe(true)
        expect(message->String.includes("ItemCreated"))->toBe(true)
        expect(message->String.includes("name"))->toBe(true)
        expect(message->String.includes("Widget"))->toBe(false)
      },
    )
  })
})

module ItemCreatedV1 = {
  @schema
  type event = ItemCreated({title: string})
  let version = 1
  module Next = ItemEventLogSpec
  let upcast = (ItemCreated({title})): Next.event => Next.ItemCreated({name: title})
}

describe("an aggregate's replay", () => {
  afterEach(() => Reventless.EventVersions.reset())

  testPromise("reads an old event through the versions registered for its aggregate", async () => {
    Reventless.EventVersions.register([
      Reventless.EventVersions.make(
        ~source=Aggregate("TestItemEventLog"),
        ~eventType="ItemCreated",
        [module(ItemCreatedV1: Reventless.EventVersions.Version)],
      ),
    ])
    storedEvents.contents->Dict.set(
      "item-1",
      [
        `{"event":"ItemCreated","data":{"title":"Widget"}}`->JSON.parseOrThrow,
        `{"event":"ItemCreated","data":{"name":"Gadget"},"schemaVersion":2}`->JSON.parseOrThrow,
      ],
    )
    expect(await Ops.replay("item-1"))->toEqual([
      ItemEventLogSpec.ItemCreated({name: "Widget"}),
      ItemEventLogSpec.ItemCreated({name: "Gadget"}),
    ])
  })

  testPromise("stops at an event stamped newer than the code", async () => {
    storedEvents.contents->Dict.set(
      "item-1",
      [`{"event":"ItemCreated","data":{"name":"Widget"},"schemaVersion":2}`->JSON.parseOrThrow],
    )
    let newer = switch await Ops.replay("item-1") {
    | _ => false
    | exception Message.NewerEvent(_) => true
    }
    expect(newer)->toBe(true)
  })

  testPromise(
    "stamps an event with old versions with its current version, and replays it as it is",
    async () => {
      Reventless.EventVersions.register([
        Reventless.EventVersions.make(
          ~source=Aggregate("TestItemEventLog"),
          ~eventType="ItemCreated",
          [module(ItemCreatedV1: Reventless.EventVersions.Version)],
        ),
      ])
      let _ = await Ops.append(
        1,
        "item-1",
        [
          makeEvent'("item-1", ItemEventLogSpec.ItemCreated({name: "Widget"})),
          makeEvent'("item-1", ItemEventLogSpec.ItemDeleted({id: "item-1"})),
        ],
      )
      let stored = storedEvents.contents->Dict.get("item-1")->Option.getOr([])
      // The stored item is flat: the meta's keys sit beside the event's.
      let versionOf = json =>
        json->JSON.Decode.object->Option.flatMap(d => d->Dict.get("schemaVersion"))
      expect(stored->Array.map(versionOf))->toEqual([Some(JSON.Number(2.0)), None])
      expect(await Ops.replay("item-1"))->toEqual([
        ItemEventLogSpec.ItemCreated({name: "Widget"}),
        ItemEventLogSpec.ItemDeleted({id: "item-1"}),
      ])
    },
  )
})
