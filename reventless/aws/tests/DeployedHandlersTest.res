// Each deployed function that reads or stores an app's event, given one stored at an old
// version: started through its entry shell from the handler configuration its builder
// writes, with the code archive laid out as a deploy writes it, and a message as its
// queue or stream delivers it. Only the AWS calls are stood in for (deployedFunction).
// Run with DEPLOYED_WITHOUT_VERSIONS=1, the archive carries no versions and each test of
// an old event fails.

open JestGlobals

type handler
type delivery

@module("./deployedFunction.mjs") external layArchive: unit => string = "layArchive"
@module("./deployedFunction.mjs")
external start: (string, string) => promise<handler> = "start"
@module("./deployedFunction.mjs")
external invoke: (handler, delivery) => promise<result<JSON.t, string>> = "invoke"
@module("./deployedFunction.mjs") external store: (string, array<JSON.t>) => unit = "store"
@module("./deployedFunction.mjs") external written: string => array<JSON.t> = "written"
@module("./deployedFunction.mjs") external sentMessages: unit => array<JSON.t> = "sentMessages"
@module("./deployedFunction.mjs") external published: unit => array<JSON.t> = "published"
@module("./deployedFunction.mjs")
external storedItemAdded: (Nullable.t<int>, string) => JSON.t = "storedItemAdded"
@module("./deployedFunction.mjs")
external storedStocked: (Nullable.t<int>, string) => JSON.t = "storedStocked"
@module("./deployedFunction.mjs")
external storedProductAdded: string => JSON.t = "storedProductAdded"
@module("./deployedFunction.mjs") external productStream: string = "productStream"
@module("./deployedFunction.mjs") external emptyDelivery: delivery = "emptyDelivery"
@module("./deployedFunction.mjs") external dcbStream: string = "dcbStream"
@module("./deployedFunction.mjs") external shelfStream: string = "shelfStream"
@module("./deployedFunction.mjs")
external streamDelivery: (string, JSON.t) => delivery = "streamDelivery"
@module("./deployedFunction.mjs")
external queueDelivery: (string, JSON.t) => delivery = "queueDelivery"
@module("./deployedFunction.mjs")
external apiDelivery: (string, JSON.t) => delivery = "apiDelivery"
@module("./deployedFunction.mjs")
external viewAsDeployed: bool => {"answer": result<JSON.t, string>, "rows": array<JSON.t>} =
  "viewAsDeployed"

// As stored at version 1, and as newer code stored it.
let old = Nullable.undefined
let newer = Nullable.make(3)

// What a function wrote, read leniently: the fields a test looks at.
@schema
type storedEvent = {event: string, data: JSON.t, schemaVersion?: int}
@schema
type message = {command?: JSON.t, event?: JSON.t}
@schema
type outcome = {__typename: string, errorCode?: string, cause?: string}

let storedEvents = table =>
  written(table)->Array.map(item => item->S.parseOrThrow(~to=storedEventSchema))
let commandsSent = () =>
  sentMessages()->Array.filterMap(m => (m->S.parseOrThrow(~to=messageSchema)).command)
let eventsPublished = () =>
  published()->Array.filterMap(m => (m->S.parseOrThrow(~to=messageSchema)).event)
let rowsOf = (table, fields) =>
  written(table)->Array.map(row =>
    switch row {
    | Object(d) => fields->Array.map(f => (f, d->Dict.get(f)->Option.getOr(Null)))->Dict.fromArray
    | _ => Dict.make()
    }
  )
let outcomeOf = answer => answer->Result.map(a => a->S.parseOrThrow(~to=outcomeSchema))

let json = text => text->JSON.parseOrThrow
let delivered = Ok(json(`""`))
let shop = (shell: string) => start(shell, DeployedShop.pluginDefinitionJson)

beforeAll(() => {
  let _ = layArchive()
})

