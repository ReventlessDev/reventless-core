// Worked example for Flow_GWT — a single-plugin order flow threaded through a
// command slice, an automation, a second command slice, a read-model view and
// an outbound effect. One declarative chain asserts that the slices compose as
// an Event Modeling lane would draw them.
//
// Also exercises DCB tag isolation: a second order is placed successfully even
// though a first order is already on the shared log, because each command step
// filters the log by its command's tags.

open Flow_GWT

// -- Slices ------------------------------------------------------------------

module PlaceOrderSlice = {
  let name = "PlaceOrder"

  @schema
  type consumedEvent = OrderPlaced({orderId: @s.matches(Reventless.DcbTag.string) string})

  @schema
  type command = PlaceOrder({orderId: @s.matches(Reventless.DcbTag.string) string, item: string})

  @schema
  type error = AlreadyPlaced

  @schema
  type event = OrderPlaced({orderId: @s.matches(Reventless.DcbTag.string) string, item: string})
}

module PlaceOrderDecision = {
  module Spec = PlaceOrderSlice
  type state = {placed: bool}
  let initialState = {placed: false}

  let evolve = (_state, event: PlaceOrderSlice.consumedEvent) =>
    switch event {
    | OrderPlaced(_) => {placed: true}
    }

  let decide = (state, command: PlaceOrderSlice.command) =>
    switch command {
    | PlaceOrder({orderId, item}) =>
      state.placed
        ? Error(PlaceOrderSlice.AlreadyPlaced)
        : Ok([PlaceOrderSlice.OrderPlaced({orderId, item})])
    }
}

module AutoShipSlice = {
  let name = "AutoShip"
  let moduleUrl = ""

  @schema
  type todoItem = {orderId: string}

  @schema
  type command = ShipOrder({orderId: string})

  let maxRetries = 3
  let targetName = "Order"
  let schedule = None
}

module AutoShipAutomation = {
  module M = Reventless.AutomationSlice.Mappings.Make(AutoShipSlice)
  module type Mapping = M.Mapping
  let moduleUrl = ""

  module Orders = {
    module Id = Reventless.Id.String
    let name = "Orders"
    @schema
    type event =
      | OrderPlaced({orderId: string})
      | OrderShipped({orderId: string})
  }

  module FromOrders = Reventless.AutomationSlice.Mapping.Make(
    Orders,
    AutoShipSlice,
    {
      let collect = (event, ~sourceId as _, _ctx) =>
        switch event {
        | Orders.OrderPlaced({orderId}) => [(orderId, ({orderId: orderId}: AutoShipSlice.todoItem))]
        | OrderShipped(_) => []
        }
      let resolve = event =>
        switch event {
        | Orders.OrderShipped({orderId}) => Some(orderId)
        | OrderPlaced(_) => None
        }
      let reschedule = _ => []
    },
  )

  let mappings: array<module(Mapping)> = [module(FromOrders)]
  let process = (id, _todo: AutoShipSlice.todoItem, ~now as _) => Some((
    id,
    AutoShipSlice.ShipOrder({orderId: id}),
  ))
  let openUntil = _ => None
  let worksThrough = None
  let onExhausted = (_id, _todo, ~lastError as _) => None
}

module ShipOrderSlice = {
  let name = "ShipOrder"

  @schema
  type consumedEvent =
    | OrderPlaced({orderId: @s.matches(Reventless.DcbTag.string) string})
    | OrderShipped({orderId: @s.matches(Reventless.DcbTag.string) string})

  @schema
  type command = ShipOrder({orderId: @s.matches(Reventless.DcbTag.string) string})

  @schema
  type error = NotPlaced

  @schema
  type event = OrderShipped({orderId: @s.matches(Reventless.DcbTag.string) string})
}

module ShipOrderDecision = {
  module Spec = ShipOrderSlice
  type state = {placed: bool, shipped: bool}
  let initialState = {placed: false, shipped: false}

  let evolve = (state, event: ShipOrderSlice.consumedEvent) =>
    switch event {
    | OrderPlaced(_) => {...state, placed: true}
    | OrderShipped(_) => {...state, shipped: true}
    }

