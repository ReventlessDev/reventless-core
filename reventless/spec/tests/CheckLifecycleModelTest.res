open JestGlobals

// The verdict logic of the lifecycle check, reachable at all only because the
// module no longer calls `main` at the top level — `run-check-lifecycle.mjs`
// does. While the call was there, importing this ran the whole check and then
// exited the process, so the pure functions below could not be reached.
//
// What these pin is the distinction the check turns on: a command that is
// *refused* somewhere against one that is *accepted and silent* there. Both
// produce no event, and only the first says anything about which states a
// command is legal in.

module Check = CheckLifecycleModel
module StepKind = SidecarStepKind

let observation = (~command, ~from, ~outcome, ~to_="") => {
  Check.title: `${command} from ${from}`,
  command,
  from,
  outcome,
  to: to_ == "" ? from : to_,
  rowHistory: from == Check.noRow ? 0 : 1,
}

let derive = observations =>
  Check.deriveCommands(~component="Customer", ~observations, ~labelled=true)
  ->Array.get(0)
  ->Option.getOrThrow

describe("deriveCommands separates a refusal from an accepted no-op", () => {
  // The shape that prompted this: a verdict reported by another slice. It takes
  // effect from Active, is deliberately swallowed after deactivation so the
  // reporting slice does not retry forever, and is refused only where there is
  // no row at all.
  let verdict = derive([
    observation(~command="MarkEmailVerified", ~from="Active", ~outcome=Check.Emitted),
    observation(~command="MarkEmailVerified", ~from="Active", ~outcome=Check.NoChange),
    observation(~command="MarkEmailVerified", ~from="Deactivated", ~outcome=Check.NoChange),
  ])

  testSync("a state it takes effect from is in the from-set", () =>
    expect(verdict.allowedStates)->toEqual(["Active"])
  )

  testSync("both silent states are inert", () =>
    expect(verdict.inertStates)->toEqual(["Active", "Deactivated"])
  )

  // The whole point: silence is not refusal. `Ok([])` for a command that would
  // change nothing is this codebase's idempotency convention, required because
  // commands arrive at least once.
  testSync("but neither is refused", () => expect(verdict.refusedStates)->toEqual([]))

  testSync("a genuine refusal is recorded as one", () => {
    let guarded = derive([
      observation(
        ~command="Deactivate",
        ~from="Active",
        ~outcome=Check.Emitted,
        ~to_="Deactivated",
      ),
      observation(~command="Deactivate", ~from="Deactivated", ~outcome=Check.Rejected),
    ])
    expect((guarded.inertStates, guarded.refusedStates))->toEqual((
      ["Deactivated"],
      ["Deactivated"],
    ))
  })
})

// `Unrestricted` claims the command is never *refused*. It does not claim the
// command always emits, so a state where it is accepted and silent agrees with
// it. Reading `inertStates` here marked every idempotent legal-everywhere
// command contradicted — the opposite of what its corpus showed.
describe("an Unrestricted claim is refuted by a refusal, not by silence", () => {
  let verdictsFor = (~observations, ~allowedStatesSource) => {
    let findings = []
    Check.compare(
      ~plugin="ordering",
      ~writable={
        Check.name: "Customer",
        linkedViews: ["Customers"],
        commands: [
          {
            Check.command: "MarkEmailVerified",
            level: Instance,
            ?allowedStatesSource,
          },
        ],
      },
      ~derived=derive(observations),
      ~findings,
    )
    findings->Array.filter(f => f.Check.severity == Check.Contradicted)
  }

  let silentSomewhere = [
    observation(~command="MarkEmailVerified", ~from="Active", ~outcome=Check.Emitted),
    observation(~command="MarkEmailVerified", ~from="Deactivated", ~outcome=Check.NoChange),
  ]

  testSync("a swallowed command in a state it declares legal is not a contradiction", () =>
    expect(
      verdictsFor(~observations=silentSomewhere, ~allowedStatesSource=Some("unrestricted")),
    )->toEqual([])
  )

  testSync("a refusal in a state it declares legal is", () => {
    let found = verdictsFor(
      ~observations=[
        observation(~command="MarkEmailVerified", ~from="Active", ~outcome=Check.Emitted),
        observation(~command="MarkEmailVerified", ~from="Deactivated", ~outcome=Check.Rejected),
      ],
      ~allowedStatesSource=Some("unrestricted"),
    )
    expect(found->Array.map(f => f.Check.states))->toEqual([["Deactivated"]])
  })

  // The claim the other branch makes is stronger — a named from-set says the
  // command takes effect from those states — so inertness still refutes it
  // there. Guarded so the narrower reading does not leak across.
  testSync("a command that declares no source at all reports nothing here", () =>
    expect(verdictsFor(~observations=silentSomewhere, ~allowedStatesSource=None))->toEqual([])
  )
})

