// Two plugins, each with an automation of one name, on one local platform: each keeps its own
// place in the sweep and its own schedules, and neither replaces the other's.

open JestGlobals
open AutomationScheduleFixtures

let key = Reventless.Clock.defaultKey
let slice = DemandReportSpec.name

/** The plugins whose slice sent a command, in order. */
let sent: ref<array<string>> = ref([])
let failPublish = ref(false)

let start = async plugin => {
  module Maker = AutomationSlice_Builder.Make(Bus)
  module Slice = Maker.Make(DemandReportSpec, DemandReportAutomation)
  let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async _ =>
    if failPublish.contents {
      JsError.throwWithMessage("command topic unavailable")
    } else {
      sent := sent.contents->Array.concat([plugin])
    }
  let component = ReventlessCore.ResourceAttribution.within({platform: "local", plugin}, () =>
    Slice.make(
      ~allEventTopics=Dict.make(),
      ~publishJsons=publishJsons->Pulumi.Output.make,
      ~context={...context(slice), pluginName: plugin},
    )
  )
  let _ = await component->ReventlessCore.Component.operations->TestRunner.resolve
}

let settle = async () =>
  for _ in 1 to 5 {
    await Promise.make((resolve, _) => {
      let _ = setTimeout(() => resolve(), 0)
    })
  }

describe("two plugins with an automation of one name", () => {
  let _ = beforeAllAsync(async () => {
    await start("Sales")
    await start("Support")
    await settle()
  })
  let _ = beforeEach(() => {
    sent := []
    failPublish := false
  })
  let _ = afterAll(() => {
    TestRunner.resetAutomationSchedules()
    TestRunner.resetAutomationSweep()
  })

  testSync("lists the schedule of each", () =>
    expect(
      LocalAutomationSchedules.list()
      ->Array.map(s => (s.plugin->Option.getOr(""), s.slice, s.key))
      ->Array.toSorted(((a, _, _), (b, _, _)) => String.compare(a, b)),
    )->toEqual([("Sales", slice, key), ("Support", slice, key)])
  )

  testPromise("fires the named plugin's, and asks which when none is named", async () => {
    let unnamed = await LocalAutomationSchedules.fireNow(~slice, ~key)
    let unknown = await LocalAutomationSchedules.fireNow(~plugin="Billing", ~slice, ~key)
    let fired = await LocalAutomationSchedules.fireNow(~plugin="Sales", ~slice, ~key)
    await settle()
    expect((unnamed, unknown->Result.isError, fired->Result.isOk, sent.contents))->toEqual((
      Error(`several plugins have a slice ${slice}: say which plugin`),
      true,
      true,
      ["Sales"],
    ))
  })

  testPromise("sweeps both, so a failed command of either is sent again", async () => {
    failPublish := true
    // A minute of its own, so each makes an item the test above did not.
    let now = Date.now() +. 3_600_000.
    let _ = await LocalAutomationSchedules.fireNow(~plugin="Sales", ~slice, ~key, ~now)
    let _ = await LocalAutomationSchedules.fireNow(~plugin="Support", ~slice, ~key, ~now)
    await settle()
    expect(sent.contents)->toEqual([])

    failPublish := false
    await LocalAutomationSweep.sweepOnce()
    expect(sent.contents->Array.toSorted(String.compare))->toEqual(["Sales", "Support"])
  })
})
