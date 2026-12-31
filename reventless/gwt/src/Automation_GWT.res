open ReventlessCore

// The current time when a scenario fixes none, from Effect's Clock.
let clockNow = () => Clock.currentTimeMillis->Effect.runSync
let nowOr = now =>
  switch now {
  | Some(now) => now
  | None => clockNow()
  }

// Minimal inline spec for AutomationSlice — mirrors the pattern used by
// the other GWT DSLs so sury-ppx processes the @schema attributes in this
// compilation unit.
module type SliceSpec = {
  let name: string

  @schema
  type consumedEvent

  @schema
  type todoItem

  @schema
  type command

  let collect: consumedEvent => array<(string, todoItem)>
  let resolve: consumedEvent => option<string>
  let process: (string, todoItem, ~now: float) => option<(string, command)>
}

/** The view a slice works through, as a scenario builds its rows: its row, the key the
    rows are kept by, and the events it reads. Declared inline so sury-ppx processes
    `@schema` here. */
module type ViewSpec = {
  @schema
  type state

  module Id: Reventless.Id.T

  @schema
  type consumedEvent
}

/** The source of an event only a view reads (`viewEvent`): no mapping has it. */
let viewSource = "view"

module type T = {
  module Spec: SliceSpec

  let describe: (string, unit => unit) => unit
  let test: (string, unit => Outcome.outcome) => unit

  // Scenario state — after a sweep, the pipeline carries pending todos plus
  // the commands emitted by process(). `andThenEvents` drains resolved todos.
  type scenario = {
    todos: array<(string, Spec.todoItem)>,
    commands: array<(string, Spec.command)>,
  }

  // Unit combinators — collect
  let givenEvent: Spec.consumedEvent => Spec.consumedEvent
  // A stored event of an old version, as raw JSON, read through the plugin's versions;
  // from the slices' log unless `source` says otherwise.
  let storedEvent: (
    ~source: Reventless.EventVersions.source=?,
    ~version: int,
    string,
  ) => Spec.consumedEvent
  let whenCollect: Spec.consumedEvent => array<(string, Spec.todoItem)>
  let thenTodos: (array<(string, Spec.todoItem)>, array<(string, Spec.todoItem)>) => Outcome.outcome

  // Unit combinators — resolve
  let whenResolve: Spec.consumedEvent => option<string>
  let thenResolved: (option<string>, option<string>) => Outcome.outcome

  // Unit combinators — process
  let givenTodo: (string, Spec.todoItem) => (string, Spec.todoItem)
  let whenProcess: ((string, Spec.todoItem), ~now: float=?) => option<(string, Spec.command)>
  let thenCommand: (option<(string, Spec.command)>, string, Spec.command) => Outcome.outcome
  let thenNoCommand: option<(string, Spec.command)> => Outcome.outcome

  // Scenario combinators — full sweep
  let givenEvents: array<Spec.consumedEvent> => array<Spec.consumedEvent>
  let whenSweep: (array<Spec.consumedEvent>, ~now: float=?) => scenario
  let thenCommands: (scenario, array<(string, Spec.command)>) => Outcome.outcome
  let andThenEvents: (scenario, array<Spec.consumedEvent>) => scenario
  let thenScenarioTodos: (scenario, array<(string, Spec.todoItem)>) => Outcome.outcome
}

/** Deprecated: takes an adapter module that flattens one mapping. Use
    `FromSlice`, which takes the slice as written; this goes one release after
    the examples have moved. */
module Make = (Spec: SliceSpec): (T with module Spec = Spec) => {
  module Spec = Spec

  let describe = JestBind.describe
  let test = (name, body) => JestBind.test(~slice=Spec.name, name, body)

  type scenario = {
    todos: array<(string, Spec.todoItem)>,
    commands: array<(string, Spec.command)>,
  }

  let encTodo = (t: Spec.todoItem) => t->Message.encode(Spec.todoItemSchema)
  let encTodos = (arr: array<(string, Spec.todoItem)>) =>
    arr->Array.map(((id, t)) => (id, encTodo(t)))
  let encCommand = (c: Spec.command) => c->Message.encode(Spec.commandSchema)