// Which command yields which event or error. An outcome is the whole `then`, so
// two events emitted together are one outcome rather than two alternatives; and
// an empty `then` is not evidence of anything, since the PPX writes the same
// `then: []` for `thenNoEvent` as for a step it could not read.
describe("commandOutcomes reads each command's outcomes off its scenarios", () => {
  let el = (name): Check.element => {name, values: []}
  let scenario = (
    ~title,
    ~whenKind=StepKind.Command,
    ~when_,
    ~thenKind=?,
    ~then_=[],
  ): Check.scenario => {
    title,
    given: [],
    whenKind,
    whenElements: when_->Array.map(el),
    ?thenKind,
    thenElements: then_->Array.map(el),
    thenValues: [],
  }
  let corpus = (~component, scenarios): Check.corpus => {
    component,
    path: `tests/${component}/Aggregate/${component}_GWT.gwt.json`,
    scenarios,
  }

  let found = Check.commandOutcomes(
    ~plugin="shop/ordering",
    ~corpora=[
      corpus(
        ~component="Order",
        [
          scenario(
            ~title="placing",
            ~when_=["Place"],
            ~thenKind=StepKind.Event,
            ~then_=["OrderPlaced"],
          ),
          scenario(
            ~title="placing twice",
            ~when_=["Place"],
            ~thenKind=StepKind.Error,
            ~then_=["OrderAlreadyPlaced"],
          ),
          scenario(
            ~title="placing again",
            ~when_=["Place"],
            ~thenKind=StepKind.Event,
            ~then_=["OrderPlaced"],
          ),
          scenario(
            ~title="shipping",
            ~when_=["Ship"],
            ~thenKind=StepKind.Event,
            ~then_=["OrderShipped", "InvoiceIssued"],
          ),
          scenario(~title="shipping a shipped order", ~when_=["Ship"], ~thenKind=StepKind.NoEvent),
          scenario(~title="cancelling, unreadably", ~when_=["Cancel"]),
          scenario(
            ~title="an opaque when",
            ~when_=[],
            ~thenKind=StepKind.Event,
            ~then_=["OrderPlaced"],
          ),
        ],
      ),
      corpus(
        ~component="Customer",
        [
          scenario(
            ~title="registering",
            ~when_=["Register"],
            ~thenKind=StepKind.Event,
            ~then_=["Registered"],
          ),
        ],
      ),
      corpus(
        ~component="Orders",
        [
          scenario(
            ~title="a placed order is listed",
            ~whenKind=StepKind.Event,
            ~when_=["OrderPlaced"],
            ~thenKind=StepKind.State,
          ),
        ],
      ),
    ],
  )

  let entry = command =>
    found->Array.find(e => e.Check.command == command)->Option.map(e => e.outcomes)

  testSync("entries are sorted by component, then command, and say something", () =>
    expect(found->Array.map(e => (e.Check.plugin, e.component, e.command)))->toEqual([
      ("shop/ordering", "Customer", "Register"),
      ("shop/ordering", "Order", "Place"),
      ("shop/ordering", "Order", "Ship"),
    ])
  )

  testSync("a single event, and an error, in order of first appearance", () =>
    expect(entry("Place"))->toEqual(
      Some([
        {
          Check.kind: Check.EventOutcome,
          names: ["OrderPlaced"],
          scenarios: ["placing", "placing again"],
        },
        {kind: Check.ErrorOutcome, names: ["OrderAlreadyPlaced"], scenarios: ["placing twice"]},
      ]),
    )
  )

  testSync("events emitted together are one outcome, and noEvent is its own", () =>
    expect(entry("Ship"))->toEqual(
      Some([
        {
          Check.kind: Check.EventOutcome,
          names: ["OrderShipped", "InvoiceIssued"],
          scenarios: ["shipping"],
        },
        {kind: Check.NoEventOutcome, names: [], scenarios: ["shipping a shipped order"]},
      ]),
    )
  )

  // Only an empty `then`, so there is nothing to say, and no entry says it.
  testSync("an empty then is skipped, and a command left with nothing is omitted", () =>
    expect(entry("Cancel"))->toEqual(None)
  )

  testSync("a read model's event scenarios are not command outcomes", () =>
    expect(found->Array.some(e => e.Check.component == "Orders"))->toEqual(false)
  )

  testSync("the same outcome in two corpora of one component merges, titles deduplicated", () => {
    let twice = Check.commandOutcomes(
      ~plugin="shop/ordering",
      ~corpora=[
        corpus(
          ~component="Customer",
          [
            scenario(
              ~title="registering",
              ~when_=["Register"],
              ~thenKind=StepKind.Event,
              ~then_=["Registered"],
            ),
          ],
        ),
        corpus(
          ~component="Customer",
          [
            scenario(
              ~title="registering",
              ~when_=["Register"],
              ~thenKind=StepKind.Event,
              ~then_=["Registered"],
            ),
            scenario(
              ~title="registering by invitation",
              ~when_=["Register"],
              ~thenKind=StepKind.Event,
              ~then_=["Registered"],
            ),
          ],
        ),
      ],
    )
    expect(twice->Array.map(e => e.Check.outcomes))->toEqual([
      [
        {
          Check.kind: Check.EventOutcome,
          names: ["Registered"],
          scenarios: ["registering", "registering by invitation"],
        },
      ],
    ])
  })
})

