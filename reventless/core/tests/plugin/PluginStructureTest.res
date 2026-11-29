// Phase 2 validation: Plugin_Structure.make populates all graph fields correctly.
// Uses simplified test specs (PsPlaceOrder, PsShipOrder, PsOrdersView, PsAvailableProductsView)
// and calls Plugin_Structure.make directly — no Platform needed.

open JestGlobals

// Stub T modules — Plugin_Structure.make only reads `Spec` fields; `make` is never called.
type scsComponent = Component.t<
  ReventlessInfra.StateChangeSlice.t,
  ReventlessInfra.StateChangeSlice.outputs,
  ReventlessInfra.StateChangeSlice.operations,
>
type svsComponent = Component.t<
  ReventlessInfra.StateViewSlice.t,
  ReventlessInfra.StateViewSlice.outputs,
  ReventlessInfra.StateViewSlice.operations,
>

module PsPlaceOrderSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsPlaceOrder
  module Decision = {
    type state = PsPlaceOrder.state
    let initialState = PsPlaceOrder.initialState
    let evolve = PsPlaceOrder.evolve
    let decide = PsPlaceOrder.decide
    let moduleUrl = PsPlaceOrder.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}
module PsShipOrderSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsShipOrder
  module Decision = {
    type state = PsShipOrder.state
    let initialState = PsShipOrder.initialState
    let evolve = PsShipOrder.evolve
    let decide = PsShipOrder.decide
    let moduleUrl = PsShipOrder.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}
module PsOrdersViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsOrdersView
  module Projection = {
    let project = PsOrdersView.project
    let moduleUrl = PsOrdersView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}
module PsAvailableProductsViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsAvailableProductsView
  module Projection = {
    let project = PsAvailableProductsView.project
    let moduleUrl = PsAvailableProductsView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}
module PsCustomersViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsCustomersView
  module Projection = {
    let project = PsCustomersView.project
    let moduleUrl = PsCustomersView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}
module PsAnnotatedViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsAnnotatedView
  module Projection = {
    let project = PsAnnotatedView.project
    let moduleUrl = PsAnnotatedView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}
module PsCategoriesViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsCategoriesView
  module Projection = {
    let project = PsCategoriesView.project
    let moduleUrl = PsCategoriesView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}
module PsPeopleViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsPeopleView
  module Projection = {
    let project = PsPeopleView.project
    let moduleUrl = PsPeopleView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}
module PsStatusViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsStatusView
  module Projection = {
    let project = PsStatusView.project
    let moduleUrl = PsStatusView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}

module PsAttachInvoiceSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsAttachInvoice
  module Decision = {
    type state = PsAttachInvoice.state
    let initialState = PsAttachInvoice.initialState
    let evolve = PsAttachInvoice.evolve
    let decide = PsAttachInvoice.decide
    let moduleUrl = PsAttachInvoice.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsRateSessionSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsRateSession
  module Decision = {
    type state = PsRateSession.state
    let initialState = PsRateSession.initialState
    let evolve = PsRateSession.evolve
    let decide = PsRateSession.decide
    let moduleUrl = PsRateSession.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsNameSiteSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsNameSite
  module Decision = {
    type state = PsNameSite.state
    let initialState = PsNameSite.initialState
    let evolve = PsNameSite.evolve
    let decide = PsNameSite.decide
    let moduleUrl = PsNameSite.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsUploadAvatarSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsUploadAvatar
  module Decision = {
    type state = PsUploadAvatar.state
    let initialState = PsUploadAvatar.initialState
    let evolve = PsUploadAvatar.evolve
    let decide = PsUploadAvatar.decide
    let moduleUrl = PsUploadAvatar.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsUploadImagesSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsUploadImages
  module Decision = {
    type state = PsUploadImages.state
    let initialState = PsUploadImages.initialState
    let evolve = PsUploadImages.evolve
    let decide = PsUploadImages.decide
    let moduleUrl = PsUploadImages.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsTypoStoreSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsTypoStore
  module Decision = {
    type state = PsTypoStore.state
    let initialState = PsTypoStore.initialState
    let evolve = PsTypoStore.evolve
    let decide = PsTypoStore.decide
    let moduleUrl = PsTypoStore.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsChangePhotoSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsChangePhoto
  module Decision = {
    type state = PsChangePhoto.state
    let initialState = PsChangePhoto.initialState
    let evolve = PsChangePhoto.evolve
    let decide = PsChangePhoto.decide
    let moduleUrl = PsChangePhoto.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsReserveStockSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsReserveStock
  module Decision = {
    type state = PsReserveStock.state
    let initialState = PsReserveStock.initialState
    let evolve = PsReserveStock.evolve
    let decide = PsReserveStock.decide
    let moduleUrl = PsReserveStock.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}

module PsDispatchShipmentSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsDispatchShipment
  module Decision = {
    type state = PsDispatchShipment.state
    let initialState = PsDispatchShipment.initialState
    let evolve = PsDispatchShipment.evolve
    let decide = PsDispatchShipment.decide
    let moduleUrl = PsDispatchShipment.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}
module PsTransitionSwitchSlice: ReventlessInfra.StateChangeSlice.T = {
  module Spec = PsTransitionSwitch
  module Decision = {
    type state = PsTransitionSwitch.state
    let initialState = PsTransitionSwitch.initialState
    let evolve = PsTransitionSwitch.evolve
    let decide = PsTransitionSwitch.decide
    let moduleUrl = PsTransitionSwitch.moduleUrl
  }
  let isAsync = false
  type component = scsComponent
  let make = (
    ~dcbEventLog as _,
    ~publishJsons as _,
    ~tagKeysByEventType as _=?,
    ~crossPartitionTagKeys as _=?,
    ~crossPartitionPairs as _=?,
    ~partitionTag as _=?,
    ~runtime as _=?,
    ~opts as _=?,
  ): component => Obj.magic(0)
}
module PsShipmentsViewSlice: ReventlessInfra.StateViewSlice.T = {
  module Spec = PsShipmentsView
  module Projection = {
    let project = PsShipmentsView.project
    let moduleUrl = PsShipmentsView.moduleUrl
  }
  type component = svsComponent
  let make = (~dcbEventLog as _, ~runtime as _=?, ~opts as _=?): component => Obj.magic(0)
}

let structure = Plugin_Structure.make(
  ~name="TestPlugin",
  ~stateChangeSlices=[module(PsPlaceOrderSlice), module(PsShipOrderSlice)],
  ~stateViewSlices=[
    module(PsOrdersViewSlice),
    module(PsAvailableProductsViewSlice),
    module(PsCustomersViewSlice),
    module(PsAnnotatedViewSlice),
  ],
)

describe("lifecycle topology", () => {
  let ordersStates = Dict.fromArray([("Orders", ["Placed", "Shipped", "Cancelled"])])
  let writableWith = (commands): Reventless.Plugin.writeSideDef => {
    name: "Ordering",
    commands,
    producedEventTypes: [],
    consumedEventTypes: [],
    linkedViews: ["Orders"],
    events: [],
    errors: [],
  }
  let command = (~name, ~allowedStates=?, ~targetState=?, ()): Reventless.Plugin.commandDef => {
    name,
    schema: "",
    level: Instance,
    mutationField: "",
    references: [],
    ?allowedStates,
    ?targetState,
    allowedStatesSource: ?(allowedStates->Option.map(_ => "declared")),
  }

  testSync("names a state no command can reach", () => {
    // `Cancelled` is in the enum and nothing declares an edge into it.
    let findings = Plugin_Structure.lifecycleTopologyFindings(
      ~writeSides=[
        writableWith([
          command(~name="Ship", ~allowedStates=["Placed"], ~targetState="Shipped", ()),
        ]),
      ],
      ~lifecycleStatesByView=ordersStates,
    )
    expect(findings->Array.map(((_, m)) => m->String.includes("Cancelled")))->toEqual([true])
  })

  testSync("says nothing when every state is reachable", () => {
    let findings = Plugin_Structure.lifecycleTopologyFindings(
      ~writeSides=[
        writableWith([
          command(~name="Ship", ~allowedStates=["Placed"], ~targetState="Shipped", ()),
          command(~name="Cancel", ~allowedStates=["Placed"], ~targetState="Cancelled", ()),
        ]),
      ],
      ~lifecycleStatesByView=ordersStates,
    )
    expect(findings->Array.length)->toBe(0)
  })

  // The first declared state is where rows begin, so nothing pointing at it is
  // expected rather than suspicious.
  testSync("does not call the initial state unreachable", () => {
    let findings = Plugin_Structure.lifecycleTopologyFindings(
      ~writeSides=[
        writableWith([
          command(~name="Ship", ~allowedStates=["Placed"], ~targetState="Shipped", ()),
          command(~name="Cancel", ~allowedStates=["Placed"], ~targetState="Cancelled", ()),
        ]),
      ],
      ~lifecycleStatesByView=ordersStates,
    )
    expect(findings->Array.map(((_, m)) => m->String.includes("Placed")))->toEqual([])
  })

  // A terminal state is not a finding. `Shipped` and `Refunded` have no way out
  // in the shipped aggregates example, and both are correct — which is why the
  // "dead end" rule this pass was going to carry was dropped rather than
  // silenced. See the comment in Plugin_Structure.
  testSync("does not report a state with no way out", () => {
    let findings = Plugin_Structure.lifecycleTopologyFindings(
      ~writeSides=[
        writableWith([
          command(~name="Ship", ~allowedStates=["Placed"], ~targetState="Shipped", ()),
          command(~name="Cancel", ~allowedStates=["Placed"], ~targetState="Cancelled", ()),
        ]),
      ],
      ~lifecycleStatesByView=ordersStates,
    )
    expect(findings->Array.length)->toBe(0)
  })
})

describe("commandTransition — the edge as a switch", () => {
  // The seam a variant spread needs. The removed attribute lowered to a dict on
  // the parent union keyed by variant name, and a spread splices members, so a
  // command a host did not declare could not be annotated at all. A switch over
  // the command reaches every constructor, spliced or not, and the compiler
  // makes it exhaustive.
  let structure = Plugin_Structure.make(
    ~name="TransitionSwitchPlugin",
    ~stateChangeSlices=[module(PsTransitionSwitchSlice)],
    ~stateViewSlices=[],
  )
  let slice = structure.stateChangeSlices->Array.getUnsafe(0)
  let byName = name => slice.commands->Array.find(c => c.name == name)

  testSync("the switch fills allowedStates and targetState", () => {
    expect((
      byName("Book")->Option.flatMap(c => c.allowedStates),
      byName("Book")->Option.flatMap(c => c.targetState),
    ))->toEqual((Some(["Draft"]), Some("Booked")))
  })

  testSync("a guard declares its from-set and no target", () => {
    // A positive claim rather than an omission: legal in these states, and it
    // moves the row nowhere. Distinguishable on the wire from both fields being
    // None, and consumers are expected to honor it.
    expect((
      byName("Rebook")->Option.flatMap(c => c.allowedStates),
      byName("Rebook")->Option.flatMap(c => c.targetState),
    ))->toEqual((Some(["Booked"]), None))
  })

  testSync("Unrestricted declares nothing, leaving the command unconstrained", () => {
    // Distinct from a from-set naming every state, which says the same thing to
    // a menu and something different to a reader.
    expect((
      byName("Abandon")->Option.flatMap(c => c.allowedStates),
      byName("Abandon")->Option.flatMap(c => c.targetState),
    ))->toEqual((None, None))
  })
})

describe("the harvested model against the switch", () => {
  // The switch is a claim; the component's own scenarios are evidence. Where the
  // evidence says something it wins and the structure records that it did, so a
  // consumer can rank an observed edge against an authored one. Where it says
  // nothing the claim stands — an empty derivation published as `Some([])` would
  // match no row's lifecycle and offer the command nowhere at all, while the
  // annotation that would have been right sat unread beside it.
  let edge = (
    ~command,
    ~level: option<Reventless.Plugin.commandLevel>=?,
    ~allowedStates=[],
    ~targets=[],
  ): Reventless.Plugin.derivedEdge => {
    component: "TransitionSwitch",
    command,
    ?level,
    allowedStates,
    targets,
  }
  let build = lifecycleModel =>
    Plugin_Structure.make(
      ~name="HarvestPlugin",
      ~stateChangeSlices=[module(PsTransitionSwitchSlice)],
      ~stateViewSlices=[],
      ~lifecycleModel,
    )
  let edgeOf = (model, name) => {
    let slice = build(model).stateChangeSlices->Array.getUnsafe(0)
    slice.commands
    ->Array.find(c => c.name == name)
    ->Option.map(c => (c.allowedStates, c.targetState, c.allowedStatesSource))
  }

  testSync("an observed from-set replaces the declared one, and says where it came from", () => {
    expect(
      edgeOf([edge(~command="Book", ~allowedStates=["Booked"], ~targets=["Abandoned"])], "Book"),
    )->toEqual(Some((Some(["Booked"]), Some("Abandoned"), Some("derived"))))
  })

  testSync("a corpus that observed nothing leaves the switch standing", () => {
    // Present in the model and empty is the same answer as absent from it: the
    // scenarios did not reach this command.
    expect(edgeOf([edge(~command="Book")], "Book"))->toEqual(
      Some((Some(["Draft"]), Some("Booked"), Some("declared"))),
    )
  })

  testSync("the two halves resolve separately", () => {
    // A corpus routinely shows a command taking effect without ever showing
    // where it lands, and erasing the declared target for that would cost a
    // consumer the edge it had.
    expect(edgeOf([edge(~command="Book", ~allowedStates=["Booked"])], "Book"))->toEqual(
      Some((Some(["Booked"]), Some("Booked"), Some("derived"))),
    )
  })

  testSync("two observed targets leave the declaration to speak", () => {
    // `targetState` carries one state, so a branching command is an edge it
    // cannot express. The harvest reports that as a contradiction; here the
    // choice is between the declaration and picking one of the two arbitrarily.
    expect(
      edgeOf(
        [edge(~command="Book", ~allowedStates=["Booked"], ~targets=["Booked", "Abandoned"])],
        "Book",
      ),
    )->toEqual(Some((Some(["Booked"]), Some("Booked"), Some("derived"))))
  })

  testSync("a command the model does not mention keeps its declaration", () => {
    expect(edgeOf([edge(~command="Book", ~allowedStates=["Booked"])], "Rebook"))->toEqual(
      Some((Some(["Booked"]), None, Some("declared"))),
    )
  })

  testSync("an authored Unrestricted publishes no from-set, and says it meant to", () => {
    // Distinct from the field being absent, which is "nobody said". A consumer
    // drawing a state machine can tell an edge left unconstrained on purpose
    // from one nothing is known about.
    expect(edgeOf([], "Abandon"))->toEqual(Some((None, None, Some("unrestricted"))))
  })

  testSync("and the scenarios may not narrow it", () => {
    // "Legal in every state" is a claim; a corpus only covers the states
    // somebody wrote a scenario for. Deriving a from-set here would shrink the
    // claim to an accident of coverage and withdraw the command from every row
    // nobody tested — which for `Customer.SetLocation`'s trait reports is the
    // difference between a late geocode landing and a row parked in Failed.
    expect(edgeOf([edge(~command="Abandon", ~allowedStates=["Booked"])], "Abandon"))->toEqual(
      Some((None, None, Some("unrestricted"))),
    )
  })

  testSync("a spec that wrote no switch is silence, which they may answer", () => {
    // `PsPlaceOrder` declares no `commandTransition`, so the ppx injects
    // `Undeclared`. It erases to the same pair of `None`s as `Unrestricted` and
    // is the reason the two are separate constructors at all.
    let structure = Plugin_Structure.make(
      ~name="SilentPlugin",
      ~stateChangeSlices=[module(PsPlaceOrderSlice)],
      ~stateViewSlices=[],
      ~lifecycleModel=[
        {
          component: "PlaceOrder",
          command: "PlaceOrder",
          allowedStates: ["Draft"],
          targets: ["Placed"],
        },
      ],
    )
    let slice = structure.stateChangeSlices->Array.getUnsafe(0)
    expect(
      slice.commands
      ->Array.find(c => c.name == "PlaceOrder")
      ->Option.map(c => (c.allowedStates, c.targetState, c.allowedStatesSource)),
    )->toEqual(Some((Some(["Draft"]), Some("Placed"), Some("derived"))))
  })

  let levelOf = (model, name) => {
    let slice = build(model).stateChangeSlices->Array.getUnsafe(0)
    slice.commands->Array.find(c => c.name == name)->Option.map(c => c.level)
  }

  testSync("the level comes from the corpus where it has one", () => {
    // `Abandon` starts with none of the create-command stems, so the name-stem
    // guess makes it Instance-level. The scenarios say otherwise, and they have
    // seen the histories.
    expect(levelOf([edge(~command="Abandon", ~level=Collection)], "Abandon"))->toEqual(
      Some(Reventless.Plugin.Collection),
    )
  })

  testSync("and from the name stem where it does not", () => {
    expect(levelOf([edge(~command="Abandon")], "Abandon"))->toEqual(
      Some(Reventless.Plugin.Instance),
    )
  })
})

describe("traitDeclarations — a graft leaves a trace", () => {
  // The one signal a graft leaves that survives into a deployed plugin. Every
  // other one — the package dependency, the variant spread, the rules alias, the
  // conformance binding — is source-side and invisible to a running estate.
  let structure = Plugin_Structure.make(
    ~name="TraitPlugin",
    ~stateChangeSlices=[module(PsTransitionSwitchSlice), module(PsShipOrderSlice)],
    ~stateViewSlices=[],
  )

  testSync("a declaring component's trait reaches the structure", () => {
    expect(
      structure.traitDeclarations->Option.getOr([])->Array.map(d => (d.trait, d.component)),
    )->toEqual([("@reventlessdev/trait-booking", "TransitionSwitch")])
  })

  testSync("the component name is filled in by the structure, not declared", () => {
    // The trait exports its identity and posture; it cannot know which component a
    // host grafted it onto, and a host writing that name down would be the one
    // hand-typed string this mechanism exists to avoid.
    expect(
      structure.traitDeclarations
      ->Option.getOr([])
      ->Array.map(d => (d.version, d.posture, d.component)),
    )->toEqual([("9.9.9", "SelfContained", "TransitionSwitch")])
  })

  testSync("a component that is nobody's graft contributes nothing", () => {
    // `PsShipOrder` declares no traits, and the injected default is empty — so the
    // absence of a graft is silence rather than a row.
    expect(structure.traitDeclarations->Option.getOr([])->Array.length)->toBe(1)
  })
})

describe("declared-edge cross-check", () => {
  // The exit criterion: a state no linked view declares stops the build, and the
  // message says which command, which state, and what it was checked against.
  // `DispatchShipment` produces `ShipmentDispatched`, which the `Shipments` view
  // consumes — so the two are linked, the view's lifecycle is in hand, and
  // "Dispatchd" has somewhere to be wrong. It compiles because the switch names
  // the slice's OWN enum: the typechecker cannot see that the wrong lifecycle
  // was picked, and this is the check that can.
  let buildBad = () =>
    try {
      Plugin_Structure.make(
        ~name="TransitionPlugin",
        ~stateChangeSlices=[module(PsDispatchShipmentSlice)],
        ~stateViewSlices=[module(PsShipmentsViewSlice)],
      )->ignore
      None
    } catch {
    | JsExn(e) => Some(JsExn.message(e)->Option.getOr(""))
    | _ => Some("")
    }

  testSync("a state no linked view declares fails the build", () => {
    expect(buildBad()->Option.isSome)->toBe(true)
  })

  testSync("the failure names the command, the state and the view", () => {
    let message = buildBad()->Option.getOr("")
    expect((
      message->String.includes("DispatchShipment"),
      message->String.includes("Dispatchd"),
      message->String.includes("Shipments"),
      message->String.includes("Booked"),
    ))->toEqual((true, true, true, true))
  })

  // The other half of the rule: a correctly-spelled edge passes, and a command
  // whose linked views declare no lifecycle is warned about rather than failed —
  // `PsShipOrder` is exactly that shape, and the suite's main `structure` above
  // builds without throwing, which is that path already exercised.
  testSync("a plugin whose views declare no lifecycle still builds", () => {
    expect(structure.stateChangeSlices->Array.length)->toBe(2)
  })
})

describe("Plugin_Structure.make — Phase 2 graph fields", () => {
  describe("stateChangeSlices", () => {
    testSync(
      "produces two SCS entries in declaration order",
      () => {
        expect(structure.stateChangeSlices->Array.length)->toBe(2)
      },
    )

    testSync(
      "PlaceOrder: producedEventTypes contains OrderPlaced (qualified)",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.producedEventTypes)->toEqual(["TestPlugin.OrderPlaced"])
      },
    )

    testSync(
      "PlaceOrder: consumedEventTypes contains CatalogProductSynced qualified (payload-less variants excluded)",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.consumedEventTypes)->toEqual(["TestPlugin.CatalogProductSynced"])
      },
    )

    testSync(
      "PlaceOrder: linkedViews contains Orders (consumes its OrderPlaced)",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.linkedViews)->toEqual(["Orders"])
      },
    )

    testSync(
      "PlaceOrder: consistencyRead is AvailableProducts (only SVS consuming CatalogProductSynced)",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.consistencyRead)->toEqual(Some("AvailableProducts"))
      },
    )

    testSync(
      "PlaceOrder command: level Collection (creation command), aggregateIdField orderId for UUID injection",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        let cmd = placeOrder.commands->Array.getUnsafe(0)
        expect((cmd.level, cmd.aggregateIdField))->toEqual((
          Reventless.Plugin.Collection,
          Some("orderId"),
        ))
      },
    )

    testSync(
      "ShipOrder: producedEventTypes contains OrderShipped (qualified)",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.producedEventTypes)->toEqual(["TestPlugin.OrderShipped"])
      },
    )

    testSync(
      "ShipOrder: consumedEventTypes is empty (all consumed events are payload-less literals)",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.consumedEventTypes)->toEqual([])
      },
    )

    testSync(
      "ShipOrder: linkedViews contains Orders (consumes its OrderShipped)",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.linkedViews)->toEqual(["Orders"])
      },
    )

    testSync(
      "ShipOrder: consistencyRead is None (empty consumedEventTypes cannot overlap any SVS)",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.consistencyRead)->toEqual(None)
      },
    )

    testSync(
      "ShipOrder command: level Instance, aggregateIdField orderId",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let cmd = shipOrder.commands->Array.getUnsafe(0)
        expect((cmd.level, cmd.aggregateIdField))->toEqual((
          Reventless.Plugin.Instance,
          Some("orderId"),
        ))
      },
    )

    testSync(
      "ShipOrder: payload-less command CancelShipment is surfaced in commands",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.commands->Array.map(c => c.name))->toEqual(["ShipOrder", "CancelShipment"])
      },
    )

    testSync(
      "ShipOrder: the @noApi CancelShipment is tagged apiExposed=false; ShipOrder stays exposed",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let byName = name => shipOrder.commands->Array.find(c => c.name == name)
        expect((
          byName("ShipOrder")->Option.flatMap(c => c.apiExposed),
          byName("CancelShipment")->Option.flatMap(c => c.apiExposed),
        ))->toEqual((Some(true), Some(false)))
      },
    )

    testSync(
      "ShipOrder: the switch's target flows through to commandDef.targetState",
      () => {
        // End-to-end: the spec's `commandTransition`, evaluated per constructor
        // against a synthetic command → commandDef. `CancelShipment` answers
        // `Unrestricted` and carries None (resolver falls back to name-stem).
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let byName = name => shipOrder.commands->Array.find(c => c.name == name)
        expect((
          byName("ShipOrder")->Option.flatMap(c => c.targetState),
          byName("CancelShipment")->Option.flatMap(c => c.targetState),
        ))->toEqual((Some("Shipped"), None))
      },
    )

    testSync(
      "ShipOrder: the switch's from-set flows through to commandDef.allowedStates",
      () => {
        // The other half of the same declaration. An edge is one value, so a
        // command that declares a target cannot end up without the states it may
        // run from — the two fields are read off it together.
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let byName = name => shipOrder.commands->Array.find(c => c.name == name)
        expect((
          byName("ShipOrder")->Option.flatMap(c => c.allowedStates),
          byName("CancelShipment")->Option.flatMap(c => c.allowedStates),
        ))->toEqual((Some(["Placed"]), None))
      },
    )

    testSync(
      "ShipOrder: the @noApi variant carries no callable mutation field (no sibling leak)",
      () => {
        // Regression: for a single-exposed-command slice, `mutationFieldFor`
        // resolves every variant — including the @noApi one — to the slice's one
        // mutation field. The non-exposed variant must not carry that sibling
        // field; it emits an empty sentinel instead, while the exposed command
        // keeps a real, non-empty field.
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let byName = name => shipOrder.commands->Array.find(c => c.name == name)
        let shipField = byName("ShipOrder")->Option.map(c => c.mutationField)->Option.getOr("")
        let cancelField =
          byName("CancelShipment")->Option.map(c => c.mutationField)->Option.getOr("x")
        expect((shipField->String.length > 0, cancelField))->toEqual((true, ""))
      },
    )

    // A consumer that builds its own mutation document declares one variable
    // per argument, and JSON Schema does not carry the GraphQL type those
    // variables need — `orderId` reads as a plain string there while the server
    // declares `ID!`. So the rendered type rides along on the property.
    testSync(
      "ShipOrder: the command schema publishes each argument's GraphQL type",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let ship = shipOrder.commands->Array.find(c => c.name == "ShipOrder")->Option.getOrThrow
        expect(ship.schema->String.includes(`"x-reventless-graphql-type":"ID!"`))->toBe(true)
      },
    )

    // The names are composed from the mutation field, and a `@noApi` variant
    // has none — publishing a type derived from the empty sentinel would name
    // types no schema declares.
    testSync(
      "CancelShipment: a @noApi variant publishes no argument types",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let cancel =
          shipOrder.commands->Array.find(c => c.name == "CancelShipment")->Option.getOrThrow
        expect(cancel.schema->String.includes("x-reventless-graphql-type"))->toBe(false)
      },
    )

    testSync(
      "ShipOrder: payload-less event ShipmentVoided is surfaced in events",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.events->Array.map(e => e.name))->toEqual([
          "OrderShipped",
          "ShipmentVoided",
        ])
      },
    )

    testSync(
      "ShipOrder: producedEventTypes still excludes the payload-less ShipmentVoided (DCB filter intact)",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.producedEventTypes)->toEqual(["TestPlugin.OrderShipped"])
      },
    )

    // A slice's declared errors are the third family of its contract, beside the
    // commands it accepts and the events it emits — what a caller has to handle
    // when a decision is refused.
    testSync(
      "PlaceOrder: the single payload-less error variant is surfaced",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.errors->Array.map(e => e.name))->toEqual(["AlreadyPlaced"])
      },
    )

    testSync(
      "ShipOrder: both error variants surface, in declaration order",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.errors->Array.map(e => e.name))->toEqual(["OrderNotFound", "NotShippable"])
      },
    )

    testSync(
      "ShipOrder: a payload-carrying error carries its field schema",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let notShippable =
          shipOrder.errors->Array.find(e => e.name == "NotShippable")->Option.getOrThrow
        expect(notShippable.schema->String.includes("\"reason\""))->toBe(true)
      },
    )

    testSync(
      "ShipOrder: a payload-less error carries no fields and no references",
      () => {
        let shipOrder = structure.stateChangeSlices->Array.getUnsafe(1)
        let notFound =
          shipOrder.errors->Array.find(e => e.name == "OrderNotFound")->Option.getOrThrow
        expect((
          notFound.schema->String.includes("\"reason\""),
          notFound.references->Array.length,
        ))->toEqual((false, 0))
      },
    )
  })

  describe("stateViewSlices", () => {
    testSync(
      "produces four SVS entries in declaration order",
      () => {
        expect(structure.stateViewSlices->Array.length)->toBe(4)
      },
    )

    testSync(
      "OrdersView: consumedEventTypes contains the three order events (qualified)",
      () => {
        let ordersView = structure.stateViewSlices->Array.getUnsafe(0)
        expect(ordersView.consumedEventTypes)->toEqual([
          "TestPlugin.OrderPlaced",
          "TestPlugin.OrderShipped",
          "TestPlugin.OrderCancelled",
        ])
      },
    )

    testSync(
      "OrdersView: linkedWriteSide contains both SCS producing order events",
      () => {
        let ordersView = structure.stateViewSlices->Array.getUnsafe(0)
        expect(ordersView.linkedWriteSide)->toEqual(["PlaceOrder", "ShipOrder"])
      },
    )

    testSync(
      "AvailableProductsView: consumedEventTypes contains catalog events (qualified)",
      () => {
        let apv = structure.stateViewSlices->Array.getUnsafe(1)
        expect(apv.consumedEventTypes)->toEqual([
          "TestPlugin.CatalogProductSynced",
          "TestPlugin.CatalogProductPriceChanged",
        ])
      },
    )

    testSync(
      "AvailableProductsView: linkedWriteSide is empty (no SCS produces these events)",
      () => {
        let apv = structure.stateViewSlices->Array.getUnsafe(1)
        expect(apv.linkedWriteSide)->toEqual([])
      },
    )
  })

  describe("labelField / searchableFields", () => {
    testSync(
      "OrdersView: no @displayName → first non-`*Id` string field wins (customerName)",
      () => {
        let ordersView = structure.stateViewSlices->Array.getUnsafe(0)
        expect((ordersView.labelField, ordersView.searchableFields))->toEqual((
          "customerName",
          ["customerName"],
        ))
      },
    )

    testSync(
      "AvailableProductsView: no @displayName → first non-`*Id` string field wins (name)",
      () => {
        let apv = structure.stateViewSlices->Array.getUnsafe(1)
        expect((apv.labelField, apv.searchableFields))->toEqual(("name", ["name"]))
      },
    )

    testSync(
      "Customers: composite @displayName → labelField=displayName, searchableFields=raw source fields in declaration order",
      () => {
        let customers = structure.stateViewSlices->Array.getUnsafe(2)
        expect((customers.labelField, customers.searchableFields))->toEqual((
          "displayName",
          ["firstName", "lastName"],
        ))
      },
    )
  })

  // What a field *is* comes from `SchemaType`, the IR every other schema
  // consumer reads, rather than from a `String(_)` match here. These pin the
  // shapes that separates the two: a date, a reference, a semantic-carrying
  // string and an optional one all match `String(_)` loosely or not at all, and
  // each was answered wrong before.
  describe("labelField — the shape rule", () => {
    let labelOf = (~entityName="Test", schema) => {
      let r = Plugin_Structure.labelFieldsFromStateSchema(~entityName, schema->S.castToUnknown)
      (r.field, r.searchableFields)
    }

    testSync(
      "a DateTime is not a name — a state whose only string is one falls to id",
      () => {
        // The shipped `Orders` case: `placedAt` was added so date views have a
        // field to key off, and a positional rule let it rename the entity.
        let schema = S.schema(
          s =>
            {
              "orderId": s.matches(Reventless.Reference.to_("Order")),
              "placedAt": s.matches(Reventless.DateTime.schema),
              "shippedAt": s.matches(Reventless.DateTime.schema),
            },
        )
        expect(labelOf(schema))->toEqual(("id", []))
      },
    )

    testSync(
      "a DateTime is skipped, not fatal — a later plain string still wins",
      () => {
        let schema = S.schema(
          s =>
            {
              "placedAt": s.matches(Reventless.DateTime.schema),
              "reference": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("reference", ["reference"]))
      },
    )

    testSync(
      "an optional string is still the entity's name",
      () => {
        let schema = S.schema(
          s =>
            {
              "nickname": s.matches(S.option(S.string)),
            },
        )
        expect(labelOf(schema))->toEqual(("nickname", ["nickname"]))
      },
    )

    testSync(
      "a reference is not a name even when its field is not called `*Id`",
      () => {
        let schema = S.schema(
          s =>
            {
              "customer": s.matches(Reventless.Reference.to_("Customer")),
              "note": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("note", ["note"]))
      },
    )

    testSync(
      "a DCB-tagged string is not a name",
      () => {
        let schema = S.schema(
          s =>
            {
              "partition": s.matches(Reventless.DcbTag.string),
              "note": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("note", ["note"]))
      },
    )

    testSync(
      "the `*Id` test is case-insensitive — `productID` is a reference",
      () => {
        let schema = S.schema(
          s =>
            {
              "productID": s.matches(S.string),
              "note": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("note", ["note"]))
      },
    )

    testSync(
      "a semantic-carrying string is a value, not a name",
      () => {
        // `imageUrl` names a stored object. A bucket key read as a product's name
        // is what the previous rule did whenever no plain string preceded it.
        let schema = S.schema(
          s =>
            {
              "imageUrl": s.matches(Reventless.StorageRef.forStore(~store="productImages")),
              "note": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("note", ["note"]))
      },
    )

    testSync(
      "a state whose only string is a semantic falls to id",
      () => {
        let schema = S.schema(
          s =>
            {
              "imageUrl": s.matches(Reventless.StorageRef.forStore(~store="productImages")),
            },
        )
        expect(labelOf(schema))->toEqual(("id", []))
      },
    )

    testSync(
      "`id` itself is still excluded by name",
      () => {
        // `SchemaType` reads a name that short as an ordinary string, so the
        // exclusion cannot come from the IR.
        let schema = S.schema(
          s =>
            {
              "id": s.matches(S.string),
              "note": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("note", ["note"]))
      },
    )
  })

  describe("labelField — the conventional-name rung", () => {
    let labelOf = schema => {
      let r = Plugin_Structure.labelFieldsFromStateSchema(
        ~entityName="Test",
        schema->S.castToUnknown,
      )
      (r.field, r.searchableFields)
    }

    testSync(
      "a field named `name` beats an earlier string",
      () => {
        let schema = S.schema(
          s =>
            {
              "sku": s.matches(S.string),
              "name": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("name", ["name"]))
      },
    )

    testSync(
      "`title` counts too, case-insensitively",
      () => {
        let schema = S.schema(
          s =>
            {
              "body": s.matches(S.string),
              "Title": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("Title", ["Title"]))
      },
    )

    testSync(
      "the match is exact — `customerName` is a customer's name, not this record's",
      () => {
        // The shipped `OrdersView` fixture depends on this: it has exactly one
        // eligible field and must be picked by position, not by convention.
        let schema = S.schema(
          s =>
            {
              "customerName": s.matches(S.string),
              "note": s.matches(S.string),
            },
        )
        expect(labelOf(schema))->toEqual(("customerName", ["customerName"]))
      },
    )

    testSync(
      "an optional `name` still outranks an earlier string",
      () => {
        let schema = S.schema(
          s =>
            {
              "sku": s.matches(S.string),
              "name": s.matches(S.option(S.string)),
            },
        )
        expect(labelOf(schema))->toEqual(("name", ["name"]))
      },
    )
  })

  // The rung is published because the four are not equally believable: a
  // consumer with a name rule of its own has to know whether it is ranking
  // against a declaration or against a guess.
  describe("labelFieldSource — which rung answered", () => {
    let sourceOf = schema =>
      Plugin_Structure.labelFieldsFromStateSchema(
        ~entityName="Test",
        schema->S.castToUnknown,
      ).source->Plugin_Structure.labelFieldSourceToString

    testSync(
      "a @displayName spec is a declaration",
      () => {
        let customers = structure.stateViewSlices->Array.getUnsafe(2)
        expect((customers.labelField, customers.labelFieldSource))->toEqual((
          "displayName",
          Some("annotation"),
        ))
      },
    )

    testSync(
      "a field named `name` is a guess the consumer can also make",
      () => {
        let schema = S.schema(
          s =>
            {
              "sku": s.matches(S.string),
              "name": s.matches(S.string),
            },
        )
        expect(sourceOf(schema))->toEqual("convention")
      },
    )

    testSync(
      "declaration order is a guess only this side can make",
      () => {
        // `customerName` is eligible and unconventional, so it wins by position —
        // and a consumer told only "customerName" could not tell that from a
        // declaration.
        let schema = S.schema(
          s =>
            {
              "customerName": s.matches(S.string),
              "note": s.matches(S.string),
            },
        )
        expect(sourceOf(schema))->toEqual("position")
      },
    )

    testSync(
      "no candidate at all is the state saying it has no human field",
      () => {
        let schema = S.schema(
          s =>
            {
              "orderId": s.matches(Reventless.Reference.to_("Order")),
              "placedAt": s.matches(Reventless.DateTime.schema),
            },
        )
        expect(sourceOf(schema))->toEqual("fallback")
      },
    )

    testSync(
      "every built def states one",
      () => {
        let stated =
          Array.concat(structure.readModels, structure.stateViewSlices)->Array.every(
            q => q.labelFieldSource->Option.isSome,
          )
        expect(stated)->toEqual(true)
      },
    )
  })

  // The singular is published because it is not derivable from the plural without
  // re-implementing `Api_Naming.singularize` — and a consumer that guesses gets an
  // irregular plural wrong for both the detail query and the filter input type.
  describe("singleQueryField — the singular the schema actually serves", () => {
    let withIrregularPlural = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[],
      ~stateViewSlices=[module(PsCategoriesViewSlice)],
    )
    let categories = withIrregularPlural.stateViewSlices->Array.getUnsafe(0)

    // "strip a trailing `s`" would publish `TestPlugin_Categorie`, a field the
    // generated SDL does not contain.
    testSync(
      "an `-ies` plural publishes the `y` singular, not a truncation",
      () => {
        expect((categories.queryField, categories.singleQueryField))->toEqual((
          "TestPlugin_Categories",
          Some("TestPlugin_Category"),
        ))
      },
    )

    testSync(
      "every built def states the name Api_Naming returned",
      () => {
        let stated =
          structure.stateViewSlices->Array.every(
            q =>
              q.singleQueryField ==
                Some(
                  Api_Naming.queryFieldNamesForStateView(
                    ~plugin="TestPlugin",
                    ~viewName=q.name,
                  ).singleFieldName,
                ),
          )
        expect(stated)->toEqual(true)
      },
    )
  })

  describe("plural / pluralSource — the plural the list field is built from", () => {
    let views = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[],
      ~stateViewSlices=[module(PsCategoriesViewSlice), module(PsPeopleViewSlice)],
    ).stateViewSlices
    let summary = (q: Reventless.Plugin.readSideDef) => (
      q.queryField,
      q.singleQueryField,
      q.plural,
      q.pluralSource,
    )

    testSync(
      "@singular names the single field and the row type; the key follows it",
      () => {
        let status =
          Plugin_Structure.make(
            ~name="TestPlugin",
            ~stateChangeSlices=[],
            ~stateViewSlices=[module(PsStatusViewSlice)],
          ).stateViewSlices->Array.getUnsafe(0)
        expect((
          status.queryField,
          status.singleQueryField,
          status.idField,
          status.idFieldSource,
        ))->toEqual((
          "TestPlugin_Statuses",
          Some("TestPlugin_Status"),
          Some("statusId"),
          Some("convention"),
        ))
      },
    )

    testSync(
      "a @resolves target's row type is the singular its view declares",
      () => {
        Api_Naming.registerSingular(
          ~plugin="TestPlugin",
          ~name="Status",
          PsStatusView.stateSchema->S.castToUnknown,
        )
        expect((
          Api_Naming.returnTypeNameFor(~plugin="TestPlugin", ~name="Status"),
          Api_Naming.returnTypeNameFor(~plugin="TestPlugin", ~name="Categories"),
        ))->toEqual(("TestPlugin_Status", "TestPlugin_Category"))
      },
    )

    testSync(
      "@plural names the list field and the singular stays the name",
      () =>
        expect(views->Array.map(summary))->toEqual([
          (
            "TestPlugin_Categories",
            Some("TestPlugin_Category"),
            Some("Categories"),
            Some("derived"),
          ),
          ("TestPlugin_People", Some("TestPlugin_Person"), Some("People"), Some("declared")),
        ]),
    )
  })

  // Which field identifies a row, and whether the author said so or this side
  // worked it out — the same declaration-vs-guess distinction `labelFieldSource`
  // publishes, for the field the generated filter and order-by are built from.
  describe("idField / idFieldSource — the key and its provenance", () => {
    let keyOf = (q: Reventless.Plugin.readSideDef) => (q.idField, q.idFieldSource)
    let withCategories = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[],
      ~stateViewSlices=[module(PsCategoriesViewSlice)],
    )

    // Orders holds `orderId` + `customerName`; the component name matches the
    // former, so the rung is the one a client could also reach on its own.
    testSync(
      "a name-matching `*Id` field is a guess the consumer can also make",
      () =>
        expect(keyOf(structure.stateViewSlices->Array.getUnsafe(0)))->toEqual((
          Some("orderId"),
          Some("convention"),
        )),
    )

    // AvailableProducts: the name would ask for `availableProductId`, which is not
    // a field — `productId` wins because it is the only candidate there is.
    testSync(
      "a sole `*Id` field is a fact only this side can see",
      () =>
        expect(keyOf(structure.stateViewSlices->Array.getUnsafe(1)))->toEqual((
          Some("productId"),
          Some("sole"),
        )),
    )

    testSync(
      "an `-ies` component name singularises to its key",
      () =>
        expect(keyOf(withCategories.stateViewSlices->Array.getUnsafe(0)))->toEqual((
          Some("categoryId"),
          Some("convention"),
        )),
    )

    // AnnotatedView declares `@id itemId` beside an `@index` field `ownerId`, and
    // its name matches neither — inference alone would decline here, so reporting
    // `itemId` proves the declaration produced it.
    testSync(
      "a declared @id is used where inference would decline",
      () =>
        expect(keyOf(structure.stateViewSlices->Array.getUnsafe(3)))->toEqual((
          Some("itemId"),
          Some("annotation"),
        )),
    )
  })

  describe("lifecycleField — the name rule and the shape rule", () => {
    let lifecycleOf = schema =>
      Plugin_Structure.lifecycleFieldFromStateSchema(schema->S.castToUnknown)

    let withLifecycle = (schema, ~field) =>
      schema
      ->S.castToUnknown
      ->S.Metadata.set(
        ~id=Reventless.StateAnnotations.stateAnnotationsId,
        {
          ids: [],
          compositeIds: [],
          subIds: [],
          compositeSubIds: [],
          indexes: [],
          hidden: [],
          summary: [],
          drillTargets: [],
          drillTargetKeys: [],
          collapsed: [],
          scan: [],
          scanSort: [],
          semantic: [],
          metric: [],
          lifecycle: Some(field),
          groupBy: None,
          visibility: None,
          live: None,
          retired: None,
        },
      )

    testSync(
      "a `lifecycle` field holding a closed set of values is the lifecycle field",
      () => {
        let schema = S.schema(
          s =>
            {
              "lifecycle": s.matches(S.union([S.literal("Placed"), S.literal("Shipped")])),
            },
        )
        expect(lifecycleOf(schema))->toEqual(Some("lifecycle"))
      },
    )

    testSync(
      "an optional one counts too",
      () => {
        let schema = S.schema(
          s =>
            {
              "lifecycle": s.matches(
                S.option(S.union([S.literal("Placed"), S.literal("Shipped")])),
              ),
            },
        )
        expect(lifecycleOf(schema))->toEqual(Some("lifecycle"))
      },
    )

    testSync(
      "free text named `lifecycle` is not a lifecycle",
      () => {
        // `allowedStates` filtering needs states to compare against; a string
        // field named `lifecycle` gives a command menu nothing to match.
        let schema = S.schema(s => {"lifecycle": s.matches(S.string)})
        expect(lifecycleOf(schema))->toEqual(None)
      },
    )

    // The one behavior the rename deliberately changes, so it is asserted rather
    // than assumed. `status` is a promiscuous name — geocoding progress, todo-queue
    // progress, translation audit outcome — and a convention keyed on it guessed
    // often. A record whose lifecycle really does live in a field called `status`
    // says so with `@lifecycle`.
    testSync(
      "an unannotated field named `status` resolves to None",
      () => {
        let schema = S.schema(
          s =>
            {
              "status": s.matches(S.union([S.literal("Placed"), S.literal("Shipped")])),
            },
        )
        expect(lifecycleOf(schema))->toEqual(None)
      },
    )

    testSync(
      "the annotation names a field the convention would never reach",
      () => {
        let schema = S.schema(
          s =>
            {
              "locationStatus": s.matches(S.union([S.literal("Pending"), S.literal("Located")])),
            },
        )
        expect(lifecycleOf(schema->withLifecycle(~field="locationStatus")))->toEqual(
          Some("locationStatus"),
        )
      },
    )
  })

  describe("retiredField — annotation and nothing else", () => {
    let retiredOf = schema => Plugin_Structure.retiredFieldFromStateSchema(schema->S.castToUnknown)

    let withRetired = (schema, ~field) =>
      schema
      ->S.castToUnknown
      ->S.Metadata.set(
        ~id=Reventless.StateAnnotations.stateAnnotationsId,
        {
          ids: [],
          compositeIds: [],
          subIds: [],
          compositeSubIds: [],
          indexes: [],
          hidden: [],
          summary: [],
          drillTargets: [],
          drillTargetKeys: [],
          collapsed: [],
          scan: [],
          scanSort: [],
          semantic: [],
          metric: [],
          lifecycle: None,
          groupBy: None,
          visibility: None,
          live: None,
          retired: Some({
            field,
            label: "",
            showWhenFalse: false,
            values: None,
            namedWhenRetired: false,
          }),
        },
      )

    // The state form. The value is published beside the field so a client holding
    // the def holds the whole predicate — two places deriving one comparison is
    // how they come to disagree about which rows a caller may see.
    testSync(
      "publishes the retirement state beside the field",
      () => {
        let withState = schema =>
          schema
          ->S.castToUnknown
          ->S.Metadata.set(
            ~id=Reventless.StateAnnotations.stateAnnotationsId,
            {
              ids: [],
              compositeIds: [],
              subIds: [],
              compositeSubIds: [],
              indexes: [],
              hidden: [],
              summary: [],
              drillTargets: [],
              drillTargetKeys: [],
              collapsed: [],
              scan: [],
              scanSort: [],
              semantic: [],
              metric: [],
              lifecycle: Some("accountStatus"),
              groupBy: None,
              visibility: None,
              live: None,
              retired: Some({
                field: "accountStatus",
                label: "",
                showWhenFalse: false,
                values: Some(["Deactivated", "Closed"]),
                namedWhenRetired: false,
              }),
            },
          )
        let schema = S.schema(s => {"accountStatus": s.matches(S.string)})->withState
        expect((
          Plugin_Structure.retiredFieldFromStateSchema(schema),
          Plugin_Structure.retiredValuesFromStateSchema(schema),
        ))->toEqual((Some("accountStatus"), Some(["Deactivated", "Closed"])))
      },
    )

    // Absent is what says "boolean form", so it has to stay tellable from a state
    // form — including one naming nothing, which is `Some([])`.
    testSync(
      "publishes no states on the boolean form",
      () => {
        let schema = S.schema(s => {"archived": s.matches(S.bool)})
        expect(
          Plugin_Structure.retiredValuesFromStateSchema(schema->withRetired(~field="archived")),
        )->toEqual(None)
      },
    )

    testSync(
      "names the annotated field",
      () => {
        let schema = S.schema(s => {"archived": s.matches(S.bool)})
        expect(retiredOf(schema->withRetired(~field="archived")))->toEqual(Some("archived"))
      },
    )

    // The whole reason this has no convention rung. `lifecycleField` may still fall
    // back to a field literally named `lifecycle` because guessing wrong there makes
    // a command menu filter oddly; guessing wrong here makes rows disappear for every caller who is not
    // elevated, so an unannotated boolean stays as visible as it was.
    testSync(
      "declines a conventionally-named boolean nobody annotated",
      () => {
        let schema = S.schema(
          s =>
            {
              "archived": s.matches(S.bool),
              "deactivated": s.matches(S.bool),
            },
        )
        expect(retiredOf(schema))->toEqual(None)
      },
    )

    testSync(
      "declines a schema carrying no annotation spec at all",
      () => {
        let schema = S.schema(s => {"id": s.matches(S.string)})
        expect(retiredOf(schema))->toEqual(None)
      },
    )
  })

  // A misspelled retirement state used to be fatal or merely logged depending on
  // where the enum happened to be declared — the PPX refuses it when the enum is
  // in the same file, and this pass, which sees the resolved schema, only warned.
  // File layout is not a defensible arbiter of whether a data-exposure bug stops
  // a build, so this rung was raised to match the other.
  describe("@retired state names are checked against the field's own enum", () => {
    let withRetiredStates = (schema, ~field, ~lifecycle, ~values) =>
      schema
      ->S.castToUnknown
      ->S.Metadata.set(
        ~id=Reventless.StateAnnotations.stateAnnotationsId,
        {
          ids: [],
          compositeIds: [],
          subIds: [],
          compositeSubIds: [],
          indexes: [],
          hidden: [],
          summary: [],
          drillTargets: [],
          drillTargetKeys: [],
          collapsed: [],
          scan: [],
          scanSort: [],
          semantic: [],
          metric: [],
          lifecycle,
          groupBy: None,
          visibility: None,
          live: None,
          retired: Some({field, label: "", showWhenFalse: false, values, namedWhenRetired: false}),
        },
      )

    let shelf = values =>
      S.schema(
        s =>
          {
            "shelf": s.matches(S.union([S.literal("Listed"), S.literal("Archived")])),
          },
      )->withRetiredStates(~field="shelf", ~lifecycle=Some("shelf"), ~values=Some(values))

    let check = schema => Plugin_Structure.checkRetiredValue(~entityName="Products", schema)

    testSync(
      "a declared state passes",
      () => {
        expect(check(shelf(["Archived"])))->toEqual(Plugin_Structure.Checked([]))
      },
    )

    // Reported per state rather than as a set: one wrong entry among several
    // still narrows something, so the symptom is a subset of rows leaking.
    testSync(
      "each undeclared state is reported on its own",
      () => {
        switch check(shelf(["Archived", "Discontinud", "Withdrawn"])) {
        | Checked(failures) =>
          expect(failures->Array.length)->toBe(2)
          expect(failures->Array.some(f => f->String.includes("Discontinud")))->toBe(true)
          expect(failures->Array.some(f => f->String.includes("Withdrawn")))->toBe(true)
          // Naming what the field does declare is what turns the failure into a fix.
          expect(failures->Array.every(f => f->String.includes("Listed, Archived")))->toBe(true)
        | other => expect(other)->toEqual(Plugin_Structure.Checked([]))
        }
      },
    )

    // The condition that came with promoting this: a fatal rule that is silent
    // when it cannot run looks exactly like one that passed.
    testSync(
      "a field with no cases to compare against says so instead of passing",
      () => {
        let schema =
          S.schema(s => {"shelf": s.matches(S.string)})->withRetiredStates(
            ~field="shelf",
            ~lifecycle=Some("shelf"),
            ~values=Some(["Archived"]),
          )
        switch check(schema) {
        | Unchecked(why) => expect(why->String.includes("no cases"))->toBe(true)
        | other => expect(other)->toEqual(Plugin_Structure.Unchecked(""))
        }
      },
    )

    // The boolean form names no state, so there is nothing to compare — which is
    // not the same as having failed to compare it.
    testSync(
      "the boolean form is not a skip",
      () => {
        let schema =
          S.schema(s => {"archived": s.matches(S.bool)})->withRetiredStates(
            ~field="archived",
            ~lifecycle=None,
            ~values=None,
          )
        expect(Plugin_Structure.checkRetiredValue(~entityName="Products", schema))->toEqual(
          Plugin_Structure.NotDeclared,
        )
      },
    )

    // The second rule stays a warning: retirement still works, and which field
    // carries it is a modeling judgement rather than a name that is wrong.
    testSync(
      "a state on a non-lifecycle field is not a failure",
      () => {
        let schema = S.schema(
          s =>
            {
              "shelf": s.matches(S.union([S.literal("Listed"), S.literal("Archived")])),
              "lifecycle": s.matches(S.union([S.literal("Draft"), S.literal("Live")])),
            },
        )->withRetiredStates(
          ~field="shelf",
          ~lifecycle=Some("lifecycle"),
          ~values=Some(["Archived"]),
        )
        expect(check(schema))->toEqual(Plugin_Structure.Checked([]))
      },
    )
  })

  // Shared by the read-side and write-side schema cases below, which ask the
  // same question of the same emitter.
  let getProperty = (json: JSON.t, key: string): option<JSON.t> =>
    switch json->JSON.Decode.object {
    | Some(obj) => obj->Dict.get(key)
    | None => None
    }

  let getPropertyOf = (json: JSON.t, fieldName: string): option<JSON.t> =>
    switch getProperty(json, "properties") {
    | Some(props) =>
      switch props->JSON.Decode.object {
      | Some(obj) => obj->Dict.get(fieldName)
      | None => None
      }
    | None => None
    }

  // Phase 4: readSideDef.schema must carry x-reventless-* extension keys for
  // annotated state types. Plugin_Structure now uses SuryToJsonSchema.deriveObjectSchema
  // (annotation-aware) instead of S.toInputJSONSchemaOrThrow (metadata-blind).
  describe("readSideDef.schema propagates x-reventless-* annotations", () => {
    let parseSchema = (svs: Reventless.Plugin.readSideDef): JSON.t => svs.schema->JSON.parseOrThrow

    let annotatedSchema = structure.stateViewSlices->Array.getUnsafe(3)->parseSchema

    testSync(
      "itemId carries x-reventless-id",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("itemId")
          ->Option.flatMap(s => getProperty(s, "x-reventless-id"))
          ->Option.flatMap(JSON.Decode.bool),
        )->toBe(Some(true))
      },
    )

    testSync(
      "version carries x-reventless-subId",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("version")
          ->Option.flatMap(s => getProperty(s, "x-reventless-subId"))
          ->Option.flatMap(JSON.Decode.bool),
        )->toBe(Some(true))
      },
    )

    testSync(
      "ownerId carries x-reventless-index = byOwner",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("ownerId")
          ->Option.flatMap(s => getProperty(s, "x-reventless-index"))
          ->Option.flatMap(JSON.Decode.string),
        )->toBe(Some("byOwner"))
      },
    )

    testSync(
      "@semantic(\"currency\") flows through the PPX to x-reventless-semantic",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("total")
          ->Option.flatMap(s => getProperty(s, "x-reventless-semantic"))
          ->Option.flatMap(JSON.Decode.string),
        )->toBe(Some("currency"))
      },
    )

    testSync(
      "@sensitive flows through the PPX to x-reventless-sensitive",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("contact")
          ->Option.flatMap(s => getProperty(s, "x-reventless-sensitive"))
          ->Option.flatMap(JSON.Decode.bool),
        )->toBe(Some(true))
      },
    )

    // The case the marker exists for. A renderer composes from an event payload,
    // and the annotation path `deriveObjectSchema` reads for state is
    // state-only — so a marker that lived there would be absent exactly where
    // the value is about to be interpolated into a message.
    testSync(
      "@sensitive reaches an event variant's payload, not only state",
      () =>
        expect(
          Reventless.Sensitive.variantFieldNames(
            PsAnnotatedView.consumedEventSchema->S.castToUnknown,
            ~variant="ItemRecorded",
          ),
        )->toEqual(["contact"]),
    )

    // JSON Schema's own keyword rather than an `x-reventless-` one, so a client
    // that knows nothing about Reventless reads it.
    testSync(
      "@default flows through the PPX to JSON Schema's `default`",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("quantity")
          ->Option.flatMap(s => getProperty(s, "default")),
        )->toEqual(Some(JSON.Encode.int(1)))
      },
    )

    testSync(
      "@default leaves the field's own shape alone",
      () => {
        expect(
          annotatedSchema
          ->getPropertyOf("quantity")
          ->Option.flatMap(s => getProperty(s, "type"))
          ->Option.flatMap(JSON.Decode.string),
        )->toBe(Some("integer"))
      },
    )

    testSync(
      "@metric flows through the PPX to x-reventless-metric {aggregate,label}",
      () => {
        let metricObj =
          annotatedSchema
          ->getPropertyOf("total")
          ->Option.flatMap(s => getProperty(s, "x-reventless-metric"))
        expect((
          metricObj
          ->Option.flatMap(m => getProperty(m, "aggregate"))
          ->Option.flatMap(JSON.Decode.string),
          metricObj
          ->Option.flatMap(m => getProperty(m, "label"))
          ->Option.flatMap(JSON.Decode.string),
        ))->toEqual((Some("sum"), Some("Revenue")))
      },
    )

    testSync(
      "unannotated field 'name' has no x-reventless-* keys",
      () => {
        let nameField = annotatedSchema->getPropertyOf("name")
        expect((
          nameField->Option.flatMap(s => getProperty(s, "x-reventless-id")),
          nameField->Option.flatMap(s => getProperty(s, "x-reventless-subId")),
          nameField->Option.flatMap(s => getProperty(s, "x-reventless-index")),
        ))->toEqual((None, None, None))
      },
    )

    testSync(
      "unannotated state-view slice (Orders) emits no x-reventless-* keys",
      () => {
        let ordersSchema = structure.stateViewSlices->Array.getUnsafe(0)->parseSchema
        let orderIdField = ordersSchema->getPropertyOf("orderId")
        expect(orderIdField->Option.flatMap(s => getProperty(s, "x-reventless-id")))->toBe(None)
      },
    )

    testSync(
      "@live(false) flows through the PPX to top-level x-reventless-live",
      () => {
        expect(
          getProperty(annotatedSchema, "x-reventless-live")->Option.flatMap(JSON.Decode.bool),
        )->toBe(Some(false))
      },
    )

    testSync(
      "unannotated state-view slice (Orders) has no top-level x-reventless-live",
      () => {
        let ordersSchema = structure.stateViewSlices->Array.getUnsafe(0)->parseSchema
        expect(getProperty(ordersSchema, "x-reventless-live"))->toBe(None)
      },
    )
  })

  // The generator captures each component's chapter (source-folder grouping band)
  // and passes it as ~componentChapters; Plugin_Structure looks it up by Spec.name
  // and threads it onto every def, so a deployed-graph consumer can render chapter
  // bands without workspace access. See docs/plans/done/deployed-chapter-grouping.md.
  describe("componentChapters threading", () => {
    let chaptered = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsPlaceOrderSlice), module(PsShipOrderSlice)],
      ~stateViewSlices=[module(PsOrdersViewSlice)],
      // PlaceOrder + Orders live under a chapter; ShipOrder does not.
      ~componentChapters=Dict.fromArray([("PlaceOrder", "Order"), ("Orders", "Order")]),
    )

    testSync(
      "a chaptered state-change slice carries Some(chapter)",
      () => {
        let placeOrder = chaptered.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.chapter)->toEqual(Some("Order"))
      },
    )

    testSync(
      "a chaptered state-view slice carries Some(chapter)",
      () => {
        let orders = chaptered.stateViewSlices->Array.getUnsafe(0)
        expect(orders.chapter)->toEqual(Some("Order"))
      },
    )

    testSync(
      "a component absent from the map carries None",
      () => {
        let shipOrder = chaptered.stateChangeSlices->Array.getUnsafe(1)
        expect(shipOrder.chapter)->toEqual(None)
      },
    )

    testSync(
      "no ~componentChapters → every def is chapterless (None)",
      () => {
        let placeOrder = structure.stateChangeSlices->Array.getUnsafe(0)
        expect(placeOrder.chapter)->toEqual(None)
      },
    )
  })

  // A field typed as a storage ref states that the deployment needs that store
  // to exist. Collecting the requirement onto the structure is what lets the
  // deploy read it without re-walking every component's schema.
  // A field names its quantity and unit; the structure lists each quantity once,
  // with its units and factors, so a reader converting between units finds them.
  describe("quantities", () => {
    let rated = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsRateSessionSlice)],
    )

    testSync(
      "each quantity the fields measure or price is listed once, nested ones too",
      () =>
        expect(rated.quantities)->toEqual(
          Some([Reventless.Quantity.energy, Reventless.Quantity.power]),
        ),
    )

    testSync(
      "a plugin with no quantity lists none",
      () =>
        expect(
          Plugin_Structure.make(
            ~name="TestPlugin",
            ~stateChangeSlices=[module(PsAttachInvoiceSlice)],
          ).quantities,
        )->toEqual(None),
    )
  })

  // A field names its value type by its id; the structure lists each type once,
  // with its rules and words, so a screen or a tool reads them from the app.
  describe("values", () => {
    let named = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsNameSiteSlice)],
    )

    testSync(
      "each value type the fields are of is listed once, nested ones too",
      () =>
        expect(named.values->Option.map(vs => vs->Array.map(v => v.name)))->toEqual(
          Some(["count", "name", "siteCode"]),
        ),
    )

    testSync(
      "a type is listed as declared, not with a field's own bound",
      () =>
        expect(named.values->Option.flatMap(vs => vs->Array.find(v => v.name == "count")))->toEqual(
          Some(Reventless.Count.def),
        ),
    )

    testSync(
      "a plugin with no value type lists none",
      () =>
        expect(
          Plugin_Structure.make(
            ~name="TestPlugin",
            ~stateChangeSlices=[module(PsRateSessionSlice)],
          ).values,
        )->toEqual(None),
    )
  })

  describe("requiredStores", () => {
    let withStores = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsAttachInvoiceSlice)],
    )
    let stores = withStores.requiredStores->Option.getOr([])

    testSync(
      "an unqualified store resolves against the declaring plugin",
      () => expect(stores->Array.includes("TestPlugin.documents"))->toBe(true),
    )

    testSync(
      "a qualified store keeps its own plugin",
      () => expect(stores->Array.includes("branding.logos"))->toBe(true),
    )

    // `documents` is declared on both a command field and an event field.
    testSync(
      "a store declared by several fields is collected once",
      () => expect(stores->Array.filter(s => s == "TestPlugin.documents")->Array.length)->toBe(1),
    )

    testSync("only the declared stores are collected", () => expect(stores->Array.length)->toBe(2))

    testSync(
      "a plugin declaring no stores collects none — not None",
      () => expect(structure.requiredStores)->toEqual(Some([])),
    )

    testSync(
      "each requirement keeps its declaring (component, field) sites",
      () => {
        // `documents` is declared on a command field AND an event field of the
        // same component under the same field name — one declaration site, so
        // the identical triples collapse to one entry.
        // `annotation` is the source text, not the key: the own-plugin store is
        // written bare and the foreign one qualified, which is exactly the
        // distinction no downstream comparison can recover.
        let expected: array<Reventless.Plugin.requiredStoreDeclaration> = [
          {
            store: "TestPlugin.documents",
            component: "AttachInvoice",
            field: "documentUrl",
            annotation: "documents",
          },
          {
            store: "branding.logos",
            component: "AttachInvoice",
            field: "logoUrl",
            annotation: "branding.logos",
          },
        ]
        expect(withStores.requiredStoreDeclarations)->toEqual(Some(expected))
      },
    )

    // The manifest is a rendering of the structure. Its key set must be
    // byte-identical to what the deployed plugin reports as `requiredStores`,
    // because the deploy-time coverage assertion compares against exactly that
    // — this equality is the whole contract of `capabilities.json`.
    describe(
      "capability manifest",
      () => {
        let manifest = Reventless.CapabilityManifest.fromStructure(withStores)

        testSync(
          "keys are byte-identical to requiredStores",
          () =>
            expect(manifest.capabilities->Array.map(c => c.key))->toEqual(
              withStores.requiredStores->Option.getOr([]),
            ),
        )

        testSync(
          "each entry carries its provenance",
          () => {
            let entry =
              manifest.capabilities
              ->Array.find(c => c.key == "TestPlugin.documents")
              ->Option.getOrThrow
            let expected: array<Reventless.CapabilityManifest.provenance> = [
              {component: "AttachInvoice", field: "documentUrl", annotation: "documents"},
            ]
            expect(entry.declaredBy)->toEqual(expected)
          },
        )

        testSync(
          "a structure declaring nothing yields an empty list, not a missing manifest",
          () =>
            expect(
              Reventless.CapabilityManifest.fromStructure(structure).capabilities,
            )->toEqual([]),
        )

        // A capability a slice declares rides the same manifest as the stores, so
        // the platform generator reads one file. It carries no `field`: nothing
        // annotated it, and naming one would be a fiction.
        describe(
          "declared capabilities",
          () => {
            let withCapability = {
              ...structure,
              requiredCapabilities: [
                (
                  {
                    capability: "Geocoding",
                    component: "GeocodeAddress",
                  }: Reventless.Plugin.requiredCapabilityDeclaration
                ),
                {capability: "Geocoding", component: "GeocodeDropOff"},
              ],
              traitDeclarations: ?None,
              admission: ?None,
              admissionDoors: ?None,
            }
            let entries = Reventless.CapabilityManifest.fromStructure(withCapability).capabilities

            testSync(
              "two components needing one capability yield one entry",
              () => expect(entries->Array.map(e => e.key))->toEqual(["Geocoding"]),
            )

            testSync(
              "both declaring components are kept, with no field",
              () =>
                expect((entries->Array.getUnsafe(0)).declaredBy)->toEqual([
                  ({component: "GeocodeAddress"}: Reventless.CapabilityManifest.provenance),
                  {component: "GeocodeDropOff"},
                ]),
            )

            // The generator downstream renders a real `Platform.capability` arm, and
            // a name this build cannot map has no arm to render — so it is dropped
            // here rather than passed through as an unrenderable key.
            testSync(
              "a capability this build does not know is dropped",
              () =>
                expect(
                  Reventless.CapabilityManifest.fromStructure({
                    ...structure,
                    requiredCapabilities: [{capability: "Telepathy", component: "Guess"}],
                    traitDeclarations: ?None,
                    admission: ?None,
                    admissionDoors: ?None,
                  }).capabilities,
                )->toEqual([]),
            )
          },
        )

        testSync(
          "rendering is deterministic and newline-terminated",
          () => {
            let rendered = Reventless.CapabilityManifest.renderForStructure(withStores)
            expect(rendered)->toBe(`{
  "capabilities": [
    {
      "kind": "ObjectStore",
      "key": "TestPlugin.documents",
      "declaredBy": [
        {
          "component": "AttachInvoice",
          "field": "documentUrl",
          "annotation": "documents"
        }
      ]
    },
    {
      "kind": "ObjectStore",
      "key": "branding.logos",
      "declaredBy": [
        {
          "component": "AttachInvoice",
          "field": "logoUrl",
          "annotation": "branding.logos"
        }
      ]
    }
  ]
}
`)
          },
        )
      },
    )
  })

  // A field typed uploadable declares its store by being named. The collection
  // walk is unchanged: it matches the `StoredIn` payload, never the semantic id,
  // so a new id carrying one is provisioned by machinery that knows nothing
  // about it.
  describe("uploadable types derive their store from the field name", () => {
    let withUploads = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsUploadImagesSlice)],
    )
    let stores = withUploads.requiredStores->Option.getOr([])

    testSync(
      "the derived store is the field name, pluralised",
      () => expect(stores->Array.includes("TestPlugin.productImages"))->toBe(true),
    )

    testSync(
      "an optional field still declares its store",
      () => expect(stores->Array.includes("TestPlugin.categoryImages"))->toBe(true),
    )

    // The array marker lives on the element type. Reading the field schema
    // directly answers `None`, which is the same silence as never declaring —
    // so this asserts collection, not just that the fixture compiled.
    testSync(
      "an array field declares through its element",
      () => expect(stores->Array.includes("TestPlugin.datasheets"))->toBe(true),
    )

    testSync(
      "an explicit @storageRef overrides the derived name",
      () => expect(stores->Array.includes("branding.logos"))->toBe(true),
    )

    testSync("nothing else is collected", () => expect(stores->Array.length)->toBe(4))

    // The event field derives the same store as the command field of the same
    // name, so the two collapse to one declaration site — the behavior the
    // annotation form already had, reached without an annotation.
    testSync(
      "each requirement keeps its declaring sites",
      () => {
        let expected: array<Reventless.Plugin.requiredStoreDeclaration> = [
          {
            store: "TestPlugin.categoryImages",
            component: "UploadImages",
            field: "categoryImage",
            annotation: "categoryImages",
          },
          {
            store: "TestPlugin.datasheets",
            component: "UploadImages",
            field: "datasheets",
            annotation: "datasheets",
          },
          {
            store: "TestPlugin.productImages",
            component: "UploadImages",
            field: "productImage",
            annotation: "productImages",
          },
          {
            store: "branding.logos",
            component: "UploadImages",
            field: "logo",
            annotation: "branding.logos",
          },
        ]
        expect(withUploads.requiredStoreDeclarations)->toEqual(Some(expected))
      },
    )

    let commandJson =
      (
        (withUploads.stateChangeSlices->Array.getUnsafe(0)).commands->Array.getUnsafe(0)
      ).schema->JSON.parseOrThrow

    let semanticOf = field =>
      commandJson
      ->getPropertyOf(field)
      ->Option.flatMap(s => getProperty(s, "x-reventless-semantic"))
      ->Option.flatMap(JSON.Decode.string)

    // The whole point of the family: one declaration states the content type
    // too, so the UI stops learning "this is an image" from the field's name.
    testSync(
      "the wire carries the content half, not just the store",
      () => expect(semanticOf("productImage"))->toBe(Some("uploadableImage")),
    )

    // The override replaces the *store*, not the type's semantic: a field
    // pointing at another plugin's store is still an image.
    testSync(
      "an overridden field keeps its uploadable semantic",
      () => expect(semanticOf("logo"))->toBe(Some("uploadableImage")),
    )

    testSync(
      "the non-image arm carries its own id, on the element",
      () =>
        expect(
          commandJson
          ->getPropertyOf("datasheets")
          ->Option.flatMap(s => getProperty(s, "items"))
          ->Option.flatMap(s => getProperty(s, "x-reventless-semantic"))
          ->Option.flatMap(JSON.Decode.string),
        )->toBe(Some("uploadableFile")),
    )
  })

  // Deriving the store from the field name turns a typo into a second store
  // rather than into a compile error, so the plugin has to refuse it.
  describe("near-duplicate stores are refused", () => {
    let failureText = () =>
      try {
        Plugin_Structure.make(
          ~name="TestPlugin",
          ~stateChangeSlices=[module(PsTypoStoreSlice)],
        )->ignore
        ""
      } catch {
      | JsExn(e) => JsExn.message(e)->Option.getOr("(no message)")
      | _ => "(not a JS error)"
      }

    testSync(
      "two stores one transposition apart fail the build",
      () => expect(failureText() != "")->toBe(true),
    )

    testSync(
      "the failure names both stores and both fields",
      () => {
        let text = failureText()
        expect([
          text->String.includes("TestPlugin.productImages"),
          text->String.includes("TestPlugin.productImgaes"),
          text->String.includes("TypoStore.productImage"),
          text->String.includes("@storageRef"),
        ])->toEqual([true, true, true, true])
      },
    )

    // Every legitimate pair in the other fixtures has to stay legitimate — a
    // check that fails on real designs is worse than the typo it catches.
    testSync(
      "the four stores of the uploadable fixture do not collide",
      () =>
        expect(
          Capability_Inference.collisions(
            Plugin_Structure.make(
              ~name="TestPlugin",
              ~stateChangeSlices=[module(PsUploadImagesSlice)],
            ).requiredStoreDeclarations->Option.getOr([]),
          ),
        )->toEqual([]),
    )

    testSync(
      "one edit, transpositions included; two edits not",
      () =>
        expect(
          [
            ("productImages", "productImgaes"),
            ("productImages", "productImage"),
            ("logos", "logo"),
            ("documents", "logos"),
            ("productImages", "productImgeas"),
          ]->Array.map(((a, b)) => Capability_Inference.withinOneEdit(a, b)),
        )->toEqual([true, true, true, false, false]),
    )

    // Reached only through an explicit override: two *derived* names cannot
    // differ by number, because each is pluralised through its singular stem.
    testSync(
      "a singular/plural pair collides even at two edits apart",
      () => expect(Capability_Inference.sameStem("productImage", "productImages"))->toBe(true),
    )
  })

  // Making a field optional says the value may be absent. It does not say the
  // field stopped being a storage ref or a reference — but both walks read the
  // marker through `Semantic.get`, and an optional field's marker sits on the
  // schema inside the wrapper sury-ppx builds. Until that unwrap existed, adding
  // a `?` to a field silently un-declared its store: nothing failed, an S3
  // bucket just stopped being provisioned.
  describe("optional carriers keep their declarations", () => {
    let withOptional = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsUploadAvatarSlice)],
    )

    testSync(
      "an optional storage ref still requires its store",
      () => expect(withOptional.requiredStores)->toEqual(Some(["TestPlugin.avatars"])),
    )

    // Declared on the command and on the event under one field name — the same
    // collapse the required case makes, so optionality does not change arity.
    testSync(
      "and still carries one declaring site",
      () => {
        let expected: array<Reventless.Plugin.requiredStoreDeclaration> = [
          {
            store: "TestPlugin.avatars",
            component: "UploadAvatar",
            field: "avatarUrl",
            annotation: "avatars",
          },
        ]
        expect(withOptional.requiredStoreDeclarations)->toEqual(Some(expected))
      },
    )

    testSync(
      "an optional reference is still collected",
      () => {
        let cmd = (withOptional.stateChangeSlices->Array.getUnsafe(0)).commands->Array.getUnsafe(0)
        let expected: array<Reventless.Plugin.fieldReference> = [
          {fieldName: "referredBy", entity: "Customers"},
        ]
        expect(cmd.references)->toEqual(expected)
      },
    )

    // What `requiredStores` knows, the wire has to carry. A reader deciding
    // which command fills a storage-ref field, or which store's endpoint an
    // upload goes to, has only the command schema to go on.
    testSync(
      "the command schema carries the field's storage-ref marker",
      () => {
        let cmd = (withOptional.stateChangeSlices->Array.getUnsafe(0)).commands->Array.getUnsafe(0)
        let target =
          cmd.schema
          ->JSON.parseOrThrow
          ->getPropertyOf("avatarUrl")
          ->Option.flatMap(s => getProperty(s, "x-reventless-semantic-target"))
          ->Option.flatMap(t => getProperty(t, "store"))
          ->Option.flatMap(JSON.Decode.string)
        expect(target)->toBe(Some("avatars"))
      },
    )

    // A form submits what a schema says is required. `avatarUrl?` is optional in
    // the spec, so listing it would make the picture mandatory in every UI that
    // renders the command — the failure this pairs with, since carrying the
    // marker is worth nothing if the field cannot be left empty.
    testSync(
      "an optional command argument is not required",
      () => {
        let cmd = (withOptional.stateChangeSlices->Array.getUnsafe(0)).commands->Array.getUnsafe(0)
        let required =
          cmd.schema
          ->JSON.parseOrThrow
          ->getProperty("required")
          ->Option.flatMap(JSON.Decode.array)
          ->Option.getOr([])
          ->Array.filterMap(JSON.Decode.string)
        expect(required)->toEqual(["customerId"])
      },
    )
  })

  // Declarations are authoritative; the name heuristics are a lint. A
  // heuristic-only match warns and never reaches the manifest, so nothing is
  // provisioned from a guess — `imageUrl` is genuinely ambiguous between an
  // uploaded object and an external URL, and only the author can settle it.
  describe("capability inference", () => {
    let commandWarnings = Capability_Inference.scanSchema(
      ~component="ChangePhoto",
      PsChangePhoto.commandSchema->S.castToUnknown,
    )
    let eventWarnings = Capability_Inference.scanSchema(
      ~component="ChangePhoto",
      PsChangePhoto.eventSchema->S.castToUnknown,
    )

    testSync(
      "a heuristic-only match produces a warning",
      () => {
        let expected: array<Capability_Inference.warning> = [
          {component: "ChangePhoto", field: "photoUrl"},
        ]
        expect(commandWarnings)->toEqual(expected)
      },
    )

    testSync(
      "a declared field with a heuristic name does not warn",
      () => {
        // The event's `thumbnail` matches the name heuristic but carries
        // @storageRef — only the undeclared `photoUrl` warns.
        let expected: array<Capability_Inference.warning> = [
          {component: "ChangePhoto", field: "photoUrl"},
        ]
        expect(eventWarnings)->toEqual(expected)
      },
    )

    testSync(
      "a heuristic-only match reaches no manifest entry",
      () => {
        let withHeuristicField = Plugin_Structure.make(
          ~name="TestPlugin",
          ~stateChangeSlices=[module(PsChangePhotoSlice)],
        )
        // Only the *declared* `thumbnail` store is collected; `photoUrl` — the
        // heuristic-only match — provisions nothing.
        expect(withHeuristicField.requiredStores)->toEqual(Some(["TestPlugin.productPhotos"]))
        let manifest = Reventless.CapabilityManifest.fromStructure(withHeuristicField)
        expect(
          manifest.capabilities->Array.every(
            entry => entry.declaredBy->Array.every(site => site.field != Some("photoUrl")),
          ),
        )->toBe(true)
      },
    )

    testSync(
      "the warning names the field and the settling annotation",
      () => {
        let text = commandWarnings->Array.getUnsafe(0)->Capability_Inference.message
        expect(text->String.includes("ChangePhoto.photoUrl"))->toBe(true)
        expect(text->String.includes("@storageRef"))->toBe(true)
      },
    )

    testSync(
      "suffix and exact name rules match; ordinary names do not",
      () => {
        expect(
          ["invoiceFileRef", "upload", "thumbnail", "customerName", "documentUrl"]->Array.map(
            Capability_Inference.nameMatches,
          ),
        )->toEqual([true, true, true, false, false])
      },
    )
  })

  // A plural reference is declared exactly like a singular one, and the ppx puts
  // the marker where `Reference.to_` returns it: on the element schema, one level
  // inside the array. Reading the field's own schema therefore answers "no
  // reference" for every `@ref` array — and the consuming side treats a missing
  // declaration as license to guess, so the field resolves to whatever its name
  // suggests instead of what the author wrote.
  describe("plural references reach the manifest", () => {
    let withPluralRefs = Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsReserveStockSlice)],
    )
    let slice = withPluralRefs.stateChangeSlices->Array.getUnsafe(0)
    let referencesOf = refs =>
      refs->Array.map(({Reventless.Plugin.fieldName: f, entity}) => (f, entity))

    // Scalar and plural in one command: the plural forms are the regression, the
    // scalar one is here so a fix that reaches them by breaking it cannot pass.
    // The nested one rides alongside, named by its path rather than by the field
    // that holds it.
    testSync(
      "a command collects its array refs alongside its scalar one",
      () => {
        let cmd = slice.commands->Array.getUnsafe(0)
        expect(cmd.references->referencesOf)->toEqual([
          ("customerId", "Customers"),
          ("productIds", "AvailableProducts"),
          ("warehouseIds", "Warehouses"),
          ("lineItems[].productId", "AvailableProducts"),
        ])
      },
    )

    // A reference declared on a field of a record the command holds belongs to
    // *that* field, so it is named by its path: `[]` for "each element of", `.`
    // for "property of". Attributing it to `lineItems` would name a field that
    // declares nothing, and dropping it would leave the consuming side free to
    // guess an entity from the name.
    testSync(
      "a reference on a nested record's field is named by its path",
      () => {
        let cmd = slice.commands->Array.getUnsafe(0)
        expect(
          cmd.references->Array.find(({fieldName}) => fieldName == "lineItems[].productId"),
        )->toEqual(
          Some({
            Reventless.Plugin.fieldName: "lineItems[].productId",
            entity: "AvailableProducts",
          }),
        )
      },
    )

    // The other half of the path contract: a flat field keeps its bare name, so
    // nothing reading today's paths has to learn the new form to go on working.
    testSync(
      "a flat reference in the same variant keeps its bare name",
      () => {
        let cmd = slice.commands->Array.getUnsafe(0)
        expect(cmd.references->Array.some(({fieldName}) => fieldName == "customerId"))->toBe(true)
      },
    )

    // Optionality is a statement about presence. An optional array puts the
    // element two wrappers down, which is the shape most likely to be missed by
    // an unwrap that only handles one.
    testSync(
      "an optional array ref is collected under the field's own name",
      () => {
        let cmd = slice.commands->Array.getUnsafe(0)
        expect(cmd.references->Array.find(({fieldName}) => fieldName == "warehouseIds"))->toEqual(
          Some({Reventless.Plugin.fieldName: "warehouseIds", entity: "Warehouses"}),
        )
      },
    )

    // The event walk is a separate function over the same field dicts. Left to
    // itself it would be fixed by accident or not at all.
    testSync(
      "an event collects its array ref too",
      () => {
        let evt = slice.events->Array.getUnsafe(0)
        expect(evt.references->referencesOf)->toEqual([("productIds", "AvailableProducts")])
      },
    )

    // A client assembling this mutation declares a variable per argument, and
    // for `lineItems` it needs the *element* input type by name. The rendered
    // reference `x-reventless-graphql-type` publishes is keyed by argument, so it
    // stops at the top level; this one travels with the object itself, which is
    // what a reader that has descended into the list has in hand.
    //
    // The name is composed from the mutation field by a server-side convention,
    // so nothing downstream of the JSON Schema could reconstruct it.
    testSync(
      "a nested input object publishes the type name the SDL declares",
      () => {
        let cmd = slice.commands->Array.getUnsafe(0)
        let itemName =
          cmd.schema
          ->JSON.parseOrThrow
          ->getPropertyOf("lineItems")
          ->Option.flatMap(s => getProperty(s, "items"))
          ->Option.flatMap(s => getProperty(s, "x-reventless-graphql-input"))
          ->Option.flatMap(JSON.Decode.string)
        expect(itemName)->toEqual(Some(cmd.mutationField ++ "LineItems"))
      },
    )

    // The declared entity, not the one `productIds` reads like. Before the
    // element unwrap this field resolved by heuristic to `Products`.
    testSync(
      "the declared entity wins over the one the field name suggests",
      () => {
        let cmd = slice.commands->Array.getUnsafe(0)
        expect(
          cmd.references
          ->Array.find(({fieldName}) => fieldName == "productIds")
          ->Option.map(({entity}) => entity),
        )->toEqual(Some("AvailableProducts"))
      },
    )
  })
})

