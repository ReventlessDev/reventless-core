# Plan: an automation works through a view's rows while a time lasts

**Date:** 2026-12-07<br/>
**Status:** Built 2026-12-07, steps [WR1 to WR7](#4-the-steps); what differs from the plan is in
[§8](#8-as-built).<br/>
**From:** a review on 2026-12-07 of an app where a rule acts on every
running thing of a kind in an area while a period another event sets lasts. It could only be
written as a decision that reads every start of that kind ever recorded (`@readWhole`): a read
that grows with every one the app ever sees, that still acted on ones long ended, and that never
reached one starting during the period.<br/>
**Relates to:**
[automations that run on a time](automations-that-run-on-a-time.md), whose schedules and
`~now` this builds on;
[the automation slice plan](automation-slice.md), the to-do list this extends;
[a decision reads a small kind of event whole](../../../reventless/spec/src/components/DcbScopeInference.res),
the whole read this replaces for kinds that grow;
[the automation guide](../../../packages/doc/docs-app/components/automationslice.md).

> **Questions and short answers**
>
> - *What can an automation not do today?* **Work on what a view holds, send more than one command
>   for an item, or keep an item open over a time.** Its items come from events only, `process` is
>   handed one item and the time, and an item whose command is sent is done
>   ([§1](#1-what-there-is)).
> - *What is added?* **An item may stay open until a time, and while it is open each sweep hands
>   it the rows of a view that match it; it answers with a command per row**
>   ([WR1](#wr1-an-item-stays-open-until-its-time), [WR2](#wr2-the-runtime-reads-the-rows-an-item-matches),
>   [WR3](#wr3-a-command-per-row-each-target-once)).
> - *Does `process` read the view?* **No.** The runtime reads the rows and hands them over;
>   `process` stays a function of what it is given, and a scenario gives it fixed rows
>   ([WRQ1](#5-what-was-decided)).
> - *Is a view's lag a problem?* **Not for what is decided.** The view only says where to look;
>   each command's decision reads its own events, current when it decides, and records nothing for
>   a row the view had wrong. A row the view has not caught yet is reached at the next sweep
>   ([WRQ3](#5-what-was-decided)).
> - *Is the same row sent again each sweep?* **No.** An item keeps the targets it has had an answer
>   for, and sends only to new ones ([WR3](#wr3-a-command-per-row-each-target-once)).
> - *Does an existing automation change?* **No.** An automation with no `openUntil` and no view
>   is built, run and tested as before.

The steps are numbered WR1 to WR7, WR for *works through rows*; the decisions WRQ1 to WRQ5.

## 1. What there is

- **An automation's to-do list comes from events.** Each mapping's `collect` turns an event into
  items, `resolve` closes one, and a `Clock` tick can make one
  ([AutomationSlice.res](../../../reventless/spec/src/components/AutomationSlice.res)). Nothing
  else adds to it.
- **`process` is handed one item and the time** (`(id, todoItem, ~now) => option<(targetId,
  command)>`): one command, or `None` to wait, after which the next sweep offers the item again.
- **An item is done once its command is answered.** A row goes `Pending`, `Processing`,
  `Completed`, or `Failed` and `Abandoned` after its retries
  ([AutomationSlice_Callback.res](../../../reventless/core/src/components/AutomationSlice/AutomationSlice_Callback.res)).
- **The sweep runs on the plugin's heartbeat** and offers every pending row
  ([Plugin_Builder.res](../../../reventless/core/src/plugin/component/Plugin_Builder.res)).
- **The to-do list is itself a QueryDb** (`<Slice>Todo`), stored by the same adapter as a view's
  rows, locally and on AWS
  ([AutomationSlice_Builder.res](../../../reventless/core/src/components/AutomationSlice/AutomationSlice_Builder.res)).

## 2. What is missing

A rule of the form *while X lasts, do Y to every Z that is so* cannot be written:

- **The Zs are rows of a view**, a customer's orders not yet shipped, which no event names together.
  A decision can only find them by reading their events: every one of a kind (`@readWhole`), or
  every one under a key the command carries. Both reads grow with everything the app ever
  recorded, and neither knows which Zs are still so without reading their ends too.
- **One item, several commands.** An item gives one command; a deactivation gives one per order.
- **A time, not a moment.** An item is offered until its command is answered, then never again,
  so a Z that becomes so during X is never reached.

## 3. The design

An automation may say how long an item stays open, which view it works through, and which of that
view's rows an item matches. While an item is open, each sweep reads those rows and hands them to
`processRows`, which answers with a command per row it wants acted on. The runtime sends each to its
target once, keeps on the item the targets it has had an answer for, and closes the item when its
time is over.

The online shop, written so: *when a customer is deactivated, each of their orders not yet shipped
is cancelled*. It needs nothing the shop lacks but the automation and an index: the `Orders` view
already holds each order's customer and lifecycle, and `CancelOrder` already cancels a placed order
(the example gains it in [WR6](#wr6-an-example-and-the-guide)):

```rescript
@@reventless.automation

let dayMs = 24. *. 60. *. 60. *. 1000.

// One item per deactivation, from CustomerDeactivated, open a day from when it was recorded:
// collect gives ({customerId, until: recordedAt +. dayMs}), as items are collected now.
let openUntil = (item: CancelOrdersOfDeactivatedCustomer.todoItem) => Some(item.until)

module Rows = Orders
let rowsWhere = (item: CancelOrdersOfDeactivatedCustomer.todoItem) => [
  ("customerId", CustomerId.toString(item.customerId)),
]

let processRows = (_id, _item, rows: array<Rows.row>, ~now as _) =>
  rows
  ->Array.filter(r => r.lifecycle == Orders.Placed)
  ->Array.map(r => (OrderId.toString(r.orderId), CancelOrder({orderId: r.orderId})))
```

**What the example uses.** All but two parts are in the shop's ordering system already:

| Part | Kind | In the shop | Its role here |
| --- | --- | --- | --- |
| *Deactivate customer* | decision, kept by the customer | yes | records *Customer deactivated*, which starts an item |
| `Orders` | view, a row per order | yes; `customerId` gains `@index` | says which orders a customer has, and whether each is placed, shipped or cancelled |
| *Cancel order* | decision, kept by the order | yes | cancels an order still placed, refuses any other |
| *Cancel orders of deactivated customer* | automation | new | works through the customer's rows for a day |

**How one deactivation runs.** Take a customer with three orders: A and B placed, C shipped.

1. *Customer deactivated* is recorded. `collect` makes one item, keyed by the customer, open until
   a day after the event was recorded.
2. The next sweep reads the `Orders` rows whose `customerId` is the customer's: A, B and C.
   `processRows` keeps the placed ones and answers *Cancel order* for A and for B. C is shipped,
   so it gets no command.
3. *Cancel order* decides each on its own order's events. A is cancelled. B shipped a moment ago
   and the view has not caught it yet, so B's decision refuses, and records nothing.
4. The item now keeps A and B as answered. A refusal is an answer, so B is not asked again.
5. The customer placed D just before being deactivated, and the view catches it only now. The
   next sweep reads A, B, C and D, finds D placed and not yet answered, and sends *Cancel order*
   for D alone.
6. A day after the deactivation, the first sweep at or after that time completes the item. Its
   kept ids go with it.

**What it shows.** Each read is bounded: one customer's rows through an index, and one order's
events in each decision, however long the shop runs. Lag in the view costs, at worst, a command that
is refused (B) or a sweep's wait (D). It never costs a wrong change, because the decision, not the
view, decides. A scenario of the automation gives the rows of steps 2 and 5 as fixed input
([WR4](#wr4-the-gwt-dsl-gives-the-rows)). It runs neither the view nor the decisions.

## 4. The steps

### WR1. An item stays open until its time

- `Automation` gains `openUntil: todoItem => option<float>`; the PPX adds `let openUntil = _ =>
  None` to an automation written without it.
- A row whose item has a time stays offered after its commands are answered, and is `Completed`
  at the first sweep at or after that time. With `None` a row completes as now.
- The row keeps the time it was given (`openUntil`), so a sweep need not open the item to know it.
- **Tests:** `AutomationOpenUntilTest` in core: a row offered again after an answer, completed at
  its time, and an automation without it unchanged.

### WR2. The runtime reads the rows an item matches

- `Automation` gains an optional `module Rows` naming a view of the same plugin, and
  `rowsWhere: todoItem => array<(string, string)>`: fields of the view, each the view indexes
  (`@index`), with the value its rows must hold.
- At each sweep, for each open item, the runtime reads the view's rows matching every pair,
  through the QueryDb adapter the to-do list already uses. A field the view does not index is
  refused when the plugin is built, naming the field and the view.
- The plugin's structure says which view an automation works through, so whatever reads the
  structure can show it.
- **Tests:** `AutomationRowsTest` in core and local: the rows matching an item read, a pair on a
  field with no index refused at build.

### WR3. A command per row, each target once

- `Automation` gains `processRows: (string, todoItem, array<Rows.row>, ~now) => array<(string,
  command)>`. An automation gives `process` or `processRows`, never both.
- The row keeps `answered`: the target ids whose command was accepted or refused. A sweep sends
  only to targets not in it; a target whose command failed to send, or was not answered in the
  processing timeout, is sent again, within the retry budget, as a row's command is now.
- A refusal is an answer: an order already shipped refuses, and is not asked again.
- **Tests:** in `AutomationRowsTest`: a second sweep over the same rows sends nothing, a new row is
  sent, a refused target is not sent again, a failed one is.

### WR4. The GWT DSL gives the rows

- A scenario gives the view's rows at a sweep: `whenSweep(~now, ~rows=[…])`, and expects the
  commands sent, or none.
- Rows are given, not projected: a scenario of the automation does not run the view.
  *Changed 2026-12-10:* a scenario gives events and the view's projection builds the rows, in
  [RB1](../an-automations-scenario-builds-the-rows-from-events.md#rb1-the-sweep-is-handed-the-rows-the-given-events-build).
- **Tests:** the DSL's own tests, and the example's scenarios ([WR6](#wr6-an-example-and-the-guide)).

### WR5. The local platform and AWS

- **Local:** the in-memory QueryDb answers the read.
- **AWS:** the automation's function is granted read on the view's table and its index for each
  field `rowsWhere` names; the provisioned record says so.
- A sweep that cannot read the rows leaves the item open and logs why, and the next sweep tries
  again.
- **Tests:** a local run in the example; the deployed check as in
  [automations that run on a time](automations-that-run-on-a-time.md#the-deployed-check-2026-10-16).

### WR6. An example and the guide

- An example in the online shop's ordering: *when a customer is deactivated, each of their orders
  not yet shipped is cancelled*, with `@index` added to the `Orders` view's `customerId`.
- [The automation guide](../../../packages/doc/docs-app/components/automationslice.md) gains *Work
  through a view's rows*, with when to use it rather than a whole read.

### WR7. Release

- Spec, core, local, aws and gwt released together.

## 5. What was decided

| Id | Decision | Why |
| --- | --- | --- |
| WRQ1 | The runtime reads the rows and hands them to `processRows`; `process` never reads a store | A function of what it is given is tested with fixed rows and replays the same |
| WRQ2 | Rows are matched by equality on indexed fields only; anything else is filtered in `processRows` | Every read is an index lookup, bounded by what matches, on both platforms |
| WRQ3 | A view's lag is accepted: the view says where to look, each command's decision decides | A stale row costs a command the decision records nothing for; a missing one is reached at the next sweep |
| WRQ4 | An item keeps the targets it has had an answer for, and a refusal is an answer | No target is asked twice for one item, and one that can no longer be acted on is left |
| WRQ5 | An open item is swept when the automation sweeps now: after each batch of events it hears, and on the plugin's heartbeat (every 5 minutes unless `plugin.json` sets `heartbeatInterval`, in minutes). An automation that should act sooner declares a schedule (`every: 1 minute`), whose ticks it hears | No second clock: the pace is one automation's own schedule, and the plugin's other parts keep theirs. A minute is the least, as EventBridge fires no more often |

## 6. Open questions

1. **A sweep's delay.** An order the view had not caught at the first sweep is reached within the
   heartbeat (5 minutes by default), or within a minute with `every: 1 minute`
   ([WRQ5](#5-what-was-decided)). Hearing the order's event does not reach it sooner on its own:
   that sweep may read the view before the view has the order. Does a rule ever need less than a
   minute, which AWS's schedules cannot give? **Recommendation:** no change until a rule needs it.
2. **Many rows.** A key with thousands of matching rows is a read and a burst of commands per
   sweep. Page the read and spread the commands over sweeps, or leave it to the first app that
   needs it? **Recommendation:** leave it; the per-target budget already keeps a burst from
   repeating.
3. **A view in another plugin.** `Rows` names a view of the same plugin. A view another plugin
   publishes would need its contract to say it may be read so. **Recommendation:** same plugin
   only, until an app asks.
4. **A ReadModel on AWS.** On AWS the automation's function is put together before the plugin's
   ReadModels exist, so it can only be handed a StateView's table; a ReadModel in `module Rows`
   is refused at deploy ([§8](#8-as-built)). Build the function later, or leave it to the first
   app that needs a ReadModel? **Recommendation:** leave it; a view worked through is a StateView
   in both examples.
5. **A payload id on a consumed arm widens another slice's read.** An id a slice declares on a
   consumed arm only to fold it (a product's category) makes that event indexed by the id, and
   every slice that reads the event and holds the id in its command then reads all of them. A
   `@noDcbTag` on the arm does not stop it. Should the inference count an arm's key as read only
   where the slice reads by it? **Recommendation:** yes, in the DCB inference's own change, with
   the catalog case as its failing example.

## 7. Risks

- **The to-do row grows with `answered`.** An item over many rows keeps many ids; the row is
  closed at its time, and its ids go with it.
- **A view's rows carry personal data.** `processRows` sees them as the view stores them; a
  sealed field stays sealed, as on a view's page.

## 8. As built

- **`rowsWhere` is a list of fields, each with a function of the item**
  (`[("categoryId", item => …)]`), not a function giving pairs. The fields are then known without
  an item, so the plugin's build checks each is an `@index` of the view, and the plugin's structure
  lists them (`worksThrough`, `rowsWhere` on the automation's definition).
- **`processRows` is handed `array<Rows.state>`**, the view's own row type; there is no
  `Rows.row`.
- **The example is a sale in the catalog**, not the deactivation in ordering: *a sale announced
  for a category marks down each listed product in it while the sale lasts*
  (`AnnounceSale`, `ApplySalePrice`, `MarkDownCategoryForSale`, working through `Products` by
  `categoryId`). It also shows an item that waits for a start and closes at an end.
- **`ApplySalePrice` does not check the product's category.** Its first version read the category
  off `ProductAdded` to refuse a product of another category. Declaring `categoryId` on that
  consumed arm made the inference index `ProductAdded` by `categoryId`, so `AddProduct` read every
  product of the category and refused the second one as already added. A product keeps the
  category it was added in, so the view's row already says it; the check went
  ([open question 5](#6-open-questions)).
- **The to-do row keeps the targets in flight as a list** of `{target, sentAt?, tries}`, so the
  row's GraphQL type gives them as objects.
- **Per target**, the item keeps the targets answered and those in flight with their tries. A
  target that fails to send is due at the next sweep, up to `maxRetries`, then given up and
  counted as answered, with the item's `lastError` saying why.
- **AWS** reads the rows with a DynamoDB `Query` on the index of the first field and filters on
  the rest, granted on the view's table indexes; only a StateView can be worked through there
  ([open question 4](#6-open-questions)).
- **The guide's section** is
  [Working through a view's rows](../../../packages/doc/docs-app/components/automationslice.md#working-through-a-views-rows).
