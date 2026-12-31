// The DCB command Lambda refuses a command of an older shape, as the local slices do:
// nothing is invented for a missing field, a field it does not know is not dropped,
// and nothing is appended.

open JestGlobals

@module("./DcbUnfitCommandStub.mjs")
external sliceHandler: ReventlessInfra.DcbEventLog.operations => ReventlessCore.CommandTopic_Helpers.jsonCommandsHandler =
  "sliceHandler"

let appended: ref<array<ReventlessInfra.DcbEventLog.rawEvent>> = ref([])

let eventLog: ReventlessInfra.DcbEventLog.operations = {
  read: async (~query as _, ~after as _=?) => {events: []},
  append: async (events, ~condition as _=?) => {
    appended := appended.contents->Array.concat(events)
    Ok("1")
  },
  readStream: (~query as _, ~after as _=?, ~strongConsistency as _=?) => Stream.empty,
  appendStream: (_, ~condition as _=?) => Effect.succeed(Ok("1")),
}

let item = (command): ReventlessCore.CommandTopic_Helpers.topicItem<JSON.t> => {
  reference: "ref-1",
  command: JSON.Object(
    dict{
      "id": JSON.String("item-1"),
      "meta": JSON.Object(
        dict{
          "service": JSON.String("UnfitCommandTest"),
          "time": JSON.String("2026-12-31T00:00:00Z"),
          "msgId": JSON.String("m-1"),
          "correlationId": JSON.String("m-1"),
        },
      ),
      "command": command->JSON.parseOrThrow,
    },
  ),
}

let run = async command => {
  appended := []
  await sliceHandler(eventLog)(Stream.fromIterable([item(command)]))->Effect.runPromise
}

describe("the DCB command Lambda's slice handler", () => {
  testPromise("accepts a command that fits", async () => {
    let results = await run(`{"TAG":"AddItem","itemId":"item-1","name":"Lamp"}`)
    expect(results)->toEqual([Ok("ref-1")])
    expect(appended.contents->Array.length)->toBe(1)
  })

  testPromise("refuses one without a required field, and appends nothing", async () => {
    let results = await run(`{"TAG":"AddItem","itemId":"item-1"}`)
    expect(results)->toEqual([Error("ref-1")])
    expect(appended.contents)->toEqual([])
  })

  testPromise("refuses one with a field it does not know, and appends nothing", async () => {
    let results = await run(`{"TAG":"AddItem","itemId":"item-1","name":"Lamp","label":"Lamp"}`)
    expect(results)->toEqual([Error("ref-1")])
    expect(appended.contents)->toEqual([])
  })
})