  let decide = (state, command: ShipOrderSlice.command) =>
    switch command {
    | ShipOrder({orderId}) =>
      if !state.placed {
        Error(ShipOrderSlice.NotPlaced)
      } else if state.shipped {
        Ok([])
      } else {
        Ok([ShipOrderSlice.OrderShipped({orderId: orderId})])
      }
    }
}

module OrdersViewSlice = {
  module Id = Reventless.Id.StringPure
  let name = "OrdersView"

  @schema
  type state = {orderId: string, item: string, status: string}

  @schema
  type consumedEvent =
    | OrderPlaced({orderId: string, item: string})
    | OrderShipped({orderId: string})

  let subIdConfig = None
}

module OrdersViewProjection = {
  module Spec = OrdersViewSlice
  open Reventless.Projection

  let project = ({event}: Reventless.StateViewSlice.consumed<OrdersViewSlice.consumedEvent>) =>
    switch event {
    | OrderPlaced({orderId, item}) => [
        Set(orderId, ({orderId, item, status: "Placed"}: OrdersViewSlice.state)),
      ]
    | OrderShipped({orderId}) => [Update(orderId, state => {...state, status: "Shipped"})]
    }
}

module ConfirmSlice = {
  let name = "Confirm"
  let moduleUrl = ""

  @schema
  type consumedEvent = OrderPlaced({orderId: string})

  @schema
  type outboundItem = {orderId: string}

  @schema
  type inboundCommand = unit

  let maxRetries = 1
  let targetName = None
  let sourceNames = []
  let externalSystem = None
  let capabilityNeeds = []
  let traits = []
}

module ConfirmTranslation = {
  let moduleUrl = ""

  let collect = (event, ~sourceId as _) =>
    switch event {
    | ConfirmSlice.OrderPlaced({orderId}) => [
        (orderId, ({orderId: orderId}: ConfirmSlice.outboundItem)),
      ]
    }

  let translate = async (_id, _item, ~capabilities as _) => Ok(None)
  let onExhausted = (_id, _item, ~lastError as _) => None
}

// The same automation, whose command names its field `order` where the decision
// that runs it says `orderId`: a flow that types each side's command passes.
module AutoShipByOrderSlice = {
  let name = "AutoShipByOrder"
  let moduleUrl = ""

  @schema
  type todoItem = {orderId: string}

  @schema
  type command = ShipOrder({order: string})

  let maxRetries = 3
  let targetName = "Order"
  let schedule = None
}

module AutoShipByOrderAutomation = {
  module M = Reventless.AutomationSlice.Mappings.Make(AutoShipByOrderSlice)
  module type Mapping = M.Mapping
  let moduleUrl = ""

  module FromOrders = Reventless.AutomationSlice.Mapping.Make(
    AutoShipAutomation.Orders,
    AutoShipByOrderSlice,
    {
      let collect = (event, ~sourceId as _, _ctx) =>
        switch event {
        | AutoShipAutomation.Orders.OrderPlaced({orderId}) => [
            (orderId, ({orderId: orderId}: AutoShipByOrderSlice.todoItem)),
          ]
        | OrderShipped(_) => []
        }
      let resolve = event =>
        switch event {
        | AutoShipAutomation.Orders.OrderShipped({orderId}) => Some(orderId)
        | OrderPlaced(_) => None
        }
      let reschedule = _ => []
    },
  )

  let mappings: array<module(Mapping)> = [module(FromOrders)]
  let process = (id, _todo: AutoShipByOrderSlice.todoItem, ~now as _) => Some((
    id,
    AutoShipByOrderSlice.ShipOrder({order: id}),
  ))
  let openUntil = _ => None
  let worksThrough = None
  let onExhausted = (_id, _todo, ~lastError as _) => None
}

// A reminder an hour after an order is placed, unless it ships first: the
// schedule is set by the event, keyed by the order, and its tick makes the item.
module RemindSlice = {
  let name = "Remind"
  let moduleUrl = ""

  @schema
  type todoItem = {orderId: string}

  @schema
  type command = RemindCustomer({orderId: string})

  let maxRetries = 3
  let targetName = "Order"
  let schedule = None
}

module RemindAutomation = {
  module M = Reventless.AutomationSlice.Mappings.Make(RemindSlice)
  module type Mapping = M.Mapping
  let moduleUrl = ""

