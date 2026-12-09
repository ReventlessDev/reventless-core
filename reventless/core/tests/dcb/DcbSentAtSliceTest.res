// A command that keeps when it was sent: the events it produces record that moment as
// `meta.time`, so the moment its decision read and the moment its events say are one.

open JestGlobals

module ConsentSpec = {
  let name = "TestConsents"
  module Id = Reventless.Id.String
  let moduleUrl = "test:DcbSentAtSliceTest"

  @schema
  type event =
    ConsentGiven({memberId: @s.matches(Reventless.DcbTag.string) string, givenAt: string})

  @schema
  type consumedEvent = ConsentGiven({memberId: @s.matches(Reventless.DcbTag.string) string})

  @schema
  type command =
    | Give({
        memberId: @s.matches(Reventless.DcbTag.string) string,
        givenAt?: @s.matches(Reventless.RequestOrigin.sentAt) Reventless.DateTime.t,
      })
    | // The control: a command that keeps no moment.
    Record({
        memberId: @s.matches(Reventless.DcbTag.string) string,
      })

  @schema
  type error = Never

  type state = unit
  let initialState = ()
  let evolve = (state, _) => state
  let decide = (_, command): result<array<event>, error> =>
    switch command {
    | Give({memberId, ?givenAt}) =>
      Ok([ConsentGiven({memberId, givenAt: givenAt->Option.getOr("")})])
    | Record({memberId}) => Ok([ConsentGiven({memberId, givenAt: ""})])
    }
}

module Decision = {
  type state = ConsentSpec.state
  let initialState = ConsentSpec.initialState
  let evolve = ConsentSpec.evolve
  let decide = ConsentSpec.decide
  let moduleUrl = ConsentSpec.moduleUrl
}
module Handler = StateChangeSlice_Callback.Make(ConsentSpec, Decision)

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

let send = async (reference, command) =>
  await Handler.handleCommands(
    log,
    Stream.fromIterable([
      (
        {
          command: {
            id: Reventless.Id.String.makeFromString("cmd-" ++ reference),
            meta: DcbFixtures.testMeta,
            command,
          },
          reference,
        }: CommandTopic.topicItem<Message.command'<Reventless.Id.String.t, ConsentSpec.command>>
      ),
    ]),
  )->Effect.runPromise

let sent = "2026-12-02T15:00:00.000Z"

describe("a command that keeps when it was sent", () => {
  beforeEach(() => {
    mock.reset()
    Handler.resetCache()
  })

  testPromise("gives its events that moment as meta.time", async () => {
    let _ = await send("r1", Give({memberId: "m-1", givenAt: sent}))
    expect(mock.getEvents()->Array.map(e => e.meta.time))->toEqual([sent])
  })

  testPromise("a command without one leaves its events' time as it was", async () => {
    let _ = await send("r1", Record({memberId: "m-2"}))
    expect(mock.getEvents()->Array.map(e => e.meta.time == sent))->toEqual([false])
  })
})

// A command a translation or an automation sends never passes the mutation's command path,
// which stamps the moment. A decision whose moment is required refused every such command; it
// takes the moment its meta was made at, and keeps one that was given.
module Required = {
  @schema
  type command =
    | Start({
        sessionId: string,
        startedAt: @s.matches(Reventless.RequestOrigin.sentAt) Reventless.DateTime.t,
      })
}

let envelope = (command: JSON.t) =>
  JSON.Encode.object(
    Dict.fromArray([
      ("id", JSON.Encode.string("cmd-1")),
      (
        "meta",
        JSON.Encode.object(
          Dict.fromArray([
            ("service", JSON.Encode.string("Start")),
            ("time", JSON.Encode.string(sent)),
            ("msgId", JSON.Encode.string("m-1")),
            ("correlationId", JSON.Encode.string("m-1")),
          ]),
        ),
      ),
      ("command", command),
    ]),
  )

let startedAt = (json: JSON.t) =>
  switch json->Message.decodeCommand'(Reventless.Id.String.schema, Required.commandSchema) {
  | {command: Start({startedAt})} => (startedAt: Reventless.DateTime.t :> string)
  }

describe("a command sent without its moment", () => {
  testSync("takes the moment its meta was made at", () => {
    expect(
      envelope(
        JSON.Encode.object(
          Dict.fromArray([
            ("TAG", JSON.Encode.string("Start")),
            ("sessionId", JSON.Encode.string("s-1")),
          ]),
        ),
      )->startedAt,
    )->toEqual(sent)
  })

  testSync("keeps a moment it was given", () => {
    let given = "2026-12-01T15:10:00.000Z"
    expect(
      envelope(
        JSON.Encode.object(
          Dict.fromArray([
            ("TAG", JSON.Encode.string("Start")),
            ("sessionId", JSON.Encode.string("s-1")),
            ("startedAt", JSON.Encode.string(given)),
          ]),
        ),
      )->startedAt,
    )->toEqual(given)
  })
})