describe("a deployed function given an event of an old version", () => {
  test("the aggregate's function decides on it and stores the current version", async () => {
    let handler = await shop("AggregateEntryPoint.mjs")
    store("ShelfLog", [storedStocked(old, "s-1")])
    let stock = queueDelivery("s-1", json(`{"TAG":"Stock","count":2}`))
    expect(await handler->invoke(stock))->toEqual(delivered)
    // Stored as `"3"`, read as 3: five on the shelf now.
    expect(storedEvents("ShelfLog"))->toEqual([
      {event: "Stocked", data: json(`{"count":5}`), schemaVersion: 2},
    ])
  })

  test("the DCB command function decides on it and stores the current version", async () => {
    let handler = await shop("DcbCommandTopicEntryPoint.mjs")
    store("ShopDcb", [storedItemAdded(old, "i-1")])
    let addItem = apiDelivery("AddItem", json(`{"itemId":"i-1","title":"Lamp"}`))
    expect((await handler->invoke(addItem))->outcomeOf)->toEqual(
      Ok({__typename: "CommandAccepted"}),
    )
    // The stored one is read as one copy: this is the second.
    expect(storedEvents("ShopDcb"))->toEqual([
      {
        event: "ItemAdded",
        data: json(`{"itemId":"i-1","title":"Lamp","copies":2}`),
        schemaVersion: 2,
      },
    ])
  })

  test("the view writes the row of the current shape", async () => {
    let handler = await shop("StateViewSliceEntryPoint.mjs")
    store("ShopItems", [])
    expect(await handler->invoke(streamDelivery(dcbStream, storedItemAdded(old, "i-1"))))->toEqual(
      delivered,
    )
    expect(rowsOf("ShopItems", ["itemId", "title", "copies"]))->toEqual([
      dict{"itemId": json(`"i-1"`), "title": json(`"Lamp"`), "copies": json(`1`)},
    ])
  })

  test("the read model writes the row of the current shape", async () => {
    let handler = await shop("ReadModelEntryPoint.mjs")
    store("ShopShelves", [])
    expect(await handler->invoke(streamDelivery(shelfStream, storedStocked(old, "s-1"))))->toEqual(
      delivered,
    )
    expect(rowsOf("ShopShelves", ["id", "count"]))->toEqual([
      dict{"id": json(`"s-1"`), "count": json(`3`)},
    ])
  })

  test(
    "the automation sends its command, and the outbound translation sends what it read",
    async () => {
      let handler = await shop("AutomationSliceEntryPoint.mjs")
      store("RestockTodo", [])
      expect(
        await handler->invoke(streamDelivery(dcbStream, storedItemAdded(old, "i-1"))),
      )->toEqual(delivered)
      expect(commandsSent())->toEqual([json(`{"TAG":"Stock","count":1}`)])
      expect(DeployedShop.AnnounceTranslation.announced)->toEqual([
        ({itemId: "i-1", title: "Lamp"}: DeployedShop.Announce.outboundItem),
      ])
    },
  )

  test("the event mapper sends its command", async () => {
    let handler = await shop("EventMapperEntryPoint.mjs")
    store("ShelfLog", [])
    expect(await handler->invoke(streamDelivery(shelfStream, storedStocked(old, "s-1"))))->toEqual(
      delivered,
    )
    expect(commandsSent())->toEqual([json(`{"TAG":"Stock","count":3}`)])
  })

  test("the side effect is given the current shape", async () => {
    let handler = await shop("SideEffectEntryPoint.mjs")
    expect(await handler->invoke(streamDelivery(shelfStream, storedStocked(old, "s-1"))))->toEqual(
      delivered,
    )
    expect(DeployedShop.ShelfCounter.heard)->toEqual([3])
  })

  test("the event collector publishes what its extension point makes of it", async () => {
    let handler = await shop("EventCollectorEntryPoint.mjs")
    store("ShelfLog", [])
    expect(await handler->invoke(streamDelivery(shelfStream, storedStocked(old, "s-1"))))->toEqual(
      delivered,
    )
    expect(eventsPublished())->toEqual([json(`{"TAG":"ShelfStocked","shelfId":"s-1","count":3}`)])
  })

  test("the event collector finds a delegate its mapping aliases", async () => {
    let handler = await shop("EventCollectorEntryPoint.mjs?aliased")
    store("ShelfLog", [])
    expect(await handler->invoke(streamDelivery(shelfStream, storedStocked(old, "s-1"))))->toEqual(
      delivered,
    )
    expect(eventsPublished())->toEqual([json(`{"TAG":"ShelfStocked","shelfId":"s-1","count":3}`)])
  })
})

