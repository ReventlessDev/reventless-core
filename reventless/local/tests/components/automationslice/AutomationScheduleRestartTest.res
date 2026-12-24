// A restart of the local platform: the times events set for an automation are read
// back from the store, and its timers start again. Each platform here is the same
// slice made anew, with nothing in memory, over one SQLite database.

open JestGlobals

module Preferences = AutomationRescheduleFixtures

let at18 = Reventless.Schedule.Calendar({calendar: Daily({hour: 18, minute: 0})})

let topicOf = (name, resource): ReventlessCore.EventTopic.allOutputs =>
  Dict.fromArray([(name, {ReventlessInfra.EventTopic.resources: [resource]})])

let contextOf = (sliceName): Reventless.AutomationSlice.context => {
  environment: "local",
  platformName: "local",
  pluginName: "TestPlugin",
  sliceName,
}

let settle = async () =>
  for _ in 1 to 5 {
    await Promise.make((resolve, _) => {
      let _ = setTimeout(() => resolve(), 0)
    })
  }

type digests = {
  choose: (Preferences.PreferencesSource.event, ~recipientId: string) => promise<unit>,
  timers: unit => promise<array<string>>,
}

/** A platform holding the digest slice, started on the database in use. */
let startDigests = async (): digests => {
  LocalAutomationSchedules.reset()
  module Bus = LocalBus.Make()
  module Maker = AutomationSlice_Builder.Make(Bus)
  module Slice = Maker.Make(Preferences.DigestSpec, Preferences.DigestAutomation)
  let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async _ => ()
  let slice = Slice.make(
    ~allEventTopics=topicOf(Preferences.PreferencesSource.name, Preferences.preferencesResource),
    ~publishJsons=publishJsons->Pulumi.Output.make,
    ~context=contextOf(Slice.Spec.name),
  )
  let _ = await slice->ReventlessCore.Component.operations->TestRunner.resolve
  await settle()
  {
    choose: async (event, ~recipientId) => {
      let (meta, json) = Preferences.eventJson(event, ~recipientId)
      await Bus.publishEvent(Preferences.PreferencesSource.name, "test", meta, json)
      await settle()
    },
    timers: async () =>
      (await LocalAutomationSchedules.platformFor(~slice=Slice.Spec.name).names())->Array.toSorted(
        String.compare,
      ),
  }
}

describe("an automation's schedules after the local platform restarts", () => {
  let _ = beforeAll(() =>
    BackendState.setSqlite(~db=SqliteDriver.openDb(~path=":memory:"), ~path=":memory:")
  )
  let _ = afterAll(() => {
    LocalAutomationSchedules.reset()
    TestRunner.resetAutomationSweep()
    BackendState.setMemory()
  })

  testPromise("puts back the times events set, and can still clear them", async () => {
    let before = await startDigests()
    await before.choose(DigestTimeChosen({recipientId: "r1", time: at18}), ~recipientId="r1")
    await before.choose(DigestTimeChosen({recipientId: "r2", time: at18}), ~recipientId="r2")

    let after = await startDigests()
    expect(await after.timers())->toEqual(["r1", "r2"])

    await after.choose(Unsubscribed({recipientId: "r1"}), ~recipientId="r1")
    let third = await startDigests()
    expect(await third.timers())->toEqual(["r2"])
  })
})