  module FromClock = Reventless.AutomationSlice.Mapping.Make(
    Reventless.Clock,
    RemindSlice,
    {
      open Reventless.Clock
      let collect = (Tick({key, at}), ~sourceId as _, _ctx) => [
        (itemId(key, at), ({orderId: key}: RemindSlice.todoItem)),
      ]
      let resolve = _ => None
      let reschedule = _ => []
    },
  )

  module FromOrders = Reventless.AutomationSlice.Mapping.Make(
    AutoShipAutomation.Orders,
    RemindSlice,
    {
      let collect = (_, ~sourceId as _, _ctx) => []
      let resolve = _ => None
      let reschedule = event =>
        switch event {
        | AutoShipAutomation.Orders.OrderPlaced({orderId}) => [
            Reventless.AutomationSlice.Set({
              key: orderId,
              time: Once({moment: After(Hours(1))}),
            }),
          ]
        | OrderShipped({orderId}) => [Clear({key: orderId})]
        }
    },
  )

  let mappings: array<module(Mapping)> = [module(FromClock), module(FromOrders)]
  let process = (id, item: RemindSlice.todoItem, ~now as _) => Some((
    id,
    RemindSlice.RemindCustomer({orderId: item.orderId}),
  ))
  let openUntil = _ => None
  let worksThrough = None
  let onExhausted = (_id, _item, ~lastError as _) => None
}

// -- Step modules ------------------------------------------------------------

module Place = DecisionStep(PlaceOrderSlice, PlaceOrderDecision)
module Auto = AutomationStep(AutoShipSlice, AutoShipAutomation)
module Ship = DecisionStep(ShipOrderSlice, ShipOrderDecision)
module View = ViewStep(OrdersViewSlice, OrdersViewProjection)
module Confirm = OutboundStep(ConfirmSlice, ConfirmTranslation)
module AutoByOrder = AutomationStep(AutoShipByOrderSlice, AutoShipByOrderAutomation)
module Remind = AutomationStep(RemindSlice, RemindAutomation)

// -- Flows -------------------------------------------------------------------