// The port's translation table — the pure halves of the check. The probe itself
// needs a mapping module and is exercised by the examples' own build.
describe("the port's translation table", () => {
  let published = (name, fromEventTypes): ReventlessInfra.ExtensionPointMapping.publishedEvent => {
    name,
    fromEventTypes,
  }
  let failures = (~declared) =>
    Plugin_Structure.translationTableFailures(
      ~label="Catalog.Products ← Product",
      ~declared,
      ~publishedNames=["ProductBecameAvailable", "ProductWithdrawn"],
      ~sourceNames=["Added", "Archived", "Discontinued", "Renamed"],
    )

  testSync("accepts a many-to-one declaration", () =>
    expect(
      failures(
        ~declared=[published("ProductWithdrawn", ["Archived", "Discontinued"])],
      )->Array.length,
    )->toBe(0)
  )

  testSync("rejects a published name the extension point does not declare", () =>
    expect(failures(~declared=[published("ProductRetired", ["Archived"])])->Array.length)->toBe(1)
  )

  testSync("rejects a source name the delegate does not declare", () =>
    expect(failures(~declared=[published("ProductWithdrawn", ["Archivd"])])->Array.length)->toBe(1)
  )
})

describe("the translation table against the probe", () => {
  let declared = [
    (
      {
        ReventlessInfra.ExtensionPointMapping.name: "ProductWithdrawn",
        fromEventTypes: ["Archived", "Discontinued"],
      }: ReventlessInfra.ExtensionPointMapping.publishedEvent
    ),
  ]
  let drift = (~observed, ~followed) =>
    Plugin_Structure.translationTableDrift(~label="EP", ~declared, ~observed, ~followed)

  testSync("says nothing when the arms produce what was declared", () => {
    let (failures, warnings) = drift(
      ~observed=[("Archived", "ProductWithdrawn"), ("Discontinued", "ProductWithdrawn")],
      ~followed=["Archived", "Discontinued"],
    )
    expect((failures->Array.length, warnings->Array.length))->toEqual((0, 0))
  })

  // The probe watched the arm publish it, so the declaration is stale.
  testSync("fails on an edge the probe saw and the declaration omits", () => {
    let (failures, _) = drift(~observed=[("Archived", "ProductRelisted")], ~followed=["Archived"])
    expect(failures->Array.length)->toBe(1)
  })

  // The arm may branch on a payload the probe cannot synthesise.
  testSync("only warns on a declared edge the probe did not see", () => {
    let (failures, warnings) = drift(
      ~observed=[("Archived", "ProductWithdrawn")],
      ~followed=["Archived", "Discontinued"],
    )
    expect((failures->Array.length, warnings->Array.length))->toEqual((0, 1))
  })

  // "Did not look" must not read as "no edge".
  testSync("judges nothing about a source the probe could not follow", () => {
    let (failures, warnings) = drift(~observed=[], ~followed=[])
    expect((failures->Array.length, warnings->Array.length))->toEqual((0, 0))
  })
})