  // Unit: collect
  let givenEvent = e => e
  let storedEvent = (~source=Reventless.EventVersions.Slices, ~version, json) =>
    Stored_GWT.event(Spec.consumedEventSchema, ~source, ~version, json)
  let whenCollect = e => e->Spec.collect
  let thenTodos = (actual, expected) =>
    if actual == expected {
      Outcome.pass
    } else {
      Outcome.fail(
        TodoMismatch({
          expected: encTodos(expected),
          actual: encTodos(actual),
        }),
      )
    }

  // Unit: resolve
  let whenResolve = e => e->Spec.resolve
  let thenResolved = (actual, expected) =>
    if actual == expected {
      Outcome.pass
    } else {
      let asPair = opt =>
        switch opt {
        | Some(id) => [(id, JSON.Encode.null)]
        | None => []
        }
      Outcome.fail(
        TodoMismatch({
          expected: asPair(expected),
          actual: asPair(actual),
        }),
      )
    }

  // Unit: process
  let givenTodo = (id, todo) => (id, todo)
  let whenProcess = ((id, todo), ~now=?) => Spec.process(id, todo, ~now=nowOr(now))
  let thenCommand = (actual, expectedId, expectedCmd) =>
    switch actual {
    | Some((id, cmd)) if id == expectedId && cmd == expectedCmd => Outcome.pass
    | Some((id, cmd)) =>
      let obj = (rid, rcmd) => {
        let d = Dict.make()
        d->Dict.set("id", JSON.Encode.string(rid))
        d->Dict.set("command", encCommand(rcmd))
        JSON.Encode.object(d)
      }
      Outcome.fail(
        EventsMismatch({
          expected: [obj(expectedId, expectedCmd)],
          actual: [obj(id, cmd)],
        }),
      )
    | None =>
      let obj = (rid, rcmd) => {
        let d = Dict.make()
        d->Dict.set("id", JSON.Encode.string(rid))
        d->Dict.set("command", encCommand(rcmd))
        JSON.Encode.object(d)
      }
      Outcome.fail(
        EventsMismatch({
          expected: [obj(expectedId, expectedCmd)],
          actual: [],
        }),
      )
    }
  let thenNoCommand = actual =>
    switch actual {
    | None => Outcome.pass
    | Some((id, cmd)) =>
      let obj = {
        let d = Dict.make()
        d->Dict.set("id", JSON.Encode.string(id))
        d->Dict.set("command", encCommand(cmd))
        JSON.Encode.object(d)
      }
      Outcome.fail(NoEventExpected({actual: [obj]}))
    }

  // Scenario: full sweep
  let givenEvents = es => es
  let whenSweep = (events, ~now=?) => {
    let now = nowOr(now)
    // Build the todo list by running collect, then drain any items that are
    // completed by resolve in the same input stream.
    let collected = events->Array.map(e => e->Spec.collect)->Array.flat
    let resolvedIds = events->Array.filterMap(e => e->Spec.resolve)
    let pending = collected->Array.filter(((id, _)) => !Array.includes(resolvedIds, id))

    // Process each pending todo to produce commands.
    let commands = pending->Array.filterMap(((id, todo)) => Spec.process(id, todo, ~now))

    {todos: pending, commands}
  }

  let thenCommands = (scenario, expected) =>
    if scenario.commands == expected {
      Outcome.pass
    } else {
      let toJsonPairs = arr =>
        arr->Array.map(((id, cmd)) => {
          let d = Dict.make()
          d->Dict.set("id", JSON.Encode.string(id))
          d->Dict.set("command", encCommand(cmd))
          JSON.Encode.object(d)
        })
      Outcome.fail(
        EventsMismatch({
          expected: toJsonPairs(expected),
          actual: toJsonPairs(scenario.commands),
        }),
      )
    }

  let andThenEvents = (scenario, events) => {
    let resolvedIds = events->Array.filterMap(e => e->Spec.resolve)
    let remaining = scenario.todos->Array.filter(((id, _)) => !Array.includes(resolvedIds, id))
    {...scenario, todos: remaining}
  }

  let thenScenarioTodos = (scenario, expected) => thenTodos(scenario.todos, expected)
}