describe("Order flow (single plugin)", () => {
  test(
    "place → auto-ship → ship → view Shipped → confirmation fired",
    ~tells="An order ships",
    () =>
      start
      ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
      ->Place.thenEvents([PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"})])
      ->Auto.whenReacts
      ->Auto.thenIssuesCommand(AutoShipSlice.ShipOrder({orderId: "o1"}))
      ->Ship.whenIssued
      ->Ship.thenEvents([ShipOrderSlice.OrderShipped({orderId: "o1"})])
      ->View.thenRow("o1", {OrdersViewSlice.orderId: "o1", item: "book", status: "Shipped"})
      ->Confirm.thenOutbound([("o1", {ConfirmSlice.orderId: "o1"})]),
  )

  test("automation does not re-issue ShipOrder once the order is shipped", () =>
    start
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Auto.whenReacts
    ->Auto.thenIssuesNoCommand
  )

  test("re-placing the same order is rejected", () =>
    start
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.thenError(AlreadyPlaced)
  )

  test("a second, different order is not blocked by the first (DCB tag isolation)", () =>
    start
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.thenEvent(PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"}))
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o2", item: "pen"}))
    ->Place.thenEvent(PlaceOrderSlice.OrderPlaced({orderId: "o2", item: "pen"}))
  )

  test("shipping one order leaves a sibling order Placed", () =>
    start
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o2", item: "pen"}))
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->View.thenRow("o1", {OrdersViewSlice.orderId: "o1", item: "book", status: "Shipped"})
    ->View.thenRow("o2", {OrdersViewSlice.orderId: "o2", item: "pen", status: "Placed"})
  )
})

// -- A failure names its step ------------------------------------------------

describe("a flow that fails at its sixth step", () => {
  let failed = async () =>
    (
      await start
      ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
      ->Place.thenEvents([PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"})])
      ->Auto.whenReacts
      ->Auto.thenIssuesCommand(AutoShipSlice.ShipOrder({orderId: "o1"}))
      ->Ship.whenIssued
      // Wrong on purpose: the order shipped is o1.
      ->Ship.thenEvent(ShipOrderSlice.OrderShipped({orderId: "o2"}))
      ->View.thenRow("o1", {OrdersViewSlice.orderId: "o1", item: "book", status: "Placed"})
      ->Confirm.thenOutbound([("o1", {ConfirmSlice.orderId: "o1"})])
    )->outcomeOf

  let mismatchOf = async () =>
    switch await failed() {
    | Error(m) => m
    | Ok() => JsError.throwWithMessage("the flow was meant to fail")
    }

  JestGlobals.testPromise("the mismatch carries the step, not a later one", async () => {
    let m = await mismatchOf()
    JestGlobals.expect(Outcome.stepOf(m))->JestGlobals.toEqual(
      Some({
        Outcome.number: 6,
        total: 8,
        verb: "thenEvent",
        part: {Outcome.kind: Decision, name: "ShipOrder"},
      }),
    )
  })

  JestGlobals.testPromise("the hint names the step and points at its part", async () => {
    let hint = Hint.forMismatch(~slice="Flow", await mismatchOf())
    JestGlobals.expect(hint.locus)->JestGlobals.toBe("ShipOrder.decide")
    JestGlobals.expect(
      hint->Hint.format->String.startsWith("At step 6 of 8, ShipOrder.thenEvent.\n"),
    )->JestGlobals.toBe(true)
  })

  JestGlobals.testPromise("the JSON hint carries the step", async () => {
    let json = Hint.forMismatch(~slice="Flow", await mismatchOf())->Hint.toJson
    JestGlobals.expect(
      JSON.stringify(
        json,
      )->String.includes(`"step":{"number":6,"total":8,"verb":"thenEvent","part":{"kind":"Decision","name":"ShipOrder"}}`),
    )->JestGlobals.toBe(true)
  })

  JestGlobals.testPromise("jest's failure message says the step", async () => {
    let outcome = await failed()
    let message = switch JestBind.assertOutcome(~slice="Flow", outcome) {
    | () => ""
    | exception JsExn(e) => e->JsExn.message->Option.getOr("")
    }
    JestGlobals.expect(
      message->String.includes("At step 6 of 8, ShipOrder.thenEvent."),
    )->JestGlobals.toBe(true)
  })

  JestGlobals.testPromise("a part that throws fails at the step it was thrown in", async () => {
    let outcome = await run(
      () =>
        start
        ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
        ->Place.thenEvent(PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"}))
        ->(
          async flowP => {
            let _ = await flowP->enter(~verb="whenReacts")
            JsError.throwWithMessage("Todo: what it acts on")
          }
        ),
    )
    JestGlobals.expect(
      switch outcome {
      | Error(Throw({error, ?step})) => Some((error, step->Option.map(s => (s.number, s.verb))))
      | _ => None
      },
    )->JestGlobals.toEqual(Some(("Todo: what it acts on", Some((3, "whenReacts")))))
  })

  JestGlobals.testPromise("a flow that passes has no step to name", async () => {
    let outcome = (
      await start
      ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
      ->Place.thenEvent(PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"}))
    )->outcomeOf
    JestGlobals.expect(outcome)->JestGlobals.toEqual(Outcome.pass)
  })
})

// -- What was sent is what runs ----------------------------------------------

let failureOf = async (flowP: flow) =>
  switch (await flowP)->outcomeOf {
  | Error(m) => Some(m)
  | Ok() => None
  }

let placed = () =>
  start
  ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
  ->Place.thenEvent(PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"}))

describe("a command sent by one part and run by the next", () => {
  JestGlobals.testPromise("typed twice, each side to its own type, it passes", async () => {
    let failure = await placed()
    ->AutoByOrder.whenReacts
    ->AutoByOrder.thenIssuesCommand(AutoShipByOrderSlice.ShipOrder({order: "o1"}))
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Ship.thenEvent(ShipOrderSlice.OrderShipped({orderId: "o1"}))
    ->failureOf
    JestGlobals.expect(failure)->JestGlobals.toEqual(None)
  })

  JestGlobals.testPromise("run as sent, the field the decision cannot read fails it", async () => {
    let failure = await placed()
    ->AutoByOrder.whenReacts
    ->AutoByOrder.thenIssuesCommand(AutoShipByOrderSlice.ShipOrder({order: "o1"}))
    ->Ship.whenIssued
    ->Ship.thenEvent(ShipOrderSlice.OrderShipped({orderId: "o1"}))
    ->failureOf
    switch failure {
    | Some(TranslateError({actual: Some(reason), ?step})) => {
        JestGlobals.expect(
          reason->String.startsWith(`ShipOrder cannot read {"TAG":"ShipOrder","order":"o1"}`),
        )->JestGlobals.toBe(true)
        JestGlobals.expect(step->Option.map(s => s.verb))->JestGlobals.toEqual(Some("whenIssued"))
      }
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })

  JestGlobals.testPromise("~only past what was sent fails, naming how many were", async () => {
    let failure = await placed()->Auto.whenReacts->Ship.whenIssued(~only=2)->failureOf
    switch failure {
    | Some(TranslateError({actual: Some(reason)})) =>
      JestGlobals.expect(reason)->JestGlobals.toBe("~only=2, but 1 command(s) were sent")
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })

  JestGlobals.testPromise("nothing sent is nothing to run", async () => {
    let failure = await start->Ship.whenIssued->failureOf
    switch failure {
    | Some(TranslateError({actual: Some(reason)})) =>
      JestGlobals.expect(reason)->JestGlobals.toBe("the step before sent no command")
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })
})

// -- The expectations a flow lacked ------------------------------------------

describe("what a flow can expect besides whole events and rows", () => {
  test("a decision that records nothing", () =>
    placed()
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Ship.thenNoEvent
  )

  test("a decision that did not refuse, its events not compared", () =>
    placed()->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))->Ship.thenAccepted
  )

  test("no row for an order never placed", () => placed()->View.thenNoRow("o9"))

  test("some fields of the row", () =>
    placed()->View.thenRowShows("o1", row => {"status": row.status}, {"status": "Placed"})
  )

  JestGlobals.testPromise("a field picked and wrong fails, showing what was picked", async () => {
    let failure = await placed()
    ->View.thenRowShows("o1", row => {"status": row.status}, {"status": "Shipped"})
    ->failureOf
    switch failure {
    | Some(StateMismatch({key, expected, actual})) => {
        JestGlobals.expect(key)->JestGlobals.toBe("o1")
        JestGlobals.expect(expected->Option.map(j => JSON.stringify(j)))->JestGlobals.toEqual(
          Some(`[{"status":"Shipped"}]`),
        )
        JestGlobals.expect(actual->Option.map(j => JSON.stringify(j)))->JestGlobals.toEqual(
          Some(`[{"status":"Placed"}]`),
        )
      }
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })

  JestGlobals.testPromise("thenAccepted fails on a refusal", async () => {
    let failure = await start
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Ship.thenAccepted
    ->failureOf
    JestGlobals.expect(failure->Option.map(Outcome.kindName))->JestGlobals.toEqual(
      Some("ErrorMismatch"),
    )
  })
})

// -- A flow keeps time -------------------------------------------------------

let placedAtNine = () =>
  start->Place.whenCommand(
    ~at="2026-03-02T09:00:00Z",
    PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}),
  )

describe("a flow keeps time", () => {
  test("a schedule an event set fires an hour later, and not before", () =>
    placedAtNine()
    ->Remind.whenTimePasses(~until="2026-03-02T09:59:00Z")
    ->Remind.thenIssuesNoCommand
    ->Remind.whenTimePasses(~until="2026-03-02T10:00:00Z")
    ->Remind.thenIssuesCommand(RemindSlice.RemindCustomer({orderId: "o1"}))
    // Once only: it does not fire again.
    ->Remind.whenTimePasses(~until="2026-03-03T10:00:00Z")
    ->Remind.thenIssuesNoCommand
  )

  test("an event that clears the schedule before it is due stops it", () =>
    placedAtNine()
    ->Ship.whenCommand(~at="2026-03-02T09:30:00Z", ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Remind.whenTimePasses(~until="2026-03-02T11:00:00Z")
    ->Remind.thenIssuesNoCommand
  )

  JestGlobals.testPromise("time only moves forward", async () => {
    let failure = await placedAtNine()
    ->Ship.whenCommand(~at="2026-03-02T08:00:00Z", ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->failureOf
    switch failure {
    | Some(Throw({error, ?step})) => {
        JestGlobals.expect(
          error,
        )->JestGlobals.toBe(`~at="2026-03-02T08:00:00Z" is before the flow's time, 2026-03-02T09:00:00Z: time only moves forward`)
        JestGlobals.expect(step->Option.map(s => s.number))->JestGlobals.toEqual(Some(2))
      }
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })
})

// -- Read and acted as a person ----------------------------------------------

describe("a flow's caller", () => {
  test("a signed-out caller reads no row of a view that wants a signed-in one", () =>
    placed()->asCaller(Caller.anonymous)->View.thenNoRow("o1")
  )

  JestGlobals.testPromise("a signed-in caller reads the row", async () => {
    let failure = await placed()->asCaller(Caller.owner("c1"))->View.thenNoRow("o1")->failureOf
    JestGlobals.expect(failure->Option.map(Outcome.kindName))->JestGlobals.toEqual(
      Some("StateMismatch"),
    )
  })

  test("a signed-out caller's command is refused before its decision runs", () =>
    start
    ->asCaller(Caller.anonymous)
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.thenForbidden
    // Refused, so nothing was recorded: the row is not there.
    ->View.thenNoRow("o1")
  )

  JestGlobals.testPromise("thenForbidden fails when the command was decided", async () => {
    let failure = await start
    ->asCaller(Caller.owner("c1"))
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.thenForbidden
    ->failureOf
    JestGlobals.expect(failure->Option.map(Outcome.kindName))->JestGlobals.toEqual(
      Some("ErrorMismatch"),
    )
  })
})

// -- What reacts reacts once -------------------------------------------------

// The order's parts, as a plugin's generated `Flow` module lists them.
let orderParts: parts = {
  reacting: [Auto.reacting, AutoByOrder.reacting],
  deciding: [Place.deciding, Ship.deciding],
}
let shippingParts: parts = {reacting: [Auto.reacting], deciding: [Place.deciding, Ship.deciding]}

describe("a reaction step called twice", () => {
  test("reports only what is new since that automation's last step", () =>
    placed()
    ->Auto.whenReacts
    ->Auto.thenIssuesCommand(AutoShipSlice.ShipOrder({orderId: "o1"}))
    ->Auto.whenReacts
    ->Auto.thenIssuesNoCommand
  )
})

describe("nothing else reacts", () => {
  JestGlobals.testPromise(
    "an automation the flow did not name, that would send, fails it",
    async () => {
      let failure = await placed()
      ->Auto.whenReacts
      ->Auto.thenIssuesCommand(AutoShipSlice.ShipOrder({orderId: "o1"}))
      ->thenNothingElseReacts([orderParts])
      ->failureOf
      switch failure {
      | Some(PublishedActionsMismatch({actual})) =>
        JestGlobals.expect(actual->Array.map(j => JSON.stringify(j)))->JestGlobals.toEqual([
          `{"reacts":"AutoShipByOrder","sends":{"TAG":"ShipOrder","order":"o1"}}`,
        ])
      | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
      }
    },
  )

  test("with both named, nothing else reacts", () =>
    placed()
    ->Auto.whenReacts
    ->Auto.thenIssuesCommand(AutoShipSlice.ShipOrder({orderId: "o1"}))
    ->AutoByOrder.whenReacts
    ->AutoByOrder.thenIssuesCommand(AutoShipByOrderSlice.ShipOrder({order: "o1"}))
    ->thenNothingElseReacts([orderParts])
  )
})

describe("the app does the rest", () => {
  test("the automation ships the order and the decision records it", () =>
    placed()
    ->whenSettled([shippingParts])
    ->View.thenRow("o1", {OrdersViewSlice.orderId: "o1", item: "book", status: "Shipped"})
    ->thenNothingElseReacts([shippingParts])
  )

  JestGlobals.testPromise("a command no decision reads stops it, named", async () => {
    let failure = await placed()->whenSettled([orderParts])->failureOf
    switch failure {
    | Some(TranslateError({actual: Some(reason)})) =>
      JestGlobals.expect(
        reason,
      )->JestGlobals.toBe(`no decision reads {"TAG":"ShipOrder","order":"o1"}`)
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })
})

// -- A flow starts after another ---------------------------------------------

describe("a flow that starts after another", () => {
  test("an order is placed", () => placed())

  test("it is shipped, on the record the placing left", () =>
    after("an order is placed")
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Ship.thenEvent(ShipOrderSlice.OrderShipped({orderId: "o1"}))
  )

  // A failing flow, kept out of jest's list so that it fails only here.
  flows->Dict.set("an order placed twice", () =>
    placed()
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Place.thenEvent(PlaceOrderSlice.OrderPlaced({orderId: "o1", item: "book"}))
  )

  JestGlobals.testPromise("after a failing flow, it is not run, and says so", async () => {
    let failure = await after("an order placed twice")
    ->Ship.whenCommand(ShipOrderSlice.ShipOrder({orderId: "o1"}))
    ->Ship.thenEvent(ShipOrderSlice.OrderShipped({orderId: "o1"}))
    ->failureOf
    switch failure {
    | Some(Throw({error, ?step})) => {
        JestGlobals.expect(
          error,
        )->JestGlobals.toBe(`not run: the flow it starts after, "an order placed twice", failed`)
        // Not a step of its own: nothing it did failed.
        JestGlobals.expect(step)->JestGlobals.toEqual(None)
      }
    | other => JestGlobals.expect(other)->JestGlobals.toEqual(None)
    }
  })

  JestGlobals.testPromise("after a title no flow has, it is not run", async () => {
    let failure = await after("no such flow")->failureOf
    JestGlobals.expect(failure->Option.map(Outcome.kindName))->JestGlobals.toEqual(Some("Throw"))
  })
})

// -- What the platform fills in ----------------------------------------------
//
// A decision whose command records when it was sent (`RequestOrigin.sentAt`)
// takes that moment from the platform: an automation's or a way in's command
// never carries it. Read as it was sent, such a command was refused by the flow
// as one its decision cannot read, though the platform runs it.

module ShipAtSlice = {
  let name = "ShipAt"

  @schema
  type consumedEvent =
    | OrderPlaced({orderId: @s.matches(Reventless.DcbTag.string) string})
    | OrderShippedAt({orderId: @s.matches(Reventless.DcbTag.string) string, shippedAt: string})

  @schema
  type command =
    | ShipOrder({
        orderId: @s.matches(Reventless.DcbTag.string) string,
        shippedAt: @s.matches(Reventless.RequestOrigin.sentAt) Reventless.DateTime.t,
      })

  @schema
  type error = NotPlaced

  @schema
  type event =
    OrderShippedAt({orderId: @s.matches(Reventless.DcbTag.string) string, shippedAt: string})
}

module ShipAtDecision = {
  module Spec = ShipAtSlice
  type state = {placed: bool}
  let initialState = {placed: false}

  let evolve = (_state, event: ShipAtSlice.consumedEvent) =>
    switch event {
    | OrderPlaced(_) | OrderShippedAt(_) => {placed: true}
    }

  let decide = (state, command: ShipAtSlice.command) =>
    switch command {
    | ShipOrder({orderId, shippedAt}) =>
      state.placed
        ? Ok([ShipAtSlice.OrderShippedAt({orderId, shippedAt})])
        : Error(ShipAtSlice.NotPlaced)
    }
}

module ShipAt = DecisionStep(ShipAtSlice, ShipAtDecision)

describe("a command the platform stamps with the moment it was sent", () => {
  test("is run with the flow's time where its sender left the moment out", () =>
    start
    ->Place.whenCommand(PlaceOrderSlice.PlaceOrder({orderId: "o1", item: "book"}))
    ->Auto.whenReacts(~at="2027-03-12T09:30:00Z")
    ->Auto.thenIssuesCommand(AutoShipSlice.ShipOrder({orderId: "o1"}))
    ->ShipAt.whenIssued
    ->ShipAt.thenEvent(
      ShipAtSlice.OrderShippedAt({orderId: "o1", shippedAt: "2027-03-12T09:30:00Z"}),
    )
  )
})