describe("the subscriber's half of the table", () => {
  let handled = (name, toCommandTypes): ReventlessInfra.ExtensionMapping.handledEvent => {
    name,
    toCommandTypes,
  }
  let failures = declared =>
    Plugin_Structure.handledTableFailures(
      ~label="Catalog.Products → SyncCatalogProduct",
      ~declared,
      ~eventNames=["ProductBecameAvailable"],
      // The delegate's commands and the extension point's own, resolved as one set.
      ~commandNames=["SyncNewProduct", "AckProduct"],
    )

  testSync("accepts a delegate command and an extension point command alike", () =>
    expect(
      failures([handled("ProductBecameAvailable", ["SyncNewProduct", "AckProduct"])])->Array.length,
    )->toBe(0)
  )

  testSync("rejects a handled event the extension point does not publish", () =>
    expect(failures([handled("ProductAdded", ["SyncNewProduct"])])->Array.length)->toBe(1)
  )

  testSync("rejects a command neither side declares", () =>
    expect(failures([handled("ProductBecameAvailable", ["SyncNewProdct"])])->Array.length)->toBe(1)
  )
})

// An extension infers its target slice's partition from the slice alone. Where
// the plugin needed the slice's reads or chapter, the two can part — caught here,
// at assembly, rather than when the first event arrives.
describe("an extension's partition against the plugin's", () => {
  let failure = (~expected, ~actual) =>
    Plugin_Structure.extensionPartitionFailure(
      ~label="Ordering.Orders → PlaceOrder",
      ~delegate="PlaceOrder",
      ~expected,
      ~actual,
    )
  let orderId = Reventless.DcbTag.Simple({key: "orderId"})

  testSync("says nothing when both derive the same key", () =>
    expect(failure(~expected=Some(orderId), ~actual=Ok(orderId)))->toEqual(None)
  )

  testSync("fails when the extension alone cannot tell, naming the key to annotate", () => {
    let message =
      failure(
        ~expected=Some(orderId),
        ~actual=Error("multiple candidate partition keys"),
      )->Option.getOr("")
    expect(message->String.includes("add @partitionTag orderId to PlaceOrder's event"))->toBe(true)
  })

  testSync("fails when the extension derives a different key", () =>
    expect(
      failure(~expected=Some(orderId), ~actual=Ok(Simple({key: "customerId"})))->Option.isSome,
    )->toBe(true)
  )

  testSync("leaves a plugin that cannot derive a partition to the builder", () =>
    expect(failure(~expected=None, ~actual=Error("no partition key")))->toEqual(None)
  )
})