// How the check is invoked from outside this file: the editor extension runs
// `check-lifecycle --root <dir> --reuse-sidecars --json`, and CI runs
// `pnpm run check:lifecycle -- --reuse-sidecars`, which reaches here behind the
// `--` pnpm forwards.
describe("CheckLifecycleModel.parseArgs", () => {
  testSync("the editor extension's invocation", () =>
    expect(
      CheckLifecycleModel.parseArgs(["--root", "/app", "--reuse-sidecars", "--json"]),
    )->toEqual(
      Ok({
        CheckLifecycleModel.update: false,
        roots: ["/app"],
        reuseSidecars: true,
        json: true,
      }),
    )
  )

  testSync("CI's invocation, behind the -- pnpm forwards", () =>
    expect(CheckLifecycleModel.parseArgs(["--", "--reuse-sidecars"]))->toEqual(
      Ok({CheckLifecycleModel.update: false, roots: [], reuseSidecars: true, json: false}),
    )
  )

  testSync("no arguments checks every example", () =>
    expect(CheckLifecycleModel.parseArgs([]))->toEqual(
      Ok({CheckLifecycleModel.update: false, roots: [], reuseSidecars: false, json: false}),
    )
  )

  testSync("--update rewrites, and --root may be repeated", () =>
    expect(CheckLifecycleModel.parseArgs(["--update", "--root", "a", "--root", "b"]))->toEqual(
      Ok({CheckLifecycleModel.update: true, roots: ["a", "b"], reuseSidecars: false, json: false}),
    )
  )

  testSync("--root with no directory after it is refused", () =>
    expect(CheckLifecycleModel.parseArgs(["--root", "--json"])->Result.isError)->toBe(true)
  )
})

// An app laid out as one package per plugin has no root `build`, and the harvest
// has to say what works there instead of ending on `Command failed`.
describe("CheckLifecycleModel.emitSidecars", () => {
  let appWith = (pkg: string) => {
    let dir = NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "check-lifecycle-"]))
    NodeFs.writeFileSync(NodePath.join([dir, "package.json"]), pkg)
    dir
  }
  let remove = dir => NodeFs.rmSync(dir, {recursive: true, force: true})

  testSync("a root with no build script stops and names --reuse-sidecars", () => {
    let dir = appWith(`{"name": "app", "scripts": {"test": "jest"}}`)
    let result = Check.emitSidecars(~pluginDirs=[], ~dir)
    remove(dir)
    expect(result)->toEqual(
      Error(
        `${dir} has no "build" script, so there is no build to run with REVENTLESS_EMIT_SIDECAR=1. ${Check.reuseAdvice}`,
      ),
    )
  })

  testSync("a failing build says the same, with the build's last lines after it", () => {
    let dir = appWith(`{"name": "app", "scripts": {"build": "echo tsc: 2 errors >&2 && exit 3"}}`)
    let result = Check.emitSidecars(~pluginDirs=[], ~dir)
    remove(dir)
    switch result {
    | Error(msg) =>
      expect(msg->String.startsWith(`The build at ${dir} failed. ${Check.reuseAdvice}`))->toBe(true)
      expect(msg->String.includes("tsc: 2 errors"))->toBe(true)
    | Ok() => JsError.throwWithMessage("expected the build to fail")
    }
  })

  testSync("a package.json that is not JSON has no build script", () => {
    let dir = appWith("not json")
    let found = Check.hasBuildScript(~dir)
    remove(dir)
    expect(found)->toBe(false)
  })
})

