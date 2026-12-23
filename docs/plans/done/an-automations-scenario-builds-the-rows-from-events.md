# Plan: an automation's scenario builds the rows it works through from events

**Date:** 2026-12-10<br/>
**Status:** ✅ Built 2026-12-10 and released. Steps [RB1 to RB4](#4-the-steps), decisions
[RBD1 to RBD5](#5-what-was-decided) (*RB* for *rows built*).<br/>
**From:** a review on 2026-12-10 of an app's scenarios for an automation that works through a
view. Each case gave the sweep's rows by hand, as JSON. The rows named things the case's title did
not (`session-1` where the title said whose it was), could hold values the view never shows, and
the Scenarios page drew nothing for them, so the case looked as if it ignored the view.<br/>
**Builds on:**
[an automation works through a view's rows while a time lasts](an-automation-works-through-a-views-rows-while-a-time-lasts.md)
(*the rows plan*), whose [WR4](an-automation-works-through-a-views-rows-while-a-time-lasts.md#wr4-the-gwt-dsl-gives-the-rows)
this replaces.<br/>
**Relates to:** [the automation guide](../../../packages/doc/docs-app/components/automationslice.md#working-through-a-views-rows).

> **Questions and short answers**
>
> - *What is wrong with giving the rows?* **A given row is a claim nobody checks.** It can hold a
>   state the view's projection never reaches, it says nothing of how the thing got there, and
>   the scenario's reader sees no rows at all ([§1](#1-what-there-is)).
> - *What changes?* **A scenario gives the events, and the view's own projection makes the rows
>   from them,** as the runtime does. The sweep is handed the rows that projection holds
>   ([RB1](#rb1-the-sweep-is-handed-the-rows-the-given-events-build)).
> - *Does the runtime change?* **No.** Only the GWT DSL and the scenario sidecar.
> - *What about the view's lag?* **A scenario does not show it.** The view holds every given
>   event at the sweep. Lag is how the platform runs, not a rule the automation decides
>   ([RBD3](#5-what-was-decided)).

## 1. What there is

- A scenario hands a sweep fixed rows: `whenSweep(~now, ~rows=rowsOf(View.stateSchema, […]))`,
  `andThenSweep(~now, ~rows)` and `whenTick(~at, ~rows)`
  ([`Automation_GWT`](../../../reventless/gwt/src/Automation_GWT.res)). The rows plan chose this on
  purpose: the rows are given, not projected
  ([WR4](an-automation-works-through-a-views-rows-while-a-time-lasts.md#wr4-the-gwt-dsl-gives-the-rows)).
- The scenario sidecar records neither the rows nor the sweep. `whenTick` is no verb it knows,
  so a case's *when* is empty; `andThenSweep` is not recorded either
  ([`SidecarEmit`](../../../packages/reventless-ppx/src/ppx/SidecarEmit.ml)).

## 2. What is missing

1. **The rows are not tied to anything.** A row the projection cannot produce passes; a row that
   leaves out a field the projection fills does too, until the sweep decodes it.
2. **The story is lost.** *A product listed in shoes, then archived* is two events the view's
   own scenarios already tell. As a row it is `{shelfStatus: Archived}`, with no event behind it.
3. **The reader sees nothing.** Neither the rows nor the sweep reach the sidecar, so the page
   draws the item's event and the commands with nothing between them.

## 3. The design

A scenario of an automation that works through a view says which view's projection builds the
rows, once per file, beside the log it reads:

```rescript
include Mapping(FromCatalogDcb)
include View(Products, Products_Projection)
```

Each list of events has its own verb, typed by the module that gives it, so no event is wrapped:

```rescript
givenEvents([SaleAnnounced({saleId: s1, categoryId: shoes, starts, ends})])
->givenViewEvents([added(p1, shoes), added(p2, shoes), ProductArchived({productId: p2})])
->whenSweep(~now=at(starts) +. day)
->andThenViewEvents([added(p3, shoes)])
->andThenSweep(~now=at(starts) +. 2. *. day)
->thenCommands([("p3", ApplySalePrice({productId: p3, saleId: s1}))])
```

| Where | The log's events | The view's events |
| --- | --- | --- |
| Before the first sweep | `givenEvents([…])` | `givenViewEvents([…])` |
| Each at its own time | `givenEventsAt([(e, t)])` | `givenViewEventsAt([(e, t)])` |
| After a sweep | `andThenEvents([…])` | `andThenViewEvents([…])` |

`givenEvents` starts the chain and the view's verbs continue it: one function cannot both start a
chain and continue one. Every event the scenario gives runs through the mapping and also through
the view's projection, as the runtime has one log feed both, so an event both read is given once,
with `givenEvents`. The sweeps (`whenSweep`, `whenTick`, `andThenSweep`) take only their time.

## 4. The steps

### RB1. The sweep is handed the rows the given events build

- `FromSlice` gains the functor `View(V, P)`: `V` the view's spec (its `state`, `Id` and
  `consumedEvent` with their schemas), `P` its projection. Including it registers the view, and
  gives `givenViewEvents`, `givenViewEventsAt` and `andThenViewEvents`.
- `Mapping(M)`, included, gives the log's typed `givenEvents`, `givenEventsAt` and
  `andThenEvents`. Its `event(…)` and the untyped `givenEvents` stay underneath, for the DSL's own
  tests that give the events of two sources, or a tick, in one list.
- Every event the scenario gives is offered to the view: one its `consumedEvent` decodes is
  projected, with the event's time as its record time, and the actions applied to rows kept by
  the view's key. The sweep hands `processRows` the rows that match `rowsWhere`, as before.
- `andThenEvents` and `andThenViewEvents` apply as they come: items opened and resolved, the
  schedules and the rows changed, for the next sweep or expectation. `andThenSweep(~now)` sweeps
  again with the rows so far.
- `~rows` and `rowsOf` go. A slice that works through a view and whose scenario does not
  `include View(…)` fails at its sweep, saying to.
- **Tests:** the DSL's own (`AutomationRowsGwtTest`): rows a projection makes, updates and
  deletes; a view's event at its own time; events after a sweep; a log's event the view also
  reads; the failure without `View`.

### RB2. The sidecar records the sweep and the view's events

- `whenSweep`, `whenTick` and `andThenSweep` are each a `Sweep` step with its moment (`["at", …]`,
  an ISO instant where the scenario writes one), so the page can say *a sweep at 15:50*.
- `givenViewEvents` and `givenViewEventsAt` are in the *given* group with the log's events, in
  written order, each entry marked `"view": true`, so the page can draw what builds the view
  apart from what starts the item.
- `andThenEvents` and `andThenViewEvents` are in the *when* group, between the sweeps, in written
  order; the view's marked.
- **Tests:** the sidecar's own (`test_sidecar`, `test/run.sh`).

### RB3. The example and the guide

- The catalog's *mark down category for sale* gives products added, archived and in another
  category instead of rows.
- [The guide's *Working through a view's rows*](../../../packages/doc/docs-app/components/automationslice.md#working-through-a-views-rows)
  says how a scenario builds the rows.

### RB4. Release

- gwt and ppx released together.

## 5. What was decided

| Id | Decision | Why |
| --- | --- | --- |
| RBD1 | A scenario gives events, and the view's projection makes the rows; a sweep is given no rows | A row nobody projected can hold what the view never shows; the events are what the case's reader knows |
| RBD2 | Every given event that the view reads feeds it, whether or not a mapping takes it too | One log feeds both at run time; an event written twice would be a scenario the runtime never sees |
| RBD3 | A scenario does not show the view's lag | Lag is how the platform runs, not what the automation decides; the rows plan already accepts it ([WRQ3](an-automation-works-through-a-views-rows-while-a-time-lasts.md#5-what-was-decided)) |
| RBD4 | The view is named once per file (`include View(V, P)`), not per sweep | Every case of the automation reads the same view; the slice's `module Rows` names it, and a test names the projection that builds it |
| RBD5 | A verb per list of events (`givenEvents`, `givenViewEvents`, their `At` forms, `andThenEvents`, `andThenViewEvents`), each typed by its module, rather than a wrapper per event | The case reads as the story: no event repeats what its list already says. Every app's automation reads one log besides the `Clock`, whose ticks `whenTick` makes; the wrapper stays only for the DSL's own tests of two sources |

## 6. Open questions

1. **A view kept per thing and per sub-thing** (`subIdConfig`). The fold keeps rows by key, a
   list per key, as the view's own scenarios do. **Recommendation:** fold them the same way,
   and let the first app that works through such a view show whether a sweep must see them apart.

## 7. Risks

- **A case now fails when the projection is wrong.** The view's own scenarios fail too, and say
  where; a failing automation case whose view's scenarios pass is the automation's.