// ── One command name, one handler ────────────────────────────────────────────
//
// A DCB plugin routes a command by its bare type name, so two slices declaring
// one name have one handler between them. The runtime notices only when it goes
// to stamp owner fields — by which point the deploy has succeeded and the losing
// slice is silently unreachable — so the structure refuses it instead.

describe("duplicate DCB command names", () => {
  // The same slice twice is the smallest possible collision, and it needs no
  // fixture that exists only to collide.
  testSync("two slices declaring one command are refused", () =>
    expect(
      switch Plugin_Structure.make(
        ~name="TestPlugin",
        ~stateChangeSlices=[module(PsShipOrderSlice), module(PsShipOrderSlice)],
      ) {
      | _ => false
      | exception _ => true
      },
    )->toBe(true)
  )

  testSync("the refusal names the command and both slices", () =>
    switch Plugin_Structure.make(
      ~name="TestPlugin",
      ~stateChangeSlices=[module(PsShipOrderSlice), module(PsShipOrderSlice)],
    ) {
    | _ => expect("no refusal")->toBe("a refusal naming the command")
    | exception JsExn(e) =>
      let message = e->JsExn.message->Option.getOr("")
      expect((
        message->String.includes("ShipOrder"),
        message->String.includes("routes a command by its bare name"),
      ))->toEqual((true, true))
    }
  )

  // Distinct names are the ordinary case and must stay silent.
  testSync("distinct command names are fine", () =>
    expect(
      switch Plugin_Structure.make(
        ~name="TestPlugin",
        ~stateChangeSlices=[module(PsPlaceOrderSlice), module(PsShipOrderSlice)],
      ) {
      | _ => true
      | exception _ => false
      },
    )->toBe(true)
  )
})