// The slice as written: its `Spec` and its `_Automation` body, with every
// mapping, `process` and `onExhausted`. Per-source verbs come from
// `Mapping(M)`, because a mapping's event type is hidden inside `mappings`.
module FromSlice = (
  Spec: Reventless.AutomationSlice.Spec,
  Automation: Reventless.AutomationSlice.Automation with module Spec := Spec,
) => {
  module Route = AutomationSlice_Route.Make(Spec, Automation)

  let describe = JestBind.describe
  let test = (name, body) => JestBind.test(~slice=Spec.name, name, body)

  let testContext: Reventless.AutomationSlice.context = {
    environment: "test",
    platformName: "test",
    pluginName: "test",
    sliceName: Spec.name,
  }

  /** A source event as the runtime receives it: encoded, addressed by its
      source's name, and recorded at a time when the scenario gives one. Built
      with `Mapping(M).event`. */
  type sourced = {
    sourceName: string,
    sourceId: string,
    payload: JSON.t,
    recordedAt: option<float>,
    /** The version it was stored at, for a stored event of an old one. */
    version?: int,
  }

  let withRecordedAt = (context: Reventless.AutomationSlice.context, recordedAt) =>
    recordedAt->Option.mapOr(context, recordedAt => {...context, recordedAt})

  type scenario = {
    todos: array<(string, Spec.todoItem)>,
    commands: array<(string, Spec.command)>,
    /** The slice's schedule rows after the events, by key. */
    schedules: dict<AutomationSlice_Schedules.row>,
    /** Each open item's targets sent a command so far, by item id: a later sweep sends
        them nothing, as the runtime does once they answer. */
    answered: array<(string, string)>,
    /** The rows of the view the slice works through, as the scenario's events built them:
        by the row's key, each encoded with the view's schema. Empty for a slice that works
        through no view. */
    view: dict<array<JSON.t>>,
  }

  /** Folds one event into the view's rows where the view reads it (`View(V, P)`). */
  type fold = (dict<array<JSON.t>>, sourced) => unit

  /** The view the test builds from its events, once it includes `View(V, P)`: every sweep
      and every later event is folded through it. */
  let viewFold: ref<option<fold>> = ref(None)

  module type Rows = Reventless.AutomationSlice.WorksThrough
    with type item = Spec.todoItem
    and type command = Spec.command

  /** Whether the item is still open at `now`: an item with no time always is. */
  let isOpen = (item, ~now) => Automation.openUntil(item)->Option.mapOr(true, until => now < until)

  /** What one item sends at a sweep: `process`'s command, or one per given row that
      matches the item, each target once and none already `answered`. Rows are matched
      on `rowsWhere` as the runtime reads them. */
  let sendsOf = ((id, item), ~now, ~rows, ~answered) => {
    let wanted = switch Automation.worksThrough {
    | None => Automation.process(id, item, ~now)->Option.mapOr([], c => [c])
    | Some(module(W: Rows)) =>
      let holds = (row, (field, value)) =>
        row
        ->JSON.Decode.object
        ->Option.flatMap(d => d->Dict.get(field))
        ->Option.flatMap(JSON.Decode.string) == Some(value)
      let where = W.rowsWhere->Array.map(((field, value)) => (field, value(item)))
      let matching =
        rows
        ->Array.filter(row => where->Array.every(pair => holds(row, pair)))
        ->Array.map(row => row->Message.decode(W.rowSchema))
      W.processRows(id, item, matching, ~now)
    }
    let seen = []
    wanted->Array.filter(((target, _)) =>
      if seen->Array.includes(target) || answered->Array.some(((i, t)) => i == id && t == target) {
        false
      } else {
        seen->Array.push(target)
        true
      }
    )
  }
  let sweepTodos = (todos, ~now, ~rows, ~answered) => {
    let open_ = todos->Array.filter(((_, item)) => isOpen(item, ~now))
    let sent = open_->Array.map(todo => (todo, sendsOf(todo, ~now, ~rows, ~answered)))
    (
      sent->Array.flatMap(((_, sends)) => sends),
      answered->Array.concat(
        sent->Array.flatMap((((id, _), sends)) => sends->Array.map(((target, _)) => (id, target))),
      ),
    )
  }

  let encTodos = (arr: array<(string, Spec.todoItem)>) =>
    arr->Array.map(((id, t)) => (id, t->Message.encode(Spec.todoItemSchema)))
  let encPair = ((id, cmd): (string, Spec.command)) => {
    let d = Dict.make()
    d->Dict.set("id", JSON.Encode.string(id))
    d->Dict.set("command", cmd->Message.encode(Spec.commandSchema))
    JSON.Encode.object(d)
  }

  let thenTodos = (actual, expected) =>
    actual == expected
      ? Outcome.pass
      : Outcome.fail(TodoMismatch({expected: encTodos(expected), actual: encTodos(actual)}))

  let thenResolved = (actual: option<string>, expected: option<string>) => {
    let asPair = opt => opt->Option.mapOr([], id => [(id, JSON.Encode.null)])
    actual == expected
      ? Outcome.pass
      : Outcome.fail(TodoMismatch({expected: asPair(expected), actual: asPair(actual)}))
  }

  // Unit: process and abandonment
  let givenTodo = (id: string, item: Spec.todoItem) => (id, item)
  let whenProcess = ((id, item), ~now=?) => Automation.process(id, item, ~now=nowOr(now))
  let whenExhausted = ((id, item), ~lastError=?) => Automation.onExhausted(id, item, ~lastError)
  let thenCommand = (actual, expectedId, expectedCmd) =>
    switch actual {
    | Some((id, cmd)) if id == expectedId && cmd == expectedCmd => Outcome.pass
    | actual =>
      Outcome.fail(
        EventsMismatch({
          expected: [encPair((expectedId, expectedCmd))],
          actual: actual->Option.mapOr([], p => [encPair(p)]),
        }),
      )
    }
  let thenNoCommand = actual =>
    switch actual {
    | None => Outcome.pass
    | Some(p) => Outcome.fail(NoEventExpected({actual: [encPair(p)]}))
    }

  // Scenario: a sweep routes each event in turn, as phase 1 does, so to-dos keep
  // the order the events produced them.
  let givenEvents = (es: array<sourced>) => es
  /** The events happened at `time`: each one the scenario gave no time of its
      own is recorded then. A sweep given no `~now` runs at the latest of them. */
  let atTime = (events: array<sourced>, time) =>
    events->Array.map(e => e.recordedAt->Option.isSome ? e : {...e, recordedAt: Some(time)})
  let latestRecorded = (events: array<sourced>) =>
    events->Array.reduce(None, (latest, e) =>
      switch (latest, e.recordedAt) {
      | (Some(l), Some(r)) => Some(Math.max(l, r))
      | (None, r) => r
      | (l, None) => l
      }
    )
  let routeEach = (events: array<sourced>, context) =>
    events->Array.map(e => (
      e,
      Route.route(
        e.payload,
        ~sourceName=e.sourceName,
        ~sourceId=e.sourceId,
        ~version=e.version,
        context->withRecordedAt(e.recordedAt),
      ),
    ))
  let routeAll = (events: array<sourced>, context) =>
    routeEach(events, context)->Array.flatMap(((_, routed)) => routed)

  /** Folds the events' `reschedule` into the rows as the runtime does; a tick
      removes the once-only schedule it fired. A time that cannot fire changes
      nothing, as at run time. */
  let foldSchedules = (
    rows,
    routedEvents: array<(sourced, array<AutomationSlice_Route.routed<Spec.todoItem>>)>,
    ~now,
  ) =>
    routedEvents->Array.forEach(((e, routed)) => {
      let recordedAt = e.recordedAt->Option.getOr(now)
      routed->Array.forEach(r =>
        r.rescheduled->Array.forEach(
          change => {
            let _ = rows->AutomationSlice_Schedules.apply(change, ~setBy="scenario", ~recordedAt)
          },
        )
      )
      if e.sourceName == Reventless.Clock.name {
        rows->AutomationSlice_Schedules.fired(~key=e.sourceId)
      }
    })

  // The declared time is in the rows before any event, as a deploy put it there.
  let declaredRows = (~now) => {
    let rows = Dict.make()
    rows->AutomationSlice_Schedules.declare(Spec.schedule, ~now)
    rows
  }
  /** Adds routed events to the to-do list as the runtime does: the first writer of an
      id wins, and a resolve completes only a row that already exists. */
  let collectInto = (
    todos: array<(string, Spec.todoItem)>,
    routed: array<AutomationSlice_Route.routed<Spec.todoItem>>,
  ) => {
    let rows = todos->Array.map(((id, item)) => (id, item, ref(false)))
    routed->Array.forEach(r => {
      r.collected->Array.forEach(((id, item)) =>
        if !(rows->Array.some(((seen, _, _)) => seen == id)) {
          rows->Array.push((id, item, ref(false)))
        }
      )
      r.resolved->Option.forEach(id =>
        rows->Array.forEach(
          ((seen, _, done)) =>
            if seen == id {
              done := true
            },
        )
      )
    })
    rows->Array.filterMap(((id, item, done)) => done.contents ? None : Some((id, item)))
  }
  /** The rows a sweep is handed: every row the view holds, in the order they came. */
  let rowsIn = (view: dict<array<JSON.t>>) => view->Dict.valuesToArray->Array.flat
  let sweep = (
    routed: array<AutomationSlice_Route.routed<Spec.todoItem>>,
    ~now,
    ~schedules=declaredRows(~now),
    ~view=Dict.make(),
  ) => {
    let todos = collectInto([], routed)
    let (commands, answered) = sweepTodos(todos, ~now, ~rows=rowsIn(view), ~answered=[])
    {todos, commands, schedules, answered, view}
  }
  /** The view's rows after `events`, each folded in the order given. */
  let foldView = (view: dict<array<JSON.t>>, events: array<sourced>) => {
    let view = view->Dict.copy
    viewFold.contents->Option.forEach(fold => events->Array.forEach(e => fold(view, e)))
    view
  }
  let sweepWith = (events, ~context, ~now) => {
    let now = switch (now, latestRecorded(events)) {
    | (Some(now), _) | (None, Some(now)) => now
    | (None, None) => clockNow()
    }
    let routedEvents = routeEach(events, context)
    let schedules = declaredRows(~now)
    schedules->foldSchedules(routedEvents, ~now)
    sweep(
      routedEvents->Array.flatMap(((_, routed)) => routed),
      ~now,
      ~schedules,
      ~view=foldView(Dict.make(), events),
    )
  }
  let laterSweepWith = (scenario, ~now) => {
    let todos = scenario.todos->Array.filter(((_, item)) => isOpen(item, ~now))
    let (commands, answered) = sweepTodos(
      todos,
      ~now,
      ~rows=rowsIn(scenario.view),
      ~answered=scenario.answered,
    )
    {...scenario, todos, commands, answered}
  }
  let hasView = () => viewFold.contents->Option.isSome
  /** A slice that works through a view is swept with the rows its events build, which
      only a test that includes `View(V, P)` knows how to. */
  let needsView = () =>
    switch (Automation.worksThrough, viewFold.contents) {
    | (Some(_), None) =>
      JsError.throwWithMessage(
        `${Spec.name} works through a view: include View(<View>, <View>_Projection) in its test, so the given events build the rows a sweep is handed.`,
      )
    | _ => ()
    }
  /** The events, then a sweep at `now`. */
  let whenSweep = (events, ~context=testContext, ~now=?) => {
    needsView()
    sweepWith(events, ~context, ~now)
  }
  /** A later sweep at `now`: the items still open send to the targets they have not sent
      to, with the rows the events so far built, and `commands` holds this sweep's alone. */
  let andThenSweep = (scenario, ~now) => {
    needsView()
    laterSweepWith(scenario, ~now)
  }
  /** A tick from one of the slice's schedules, as the `Clock` source delivers it:
      `key` defaults to the declared schedule's. */
  let tick = (~key=Reventless.Clock.defaultKey, at) => {
    sourceName: Reventless.Clock.name,
    sourceId: key,
    payload: Reventless.Clock.Tick({key, at})->Message.encode(Reventless.Clock.eventSchema),
    recordedAt: Some(at),
  }
  /** The given events, then a tick at `at`, swept at `at`: what the slice does when its
      schedule comes due. A tick delivered twice makes one item. */
  let whenTick = (events, ~key=?, ~at, ~context=testContext) => {
    needsView()
    sweepWith(events->Array.concat([tick(~key?, at)]), ~context, ~now=Some(at))
  }
  let thenCommands = (scenario, expected) =>
    scenario.commands == expected
      ? Outcome.pass
      : Outcome.fail(
          EventsMismatch({
            expected: expected->Array.map(encPair),
            actual: scenario.commands->Array.map(encPair),
          }),
        )
  /** Events after the act, applied as they come: they open and resolve items, change the
      schedules and build the view's rows further, for the next sweep or expectation. */
  let andThenEvents = (scenario, events: array<sourced>, ~context=testContext) => {
    let routedEvents = routeEach(events, context)
    let schedules = scenario.schedules->Dict.copy
    schedules->foldSchedules(routedEvents, ~now=latestRecorded(events)->Option.getOr(clockNow()))
    {
      ...scenario,
      todos: scenario.todos->collectInto(routedEvents->Array.flatMap(((_, routed)) => routed)),
      schedules,
      view: foldView(scenario.view, events),
    }
  }
  /** The slice's schedules after the scenario, by key: the declared time unless an
      event replaced or cleared it, and every time an event set. An `After` an event
      set is counted from when the event was recorded. */
  let thenSchedules = (scenario, expected: array<(string, Reventless.Schedule.time)>) => {
    let enc = ((key, time)) =>
      JSON.Encode.object(
        Dict.fromArray([
          ("key", key->JSON.Encode.string),
          ("time", time->Message.encode(Reventless.Schedule.timeSchema)),
        ]),
      )
    let byKey = rows => rows->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
    let actual =
      scenario.schedules
      ->Dict.valuesToArray
      ->Array.filterMap(row => row->AutomationSlice_Schedules.timeOf->Option.map(t => (row.key, t)))
      ->byKey
      ->Array.map(enc)
    let expected = expected->byKey->Array.map(enc)
    actual == expected ? Outcome.pass : Outcome.fail(QueryRowsMismatch({expected, actual}))
  }
  let thenScenarioTodos = (scenario, expected) => thenTodos(scenario.todos, expected)

  /** The events of the log a test includes, typed: `include Mapping(FromCatalogDcb)` gives
      `givenEvents([SaleAnnounced({…})])`. `event` builds one by hand, for a test that gives
      the events of several sources in one list. */
  module Mapping = (M: Automation.Mapping) => {
    let event = (e: M.sourceEvent, ~sourceId="", ~recordedAt=?) => {
      sourceName: M.sourceName,
      sourceId,
      payload: e->Message.encode(M.sourceEventSchema),
      recordedAt,
    }
    let givenEvent = (e: M.sourceEvent) => e
    /** A stored event of an old version, as raw JSON, read through the plugin's versions
        from the mapping's source. */
    let storedEvent = (~version, json): M.sourceEvent =>
      Stored_GWT.event(
        M.sourceEventSchema,
        ~source=Reventless.EventVersions.sourceOf(M.sourceName),
        ~version,
        json,
      )
    let whenCollect = (e, ~sourceId="", ~context=testContext, ~recordedAt=?) =>
      M.collect(e, ~sourceId, context->withRecordedAt(recordedAt))
    let whenResolve = M.resolve
    /** The events before the act. */
    let givenEvents = (es: array<M.sourceEvent>) => es->Array.map(e => event(e))
    /** The events before the act, each recorded at its own time. */
    let givenEventsAt = (es: array<(M.sourceEvent, float)>) =>
      es->Array.map(((e, recordedAt)) => event(e, ~recordedAt))
    /** Events after the act: they open and resolve items and build the view further. */
    let andThenEvents = (scenario, es: array<M.sourceEvent>, ~context=testContext) =>
      andThenEvents(scenario, es->Array.map(e => event(e)), ~context)
  }

  /** The view a slice works through, built from the scenario's events by the view's own
      projection, as the runtime builds it from the log: `include View(Products,
      Products_Projection)`. Every event the scenario gives that the view reads is
      projected, whether or not a mapping takes it too; `givenViewEvents` gives those only
      the view reads. Each sweep hands `processRows` the rows the projection holds. */
  module View = (
    V: ViewSpec,
    P: {
      let project: Reventless.StateViewSlice.consumed<V.consumedEvent> => array<
        Reventless.Projection.action<V.Id.t, V.state>,
      >
    },
  ) => {
    let viewEvent = (e: V.consumedEvent, ~recordedAt=?) => {
      sourceName: viewSource,
      sourceId: "",
      payload: e->Message.encode(V.consumedEventSchema),
      recordedAt,
    }

    let decoder = Reventless.DcbDecode.makeDecoder(
      V.consumedEventSchema,
      ~versions=Reventless.EventVersions.current,
    )
    let key = V.Id.toString
    let decoded = (rows: dict<array<JSON.t>>, id) =>
      rows->Dict.get(key(id))->Option.getOr([])->Array.map(j => j->Message.decode(V.stateSchema))
    let put = (rows: dict<array<JSON.t>>, id, states: array<V.state>) =>
      switch states {
      | [] => rows->Dict.delete(key(id))
      | states => rows->Dict.set(key(id), states->Array.map(s => s->Message.encode(V.stateSchema)))
      }
    /** One action on the rows, as the runtime's store takes it: a key holds one row,
        or several where the view keeps sub-rows. */
    let apply = (rows, action: Reventless.Projection.action<V.Id.t, V.state>) =>
      switch action {
      | Create(id, state) | Set(id, state) => rows->put(id, [state])
      | CreateMany(created) => created->Array.forEach(((id, state)) => rows->put(id, [state]))
      | SetMany(ids, f) => ids->Array.forEach(id => rows->put(id, [f(id)]))
      | Update(id, f) => rows->put(id, rows->decoded(id)->Array.map(f))
      | UpdateMany(ids, f) =>
        ids->Array.forEach(id => rows->put(id, rows->decoded(id)->Array.map(s => f(id, s))))
      | UpdateWithDefault(id, default, f) =>
        rows->put(
          id,
          switch rows->decoded(id) {
          | [] => [default]
          | states => states->Array.map(f)
          },
        )
      | UpdateManyWithDefault(ids, default, f) =>
        ids->Array.forEach(id =>
          rows->put(
            id,
            switch rows->decoded(id) {
            | [] => [default(id)]
            | states => states->Array.map(s => f(id, s))
            },
          )
        )
      | Delete(id) => rows->put(id, [])
      | DeleteMany(ids) => ids->Array.forEach(id => rows->put(id, []))
      | DeleteIf(id, p) => rows->put(id, rows->decoded(id)->Array.filter(s => !p(s)))
      | DeleteManyIf(ids, p) =>
        ids->Array.forEach(id => rows->put(id, rows->decoded(id)->Array.filter(s => !p(id, s))))
      | CreateMultiState(id, states) => rows->put(id, rows->decoded(id)->Array.concat(states))
      | UpdateMultiState(id, f) => rows->put(id, rows->decoded(id)->f)
      | UpdateManyMultiStates(ids, f) =>
        ids->Array.forEach(id => rows->put(id, f(id, rows->decoded(id))))
      | Ignore => ()
      }
    /** Projects `e` into the rows when the view reads it, at the time it was recorded. */
    let fold: fold = (rows, e) => {
      let (eventType, data) = e.payload->Message.splitMessage
      decoder.decode(
        ~eventType,
        ~data,
        ~version=e.version,
        ~source=Slices,
      )->Option.forEach(event => {
        let time =
          e.recordedAt->Option.mapOr(TestFixtures.meta.time, ms =>
            ms->Date.fromTime->Date.toISOString
          )
        {
          Reventless.StateViewSlice.event,
          meta: {...TestFixtures.meta, time},
          recordedAt: time,
        }
        ->P.project
        ->Array.forEach(action =>
          rows->apply(action->ReventlessCore.Projection.rewriteTrail(~at=time, V.stateSchema))
        )
      })
    }
    viewFold := Some(fold)

    /** The events only the view reads, after the given events of the log. */
    let givenViewEvents = (given: array<sourced>, es: array<V.consumedEvent>) =>
      given->Array.concat(es->Array.map(e => viewEvent(e)))
    /** The events only the view reads, each recorded at its own time. */
    let givenViewEventsAt = (given: array<sourced>, es: array<(V.consumedEvent, float)>) =>
      given->Array.concat(es->Array.map(((e, recordedAt)) => viewEvent(e, ~recordedAt)))
    /** Events only the view reads, after the act: they build its rows further. */
    let andThenViewEvents = (scenario, es: array<V.consumedEvent>, ~context=testContext) =>
      andThenEvents(scenario, es->Array.map(e => viewEvent(e)), ~context)
  }
}
