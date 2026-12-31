// A slice's decision stops at a stored event it consumes but cannot read, rather than
// deciding as if the event were not there.

open JestGlobals

let mock = DcbFixtures.makeMockStorage()

module Ops = DcbEventLog_Operations.Make({
  let name = "TestDcbEventLog"
  let serviceName = "TestDcbEventLog"
  let storage = mock.operations
  let publishJson = mock.mockPublishJson
})
let log: DcbEventLog.operations = {
  read: Ops.read,
  append: Ops.append,
  readStream: Ops.readStream,
  appendStream: Ops.appendStream,
}

module Decision = {
  type state = DcbFixtures.TestCommandSpec.state
  let initialState = DcbFixtures.TestCommandSpec.initialState
  let evolve = DcbFixtures.TestCommandSpec.evolve
  let decide = DcbFixtures.TestCommandSpec.decide
  let moduleUrl = DcbFixtures.TestCommandSpec.moduleUrl
}
module Handler = StateChangeSlice_Callback.Make(DcbFixtures.TestCommandSpec, Decision)

let send = async command =>
  await Handler.handleCommands(
    log,
    Stream.fromIterable([
      (
        {
          command: {
            id: Reventless.Id.String.makeFromString("cmd-1"),
            meta: DcbFixtures.testMeta,
            command,
          },
          reference: "r1",
        }: CommandTopic.topicItem<
          Message.command'<Reventless.Id.String.t, DcbFixtures.TestCommandSpec.command>,
        >
      ),
    ]),
  )->Effect.runPromise

// `ItemCreated` as an older shape stored it: `title` where the type now says `name`.
let storeOldItemCreated = async () => {
  let _ = await mock.operations.append([
    {
      eventType: "ItemCreated",
      data: `{"itemId":"item-1","title":"Lamp"}`->JSON.parseOrThrow,
      tags: [{key: "itemId", value: "item-1"}],
      meta: DcbFixtures.testMeta,
    },
  ])
}

describe("a stored event a slice consumes but cannot read", () => {
  beforeEach(() => {
    mock.reset()
    Handler.resetCache()
  })

  testPromise("stops the decision, and nothing is appended", async () => {
    await storeOldItemCreated()
    // Read as absent, the item would not exist and `CreateItem` would be accepted.
    let results = await send(CreateItem({itemId: "item-1", name: "Lamp"}))
    expect(results->Array.every(Result.isError))->toBe(true)
    expect(mock.getEvents()->Array.length)->toBe(1)
  })

  testPromise(
    "refuses with the cause VERSION when a stored event is newer than the code",
    async () => {
      let _ = await mock.operations.append([
        {
          eventType: "ItemCreated",
          data: `{"itemId":"item-1","name":"Lamp"}`->JSON.parseOrThrow,
          tags: [{key: "itemId", value: "item-1"}],
          meta: {...DcbFixtures.testMeta, schemaVersion: 2},
        },
      ])
      let heard = []
      let stop = CommandTopic_Helpers.registerCommandOutcome(r => heard->Array.push(r))
      let results = await send(CreateItem({itemId: "item-1", name: "Lamp"}))
      stop()
      expect(results->Array.every(Result.isError))->toBe(true)
      expect(
        heard->Array.map(
          r =>
            switch r.outcome {
            | OutcomeRejected({cause}) => cause == VersionMismatch
            | _ => false
            },
        ),
      )->toEqual([true])
      expect(mock.getEvents()->Array.length)->toBe(1)
    },
  )
})