describe("a slice that reads no earlier event about its own identity creates its row", () => {
  // Events built as a spec's are: a TAG, and fields tagged with the identity they
  // file the event under.
  let event = (name, fields: array<(string, bool)>) =>
    S.object(s => {
      s.tag("TAG", name)
      fields->Array.forEach(
        ((field, tagged)) => s.field(field, tagged ? Reventless.DcbTag.string : S.string)->ignore,
      )
    })->S.castToUnknown
  let union = (variants: array<S.t<unknown>>) => S.union(variants)->S.castToUnknown
  let commissioned = event("ChargerCommissioned", [("chargerId", true), ("siteId", true)])
  let retired = event("ChargerRetired", [("chargerId", true)])
  let siteAdded = event("SiteAdded", [("siteId", true)])

  testSync("by the events it reads besides its own, and whose they are", () => {
    // Commission: reads its own event only, or a site's besides: creates the charger.
    let commission = Plugin_Structure.createsBy(
      ~produced=union([commissioned]),
      ~consumed=union([commissioned]),
    )
    let commissionAtSite = Plugin_Structure.createsBy(
      ~produced=union([commissioned]),
      ~consumed=union([commissioned, siteAdded]),
    )
    // Retire: reads that the charger was commissioned, which is about the charger.
    let retire = Plugin_Structure.createsBy(
      ~produced=union([retired]),
      ~consumed=union([retired, commissioned]),
    )
    // A decision that reads none of its own events: its name decides.
    let readsOthers = Plugin_Structure.createsBy(
      ~produced=union([commissioned]),
      ~consumed=union([siteAdded]),
    )
    // Another event whose identity cannot be told (no fields) may be the row's own.
    let untold = Plugin_Structure.createsBy(
      ~produced=union([commissioned]),
      ~consumed=union([commissioned, event("Placed", [])]),
    )
    expect((
      commission("chargerId"),
      commissionAtSite("chargerId"),
      retire("chargerId"),
      readsOthers("chargerId"),
      untold("chargerId"),
    ))->toEqual((true, true, false, false, false))
  })

  // `ShipOrder` carries a tagged `orderId` and no create stem: Instance-level by
  // its name, Collection-level once its slice creates the order.
  testSync("as a create-stem name does, keeping its id field", () => {
    let properties = switch PsShipOrder.commandSchema->S.castToUnknown {
    | AnyOf({anyOf}) =>
      anyOf->Array.findMap(
        v =>
          switch v {
          | Object({properties}) if properties->Dict.get("orderId")->Option.isSome =>
            Some(properties)
          | _ => None
          },
      )
    | _ => None
    }->Option.getOrThrow
    let level = createsFor =>
      Plugin_Structure.commandLevelAndId(
        ~isAggregate=false,
        ~createsFor,
        ~variantName="ShipOrder",
        properties,
      )
    expect((level(_ => false), level(key => key == "orderId"), level(_ => false)))->toEqual((
      (Reventless.Plugin.Instance, Some("orderId")),
      (Reventless.Plugin.Collection, Some("orderId")),
      (Reventless.Plugin.Instance, Some("orderId")),
    ))
  })
})