// A view with no lifecycle field labels nothing, but a scenario that starts from
// no event about the row still says the command creates one.
describe("a view with no lifecycle field still places a creating command", () => {
  let driverId = JSON.Encode.string("d1")
  let scenario = (~given) => {
    Check.title: "enrol a driver",
    given,
    whenKind: StepKind.Command,
    whenElements: [{Check.name: "EnrolDriver", values: [("driverId", driverId)]}],
    thenKind: StepKind.Event,
    thenElements: [{Check.name: "DriverEnrolled", values: [("driverId", driverId)]}],
    thenValues: [],
  }
  let levelOf = scenarios =>
    Check.observe(~scenarios, ~map=Dict.make(), ~idFieldFor=_ => Some("driverId"))
    ->(observations => Check.deriveCommands(~component="Drivers", ~observations, ~labelled=false))
    ->Array.get(0)
    ->Option.map(d => d.level)

  testSync("EnrolDriver from an empty history is Collection-level", () =>
    expect(levelOf([scenario(~given=[])]))->toEqual(Some(Some(Reventless.Plugin.Collection)))
  )

  testSync("another driver's events are not this row's history", () =>
    expect(
      levelOf([
        scenario(
          ~given=[{Check.name: "DriverEnrolled", values: [("driverId", JSON.Encode.string("d2"))]}],
        ),
      ]),
    )->toEqual(Some(Some(Reventless.Plugin.Collection)))
  )

  testSync("a success after events about the row says nothing", () =>
    expect(
      levelOf([
        scenario(~given=[]),
        scenario(~given=[{Check.name: "DriverEnrolled", values: [("driverId", driverId)]}]),
      ]),
    )->toEqual(Some(None))
  )
})

