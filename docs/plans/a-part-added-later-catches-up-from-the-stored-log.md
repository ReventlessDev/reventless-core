# Plan: a part added later catches up from the stored log, on every platform

**Date:** 2026-12-09<br/>
**Status:** Proposed. Nothing built. [CU1](#cu1-one-catch-up-for-every-platform) to
[CU5](#cu5-the-local-platform-catches-up-a-new-extension) are what a plugin added to a local app
with stored history needs; the rest follows on the deployed platform and for changed views.<br/>
**Relates to:** [read-side-fed-from-an-extension-point.md](../analysis/read-side-fed-from-an-extension-point.md)
(its [§4.4](../analysis/read-side-fed-from-an-extension-point.md#44-ways-to-give-an-extension-point-a-replay),
first way, and [§8](../analysis/read-side-fed-from-an-extension-point.md#8-recommendation) step 3:
this plan is that step) ·
[another plugin's facts come in through the plugin's own log, once](done/another-plugins-facts-come-in-through-the-own-log-once.md)
(its [RF4 and RF5](done/another-plugins-facts-come-in-through-the-own-log-once.md#steps) make a
catch-up safe to repeat) ·
[reconnect-replay-missed-changes.md](../analysis/reconnect-replay-missed-changes.md) (replay scoped
to the one subscriber that asked) ·
[automations-that-run-on-a-time.md](../analysis/automations-that-run-on-a-time.md) (schedules
rebuilt from source events)

**Id prefixes.** The steps are numbered CU1 to CU9; **CU** stands for *catch-up*. Open questions
are CUQ1 to CUQ8. The kinds of part in the table of [What a part needs](#what-a-part-needs) are
named, not numbered.

---

## Why

In plain words: a part that reacts to stored events can be added to an app that already has
history. A new view, a new Extension, a plugin that joins later. The stored events are there, but
the new part only hears what happens from now on. This plan gives every such part the history it
would have heard had it always existed, in one way that works the same on every platform: in
memory, SQLite, Postgres and AWS.

The case that makes it urgent: plugin P has stored history, and plugin C is added later with an
Extension on P's extension point. The Extension sends a command to a slice of C's that notes each
of P's facts as C's own event, and C's views project those. In the shop: the catalog's demand
count is fed by ordering's `Ordering.Orders` point
([RecordProductDemand_Decision.res](../../examples/online-shop-hybrid/catalog/src/ProductDemand/StateChange/RecordProductDemand_Decision.res)).
Add the catalog to a shop that already has orders, and the demand count starts at zero and stays
wrong for every product ordered before. No restart fixes it, because the facts never reached C's log.

What exists today is three partial answers, none of them portable:

| What | Where | Covers |
|---|---|---|
| Startup catch-up of projections from a checkpoint ([ProjectionCheckpoint.res:30-44](../../reventless/local/src/adapter/ProjectionCheckpoint.res#L30-L44), [PgProjectionCatchup.res](../../reventless/local/src/adapter/PgProjectionCatchup.res)) | local, SQLite and Postgres | a crash window, **and** by accident a new view: a collector with no checkpoint row starts at 0 and gets the whole log |
| Schedules rebuilt from source events (`rebuildSchedules`, [AutomationSlice_Callback.res:147](../../reventless/core/src/components/AutomationSlice/AutomationSlice_Callback.res#L147)) | core | time automations; not started by a deploy |
| Extension catch-up | nowhere | — |

The local catch-up leaves Extensions out on purpose: its registry holds projection collectors only,
"so catch-up can never re-run side effects"
([LocalBus.res:230-236](../../reventless/local/src/adapter/LocalBus.res#L230-L236)). The Extension
wiring subscribes a consumer to the point's topic on every start
([Platform.res:1848-1867](../../reventless/local/src/Platform.res#L1848-L1867)) and never looks back.
On AWS a standard SNS topic keeps nothing, so the provider's log is the only source anywhere.

## What a part needs

The kinds of part that react to stored events, and what each needs when added later:

| Part | Source of its history | Delivered through | Why it is safe | Today |
|---|---|---|---|---|
| **A new view** (ReadModel, StateView slice) | its own plugin's log | its own projection, alone | it starts empty, so even counting projections land right | local SQLite and Postgres only |
| **A changed view** (state, consumed events or projection changed) | its own plugin's log | its own projection, into an emptied table | the table is emptied first | nowhere |
| **A new Extension** (a plugin that joins, or a new Extension in a plugin) | the provider's log, through the provider's own outgoing mapping | that one consumer's collector | a repeated command is dropped ([RF5](done/another-plugins-facts-come-in-through-the-own-log-once.md#rf5-a-handler-drops-a-command-it-has-already-handled)) | nowhere |
| **An automation or outbound translation** that hears what a catch-up caused | — | never: it skips events a catch-up caused | an email or a payment for something months old is wrong | nowhere: today it would fire |
| **A time automation** | its source events | `rebuildSchedules` | schedules are deterministic | built, not started |
| **A decision** (aggregate, StateChange slice) | — | reads its log when it decides | nothing to catch up | works |

Every row with a source is the same operation: **read one log from a position up to a cut-over,
optionally run each event through a mapping, and hand the result to one consumer's handler, alone,
recording how far it got.** The steps below build that operation once, in core, and give each
platform only three small pieces: read a log from a position, deliver to one consumer, and keep a
checkpoint.

## Rules every step keeps

1. **One mechanism, every platform.** The catch-up logic (what to read, what to deliver, when it is
   done, what to skip) lives in core. A platform supplies the three pieces through adapters, like
   the event log and the query store. No platform gets a catch-up the others lack, except where a
   piece is missing (aggregate logs on AWS, [CU8](#cu8-aggregate-providers-and-aggregate-fed-views)),
   and then the plan says so.
2. **One consumer at a time.** A catch-up never goes through a shared channel. The consolidated
   handlers on AWS run every handler for a source on each record, and the provider's topic reaches
   every subscriber, so both would hand history to parts that already have it.
3. **A part that existed before this feature is caught up.** The first time the ledger
   ([CU2](#cu2-the-platform-knows-which-parts-it-has-seen)) runs on a store, every part it finds is
   recorded at the log's head. Only a part that appears after that is new. Events stored before
   [RF4](done/another-plugins-facts-come-in-through-the-own-log-once.md#rf4-a-derived-message-gets-a-stable-id)
   carry random ids, so the drop would not recognise their repeats.
4. **Directives never replay.** They are not stored and not replayed by definition
   ([directives doc](../../packages/doc/docs-app/concepts/directives.md#what-a-directive-is)).
5. **Side effects are opt-in.** Whatever a catch-up causes carries a marker, and automations and
   outbound translations skip marked events unless they say otherwise
   ([CU4](#cu4-what-a-catch-up-causes-is-marked-and-side-effects-skip-it)).
6. **Zero warnings, fresh outputs, both local backends tested.** `pnpm run build`,
   `pnpm run check:fresh-outputs`, `pnpm run test:projects`; every local test of this plan runs on
   SQLite and Postgres.

## Steps

### CU1 One catch-up for every platform

A core module, `CatchUp`, with one operation:

```
catchUp(~consumer, ~source, ~after, ~upTo, ~map, ~deliver, ~checkpoints) => promise<progress>
```

- `source` reads a log from a position. For a DCB log this is the existing portable
  `readStream(~query, ~after)` ([DcbEventLog.res:92-101](../../reventless/infra/src/components/DcbEventLog.res#L92-L101)),
  with a query by event type. For an aggregate log, see [CU8](#cu8-aggregate-providers-and-aggregate-fed-views).
- `map` is the identity for a view, and the provider's outgoing mapping in replay mode for an
  Extension ([CU3](#cu3-an-extension-point-replays-for-one-subscriber)).
- `deliver` hands one envelope to one consumer's handler and waits for it.
- `checkpoints` is a small store: `get(consumer, axis)` and `set(consumer, axis, position)`. The
  SQLite table `projection_checkpoint` already is one; Postgres has its own; in memory it is a
  dictionary; on AWS a DynamoDB table in the platform stack.
- It writes the checkpoint after each delivered batch, so a stopped catch-up resumes where it left
  off, and returns progress (delivered, position, cut-over) for a status line.

The SQLite and Postgres startup catch-ups are rewritten as calls of this operation, one per
registered projection, with no change in behavior.

**Exit:** the existing catch-up tests stay green on both backends; a unit test runs `catchUp`
against an in-memory log and checkpoint store, stops it halfway and resumes it, and each event is
delivered once.

### CU2 The platform knows which parts it has seen

A ledger of the consumers the platform has seen, kept beside the checkpoints: one row per view and
per Extension, with the log head at the moment it was first seen (its cut-over).

- **On start** (local) or **on deploy** (AWS, in subscription management, which already sees every
  Extension and its point,
  [EventCollectorEntryPoint_Ops.res:305-337](../../reventless/aws/src/adapter/Runtime/EventCollectorEntryPoint_Ops.res#L305-L337)),
  the platform compares its consumers with the ledger. A consumer not in it is new: it is recorded
  with the head as its cut-over, and a catch-up is due.
- **The first run on a store** records everything at the head (rule 3).
- **While a consumer catches up, its live deliveries wait**, and when they are released, those at
  or before its checkpoint are dropped ([CUQ2](#open-questions)). For a view this needs the log
  position in the live envelope; the DCB envelope carries it, the aggregate one carries the
  sequence number per entity.
- A command `catch-up <consumer>` sets a consumer back to new, for a repair or a test.

The local catch-up keeps giving a new view the whole log, now because the ledger says it is new
rather than because its checkpoint row is missing.

**Exit:** a local test on both backends: a plugin with stored events, a view added on restart is
filled; a second restart delivers nothing; a store from before this step marks every existing part
as caught up and delivers nothing.

### CU3 An extension point replays for one subscriber

The provider runs its outgoing mapping again over its own log, for one subscriber:

- **What it reads:** the provider's log up to the subscriber's cut-over, filtered to the event types
  the point maps from. Plugin assembly already checks the point's `publishedEvents` table against
  its mapping ([Plugin_Structure.res:194-237](../../reventless/core/src/plugin/component/Plugin_Structure.res#L194-L237)),
  so the types are known.
- **Replay mode for `mapOutgoingEvent`**
  ([ExtensionPointMapping.res:242-275](../../reventless/infra/src/types/ExtensionPointMapping.res#L242-L275)):
  `PublishEvent` is kept, `PublishEventAsync` is awaited and kept, and `HandleDirective` is
  skipped. Each published event gets the stable id it had live
  ([RF4](done/another-plugins-facts-come-in-through-the-own-log-once.md#rf4-a-derived-message-gets-a-stable-id)),
  since its parent is the same stored event.
- **Where it goes:** straight to that consumer's collector handler, never to the point's topic.
- **A mapping that cannot repeat** is refused for catch-up with a message naming the point, as
  assembly refuses a mapping the table does not match. One that awaits a query is accepted and
  logged ([CUQ5](#open-questions)).

**Exit:** a unit test runs a point's mapping in replay mode on stored events twice and gets the
same published ids; a directive arm runs zero times.

### CU4 What a catch-up causes is marked, and side effects skip it

- The catch-up sets a header `reventless-catch-up` on what it delivers. The Extension's commands
  carry it, the events those commands record carry it (the stable-id derivation copies it), and so
  does what those events publish.
- An automation slice and an outbound translation skip an event that carries the marker and log the
  skip. One that should act on historical facts declares it (`onHistory: Run`), checked at
  assembly.
- Views and decisions ignore the marker.

**Exit:** a local test: a noted fact caused by a catch-up reaches the consumer's view and not its
automation; with `onHistory: Run` it reaches both.

### CU5 The local platform catches up a new Extension

The first platform to wire it, because a plugin added to a local app with stored history is where
it shows first.

- After the projection catch-up at start ([Platform.res:2048-2075](../../reventless/local/src/Platform.res#L2048-L2075)),
  for each Extension the ledger calls new: build its point's replay
  ([CU3](#cu3-an-extension-point-replays-for-one-subscriber)) and deliver to its collector handler
  ([LocalBus.res:521-531](../../reventless/local/src/adapter/LocalBus.res#L521-L531)), through
  `catchUp`.
- The consumer's commands are handled as live ones; their events are published as usual, so its
  views fill through the live path.
- The in-memory backend runs the same code. It has no late joiner today, since every plugin starts
  together on an empty log, so it delivers nothing; its test seeds a log first.

**Exit:** a local test on both backends, in the shop's shape: ordering has stored orders, the
catalog is added on restart, its demand slice records each order once, its demand view shows the
counts, an automation on its demand events does not fire, and a second restart delivers nothing.
The same test with the catalog's own repeat check removed still counts each order once.

### CU6 The deployed platform catches up a new view and a new Extension

The same steps on AWS, with its three pieces:

- **Read:** the DCB log's `readStream`; the scan with `~after` and `~eventTypes` it rests on is in
  the DynamoDB runtime already.
- **Deliver:** for an Extension, a message to the consumer's queue (subscription management has
  its ARN). For a view, the view's own handler, built alone from its handler config, never the
  consolidated handler (rule 2).
- **Checkpoints and ledger:** a table in the platform stack.
- **Where it runs:** a catch-up function that delivers a bounded batch, writes its checkpoint and
  invokes itself again until it reaches the cut-over. Subscription management starts it when it
  records a new consumer. `subscribeQueueToTopic` says whether it created the subscription
  ([SNS_Helpers.res:17-35](../../rescript/aws-sdk/src/SNS_Helpers.res#L17-L35)), as a check that
  the ledger and the transport agree.

**Exit:** on the alpha stack: a plugin deployed after another has history catches up, a status line
shows its progress, and a second deploy starts nothing.

### CU7 A changed view is emptied and caught up again

- **Detection:** each view carries a fingerprint: its state schema, its consumed events' schemas,
  and a `projectionVersion` the author raises when only the logic changed
  ([CUQ3](#open-questions)). A view whose fingerprint differs from the ledger's is set back to new.
- **Emptying:** a `clear` operation on the query store, on every adapter, for the one view
  ([CUQ4](#open-questions)). Then the catch-up from 0.
- Reads of the view say it is catching up until it reaches its cut-over.

**Exit:** a local test on both backends: a view gains a field and a counter; after restart every
row has the field and each counter its exact value. On AWS, the same with a StateView slice.

### CU8 Aggregate providers and aggregate-fed views

An aggregate log is read per entity on AWS, so there is no position to resume from across
entities. The local backends have one (the `event_log` rowid), so they catch up aggregate sources
from [CU5](#cu5-the-local-platform-catches-up-a-new-extension) on. For AWS: a cross-entity read,
ordered, through an index on the log ([CUQ6](#open-questions)). Until then, a catch-up from an
aggregate source on AWS is refused with a message, never skipped silently.

**Exit:** the [CU6](#cu6-the-deployed-platform-catches-up-a-new-view-and-a-new-extension) test with
an aggregate provider.

### CU9 Docs say so

- [extension.md](../../packages/doc/docs-app/components/extension.md): a plugin that joins later
  receives the point's history once; what is skipped and why.
- The automation and outbound translation docs: `onHistory`, skip by default.
- [The read-side analysis](../analysis/read-side-fed-from-an-extension-point.md): its
  [§4.2](../analysis/read-side-fed-from-an-extension-point.md#42-what-replays-exist) table and
  [RSQ4](../analysis/read-side-fed-from-an-extension-point.md#11-open-questions) point to this plan;
  [RSQ7](../analysis/read-side-fed-from-an-extension-point.md#11-open-questions)'s revisit
  condition is met once [CU3](#cu3-an-extension-point-replays-for-one-subscriber) exists.

## Out of scope

- **Schema evolution:** old event shapes read by new code. It happens at the declaration site and
  in the schema check, not in a catch-up.
- **A view fed straight from an extension point**: still dropped
  ([§8](../analysis/read-side-fed-from-an-extension-point.md#8-recommendation)); this plan is the
  refill it would need.
- **Rebuilding into a second table and switching reads** (zero-downtime rebuild): after
  [CU7](#cu7-a-changed-view-is-emptied-and-caught-up-again), if a view's rebuild window is too long.
- **Removing rows whose source event changed meaning:** replaying the log re-creates them, since the
  old event is still in it; that is a repair of its own.
- **Budgets, rate limits, cost estimates** for very large logs: hooks in `catchUp` (batch size,
  pause) only.

## Open questions

**CUQ1. Does a new Extension whose target slice already has other writers catch up?**
**Recommendation: yes, by default, with `catchUp: false` on the Extension to opt out.** The drop
makes a repeat harmless, and a target with other writers is usually a slice that notes one fact
from several sources, where history is wanted. Revisit if an Extension turns up whose historical
commands would be wrong as business facts rather than repeats.

**CUQ2. While a consumer catches up, should its live deliveries wait, or run alongside?**
**Recommendation: wait, and drop those at or before its checkpoint on release.** Alongside, a view
can be written by a newer event and then by an older one for the same row, and a counting view
counts the overlap twice. On AWS waiting is free (the queue holds them); locally it is a buffer per
consumer. Revisit if a catch-up is so long that holding live traffic is felt; then a second table
and a switch.

**CUQ3. How does the platform tell that a view changed?**
**Recommendation: a fingerprint of the state and consumed-event schemas, plus an explicit
`projectionVersion` for logic-only changes.** Hashing compiled code catches comment changes and
misses nothing only by accident; schemas are already canonical. Revisit if authors forget the
version often; then hash the projection's source text.

**CUQ4. Is a changed view emptied in place, or rebuilt into a second table?**
**Recommendation: emptied in place, on every adapter, first.** It is one small operation each
platform can offer; the second table needs aliasing per platform. Revisit for a view whose rebuild
takes long enough that its readers notice.

**CUQ5. What does replay mode do with a `PublishEventAsync` arm that queries?**
**Recommendation: run it and log it.** It is how a point enriches its event, and the result today
may differ from the result then, which is acceptable for a catch-up the consumer has never seen.
Revisit if a consumer's decision depends on the enriched value being the historical one.

**CUQ6. How does AWS read an aggregate log across entities?**
**Recommendation: a global secondary index on the log, keyed by the component name and the
recorded time with the sequence number as tiebreak, written only for logs a consumer reads.** It
needs no second log. Revisit if write cost matters; then a separate ordered log.

**CUQ7. Should the ledger's first run mark everything as caught up, even a part added in the same
deploy?**
**Recommendation: yes.** It cannot tell a new part from an old one on its first run, and replaying
into old parts is the risk rule 3 avoids. `catch-up <consumer>` covers the rare part that was
really new. Revisit never; it is a one-time migration.

**CUQ8. Should a catch-up be bounded in time (only the last 90 days)?**
**Recommendation: not now.** A bounded view lies about its counts unless every reader knows its
boundary. Revisit when a log is too large to replay in a working day.