describe("the aggregates example's extension points, as compiled, deployed", () => {
  test("the catalog's publishes what its aliased delegate stored", async () => {
    let handler = await shop("EventCollectorEntryPoint.mjs?catalog")
    store("ProductLog", [])
    expect(
      await handler->invoke(streamDelivery(productStream, storedProductAdded("p-1"))),
    )->toEqual(delivered)
    expect(eventsPublished())->toEqual([
      json(`{"TAG":"ProductBecameAvailable","productId":"p-1","name":"Lamp","price":12.5}`),
    ])
  })

  test("the ordering's starts", async () => {
    let handler = await shop("EventCollectorEntryPoint.mjs?ordering")
    expect(await handler->invoke(emptyDelivery))->toEqual(delivered)
  })
})

describe("a deployed event collector whose mapping an older PPX compiled", () => {
  test("fails at its start, naming the mapping file", async () => {
    let handler = await shop("EventCollectorEntryPoint.mjs?older")
    switch await handler->invoke(streamDelivery(shelfStream, storedStocked(old, "s-1"))) {
    | Error(message) =>
      expect(message->String.includes("DeployedShopShelvesOlderMapping.res.mjs"))->toBe(true)
      expect(message->String.includes("rebuild"))->toBe(true)
    | Ok(_) => expect("delivered")->toBe("failed")
    }
  })
})

// Each fails the delivery, so it is tried again once the newer code is there; the DCB
// command function refuses the command with the cause VERSION instead.
describe("a deployed function given an event newer than its code", () => {
  // For that reason and no other, and having written nothing to `rows`.
  let failsTheDelivery = async (shell, ~stored=?, ~rows="Nothing", delivery) => {
    let handler = await shop(shell)
    switch stored {
    | Some((table, item)) => store(table, [item])
    | None => store("Nothing", [])
    }
    expect(await handler->invoke(delivery))->toEqual(Error("Message-Reventless.NewerEvent"))
    expect(written(rows))->toEqual([])
  }

  test("the aggregate's function", () =>
    failsTheDelivery(
      "AggregateEntryPoint.mjs",
      ~stored=("ShelfLog", storedStocked(newer, "s-2")),
      queueDelivery("s-2", json(`{"TAG":"Stock","count":2}`)),
    )
  )
  test("the view", () =>
    failsTheDelivery(
      "StateViewSliceEntryPoint.mjs",
      ~rows="ShopItems",
      streamDelivery(dcbStream, storedItemAdded(newer, "i-2")),
    )
  )
  test("the read model", () =>
    failsTheDelivery(
      "ReadModelEntryPoint.mjs",
      ~rows="ShopShelves",
      streamDelivery(shelfStream, storedStocked(newer, "s-2")),
    )
  )
  test("the automation and the outbound translation", () =>
    failsTheDelivery(
      "AutomationSliceEntryPoint.mjs",
      streamDelivery(dcbStream, storedItemAdded(newer, "i-2")),
    )
  )
  test("the event mapper", () =>
    failsTheDelivery(
      "EventMapperEntryPoint.mjs",
      streamDelivery(shelfStream, storedStocked(newer, "s-2")),
    )
  )
  test("the side effect", () =>
    failsTheDelivery(
      "SideEffectEntryPoint.mjs",
      streamDelivery(shelfStream, storedStocked(newer, "s-2")),
    )
  )
  test("the event collector", () =>
    failsTheDelivery(
      "EventCollectorEntryPoint.mjs",
      streamDelivery(shelfStream, storedStocked(newer, "s-2")),
    )
  )

  test("the DCB command function refuses the command with the cause VERSION", async () => {
    let handler = await shop("DcbCommandTopicEntryPoint.mjs")
    store("ShopDcb", [storedItemAdded(newer, "i-2")])
    let addItem = apiDelivery("AddItem", json(`{"itemId":"i-2","title":"Lamp"}`))
    expect((await handler->invoke(addItem))->outcomeOf)->toEqual(
      Ok({__typename: "CommandRejected", errorCode: "UnreadableEvent", cause: "VERSION"}),
    )
    expect(storedEvents("ShopDcb"))->toEqual([])
  })
})

// On AWS the framework comes from the layer and the app from the archive. The versions
// module registers in the framework the handler reads with only if both resolve to one
// copy of reventless-spec.
describe("the versions reach the framework the handler reads with", () => {
  testSync("as deployed, the view reads the old event", () => {
    let deployed = viewAsDeployed(false)
    expect(deployed["answer"])->toEqual(delivered)
    expect(deployed["rows"]->Array.length)->toBe(1)
  })

  testSync("with a second copy of the framework in the archive, it could not", () => {
    expect(viewAsDeployed(true)["rows"])->toEqual([])
  })
})