// A step the sidecar could not read arrives as `Opaque`, `of` the kind it stands
// in for. The shape a `let added = Added(...)` binding leaves behind.
describe("a step the sidecar could not read", () => {
  let step = (kind: StepKind.t, element) =>
    JSON.Encode.object(
      Dict.fromArray([
        ("kind", JSON.Encode.string(StepKind.toString(kind))),
        ("element", JSON.Encode.string(element)),
        ("values", JSON.Encode.array([])),
      ]),
    )
  let opaque = (~of_: StepKind.t, element) =>
    JSON.Encode.object(
      Dict.fromArray([
        ("kind", JSON.Encode.string(StepKind.toString(Opaque))),
        ("of", JSON.Encode.string(StepKind.toString(of_))),
        ("element", JSON.Encode.string(element)),
        ("values", JSON.Encode.array([])),
      ]),
    )
  let scenario = (~given, ~when_, ~then_) =>
    JSON.Encode.object(
      Dict.fromArray([
        ("title", JSON.Encode.string("t")),
        ("given", JSON.Encode.array(given)),
        ("when", JSON.Encode.array(when_)),
        ("then", JSON.Encode.array(then_)),
      ]),
    )
    ->Check.scenarioOf
    ->Option.getOrThrow
  let levels = scenarios =>
    Check.observe(~scenarios, ~map=Dict.make(), ~idFieldFor=_ => None)
    ->(observations => Check.deriveCommands(~component="Product", ~observations, ~labelled=false))
    ->Array.map(d => (d.command, d.level))

  // A command refused because the caller does not own the row was refused for
  // who asked, not for the state the row is in. Read as "accepted, changed
  // nothing", it would contradict every from-set the command declares.
  testSync("an ownership refusal is no evidence about the lifecycle", () =>
    expect(
      Check.observe(
        ~scenarios=[
          scenario(
            ~given=[step(StepKind.Event, "OrderPlaced")],
            ~when_=[step(StepKind.Command, "CancelOrder")],
            ~then_=[step(StepKind.Forbidden, "")],
          ),
        ],
        ~map=Dict.make(),
        ~idFieldFor=_ => None,
      )->Array.length,
    )->toBe(0)
  )

  testSync("an unread history is not an empty one", () =>
    expect(
      levels([
        scenario(
          ~given=[opaque(~of_=StepKind.Event, "added")],
          ~when_=[step(StepKind.Command, "UpdateName")],
          ~then_=[step(StepKind.Event, "NameUpdated")],
        ),
      ]),
    )->toEqual([])
  )

  testSync("an unread then still says what kind it asserts", () => {
    let s = scenario(
      ~given=[],
      ~when_=[step(StepKind.Command, "Add")],
      ~then_=[opaque(~of_=StepKind.Event, "added")],
    )
    expect(s.thenKind)->toEqual(Some(StepKind.Event))
    expect(levels([s]))->toEqual([("Add", Some(Reventless.Plugin.Collection))])
  })

  // An automation or translation scenario: its `when` names no element and is
  // still a step the walk knows; it is no command outcome either.
  testSync("a process when is readable, and no command outcome", () => {
    let s = scenario(
      ~given=[],
      ~when_=[step(StepKind.Process, "")],
      ~then_=[step(StepKind.Command, "ShipOrder")],
    )
    expect((
      Check.isUnreadable(s),
      Check.commandOutcomes(
        ~plugin="p",
        ~corpora=[{component: "C", path: "", scenarios: [s]}],
      )->Array.length,
    ))->toEqual((false, 0))
  })

  testSync("an opaque when, or none, is unreadable", () =>
    expect([
      scenario(
        ~given=[],
        ~when_=[opaque(~of_=StepKind.Command, "renamed")],
        ~then_=[],
      )->Check.isUnreadable,
      scenario(~given=[], ~when_=[], ~then_=[])->Check.isUnreadable,
    ])->toEqual([true, true])
  )

  testSync("an unread when names no command", () =>
    expect(
      levels([
        scenario(
          ~given=[],
          ~when_=[opaque(~of_=StepKind.Command, "renamed")],
          ~then_=[step(StepKind.Event, "X")],
        ),
      ]),
    )->toEqual([])
  )
})

describe("a recorded scenario sidecar", () => {
  // What `ScenarioRecorder` writes for a suite whose source names nothing: the spec's name as the
  // stem, so its scenarios count for that component like the component's own.
  testSync("is read as its spec's component, with its command and outcome", () => {
    let dir = NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "recorded-sidecar-"]))
    let path = NodePath.join([dir, "NotificationConformance_GWT.gwt.json"])
    NodeFs.writeFileSync(
      path,
      `{"stem":"NotificationPreferences","recorded":true,"scenarios":[{"title":"undeliverable","given":[],"when":[{"kind":"Command","element":"RequestNotification","values":[]}],"then":[{"kind":"Event","element":"NotificationUndeliverable","values":[]}]}]}`,
    )
    let corpus = Check.readCorpus(path)
    expect(
      corpus->Option.map(
        c => (
          c.component,
          c.scenarios->Array.map(
            s => (
              s.whenElements->Array.map(e => e.name),
              s.thenKind,
              s.thenElements->Array.map(e => e.name),
            ),
          ),
        ),
      ),
    )->toEqual(
      Some((
        "NotificationPreferences",
        [(["RequestNotification"], Some(StepKind.Event), ["NotificationUndeliverable"])],
      )),
    )
  })

  // A project on an older PPX writes the lower-case words. They are kept as words
  // this build does not know, and the plugin is reported unread with the reason.
  testSync("an older PPX's words are named, and say which package to update", () => {
    let dir = NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "older-sidecar-"]))
    let path = NodePath.join([dir, "PlaceOrder_GWT.gwt.json"])
    NodeFs.writeFileSync(
      path,
      `{"stem":"PlaceOrder_GWT","scenarios":[{"title":"placing","given":[],"when":[{"kind":"command","element":"PlaceOrder","values":[]}],"then":[{"kind":"event","element":"OrderPlaced","values":[]}]}]}`,
    )
    let corpus = Check.readCorpus(path)->Option.getOrThrow
    expect(corpus.unknownKinds)->toEqual(Some(["command", "event"]))
    expect(
      Check.releaseMismatch([corpus])->Option.map(
        msg =>
          msg->String.startsWith("PlaceOrder_GWT.gwt.json: ") &&
            msg->String.includes("older reventless-ppx"),
      ),
    )->toEqual(Some(true))
  })
})

describe("a package's suite and the corpora a plugin reads", () => {
  let corpus = (~component, ~recorded=?, ~scenarios=[], path): Check.corpus => {
    component,
    path,
    scenarios,
    ?recorded,
  }
  let step = (~opaque=false, ~values=[], name): Check.element =>
    opaque ? {name, values, opaque: true} : {name, values}
  let scenario = (~when_, ~then_, title): Check.scenario => {
    title,
    given: [],
    whenElements: [when_],
    thenElements: [then_],
    thenValues: [],
  }
  let packaged = (~scenarios) =>
    corpus(
      ~component="Registrations",
      ~scenarios,
      "conformance/Registrations_Conformance_GWT.gwt.json",
    )
  let recording = (~scenarios) =>
    corpus(
      ~component="Registrations",
      ~recorded=true,
      ~scenarios,
      "tests/Registration_Conformance_GWT.gwt.json",
    )
  let titlesByPath = corpora =>
    corpora->Array.map((c: Check.corpus) => (c.path, c.scenarios->Array.map(s => s.title)))

  testSync("a recording that says only what the PPX wrote is dropped", () =>
    expect(
      Check.withoutRecordedTwice([
        packaged(~scenarios=[scenario(~when_=step("Register"), ~then_=step("Requested"), "asks")]),
        recording(~scenarios=[scenario(~when_=step("Register"), ~then_=step("Requested"), "asks")]),
      ])->titlesByPath,
    )->toEqual([("conformance/Registrations_Conformance_GWT.gwt.json", ["asks"])])
  )

  testSync("a scenario the PPX read as opaque is taken from the recording", () => {
    let kept = Check.withoutRecordedTwice([
      packaged(
        ~scenarios=[
          scenario(
            ~when_=step(~opaque=true, "register(~role=unknownRole(App.table))"),
            ~then_=step("NoEvent"),
            "a role nobody knows records nothing",
          ),
          scenario(
            ~when_=step(~values=[("email", JSON.Encode.string("a@b"))], "Register"),
            ~then_=step("Requested"),
            "asks",
          ),
        ],
      ),
      recording(
        ~scenarios=[
          scenario(
            ~when_=step("Register"),
            ~then_=step("NoEvent"),
            "a role nobody knows records nothing",
          ),
          scenario(~when_=step("Register"), ~then_=step("Requested"), "asks"),
        ],
      ),
    ])
    expect(kept->Array.length)->toBe(1)
    let scenarios = (kept->Array.getUnsafe(0)).scenarios
    // The opaque one comes from the recording; the readable one keeps the PPX's values.
    expect(scenarios->Array.map(s => (s.whenElements->Array.getUnsafe(0)).name))->toEqual([
      "Register",
      "Register",
    ])
    let readable = (scenarios->Array.getUnsafe(1)).whenElements->Array.getUnsafe(0)
    expect(readable.values)->toEqual([("email", JSON.Encode.string("a@b"))])
  })

  testSync("a scenario only the recording says is kept in it", () =>
    expect(
      Check.withoutRecordedTwice([
        packaged(~scenarios=[scenario(~when_=step("Register"), ~then_=step("Requested"), "asks")]),
        recording(
          ~scenarios=[
            scenario(~when_=step("Register"), ~then_=step("Requested"), "asks"),
            scenario(~when_=step("Withdraw"), ~then_=step("Withdrawn"), "the app's own"),
          ],
        ),
      ])->titlesByPath,
    )->toEqual([
      ("conformance/Registrations_Conformance_GWT.gwt.json", ["asks"]),
      ("tests/Registration_Conformance_GWT.gwt.json", ["the app's own"]),
    ])
  )

  testSync("a recording with nothing else saying it is kept", () =>
    expect(
      Check.withoutRecordedTwice([
        corpus(
          ~component="Customer",
          ~recorded=true,
          ~scenarios=[scenario(~when_=step("Register"), ~then_=step("Registered"), "registers")],
          "tests/Conformance_GWT.gwt.json",
        ),
      ])->Array.length,
    )->toBe(1)
  )

  testSync("a plugin that lists no package reads its own tests only", () =>
    expect(Check.corpusDirs(~pluginDir="/nowhere/plugin"))->toEqual(["/nowhere/plugin/tests"])
  )
})
