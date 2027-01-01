# Plan: stored events keep their meaning when their shape changes

**Date:** 2026-12-29 (first written for sury 11.0.0-alpha.5; rewritten against sury 11.1.0);
the format of old versions changed and the plan moved out of the backlog 2026-12-31<br/>
**Status:** Built 2026-12-31, every step but [EH10](#eh10-an-explicit-tag-key-also-names-the-partition) (dropped), on the local platform and on AWS (group 4:
deployed functions read old versions, [EH15](#eh15-deployed-functions-read-old-versions); an AWS deploy compares what its logs hold, [EH16](#eh16-an-aws-deploy-compares-what-its-logs-hold); what only a
deploy can show is a list for the author to walk through, [EH17](#eh17-the-aws-part-is-tried-and-described)). Follow-ups the steps name: the local Postgres backend
compares no stored shapes ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)); a deployed extension point with two or three mappings publishes from the first only
([EH19](#eh19-a-deployed-extension-point-finds-an-aliased-delegate)); what a function refused during a deploy is sent back by hand ([EHQ13](#6-open-questions)); the extension-point tables and view markers do not follow a pin ([EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses)); two GWT forms lack
`storedEvent` ([EH8](#eh8-tests-example-and-guide)); the views of a corrected upcast are named by event type and rebuilt by hand ([EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events)); and
giving up versions does not write the replacing upcast ([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)). Decided 2026-12-31: stored events are versioned, and
every step of this plan except [EH10](#eh10-an-explicit-tag-key-also-names-the-partition) (dropped) is built now, in [the order below](#order). The sury dependency is
met: core runs sury 11.1.0, the latest release.<br/>
**Relates to:**
[the versioning decision](Backlog/persisted-data-versioning-decision.md) (version stored data, or reset
it; decided for events with this plan) ·
[the sury 11 analysis](../analysis/done/sury-11-migration.md#c-native-event-schema-versioning-via-stransform)
(where this started, its opportunity C) ·
[the event format review](../analysis/event-format-and-meta-review.md#33-missing-fields) (`schemaVersion`) ·
[the schema evolution wedge](../analysis/plugin-definition-schema-evolution-wedge.md) (what one unreadable event did) ·
[the personal-field plan](a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md) (sealed fields are opened before an upcast) ·
[the documentation gaps](Backlog/docs-remaining-gaps.md#new-content) (the missing guide) ·
[changing an event that is already stored](../guides/changing-an-event-that-is-already-stored.md) (the whole process, for an app author)

**Questions and short answers**

- *Does sury need a new feature for this?* **No.** Everything needed is in 11.1.0. See [§2](#2-what-sury-can-do-today).
- *Is one coming?* **Only as an idea.** Sury's `IDEAS.md` has one line about `S.migrationFrom`, with
  no issue, pull request or code. It would not replace this plan. See [§3](#3-what-upcoming-sury-versions-may-add).
- *What is missing, then?* **Our side:** nothing writes a version, nothing reads one, and two
  decoders hide a changed shape. See [§1](#1-what-happens-today).
- *What if a tagged id is renamed?* **Its old events are never found**, and no upcast can help. See
  [§1.1](#11-a-renamed-tag-is-worse).
- *Who says whether old events are kept?* **Nobody; it follows from what a deployment is and whether
  the app is in production.** Until an app's first production deploy every deployment can be reset.
  From then on production and the shared deployments (alpha, staging) keep their events and need an
  upcast. See [§4.3](#43-which-deployments-keep-their-events).
- *Does every change need an upcast while an app is still being modeled?* **No.** Before the first
  production deploy none does, and afterwards only a shape that reached a kept deployment. See
  [EH3](#eh3-a-changed-event-shape-fails-the-build).
- *Is an upcast tried before production runs it?* **Yes.** The shared deployments keep their events
  too, so every upcast reads real old events there first. See [§4.3](#43-which-deployments-keep-their-events).
- *Is everything a change can do to stored events covered?* **No.** [§5](#5-what-an-upcast-cannot-do)
  lists what an upcast cannot do, and [EHQ9](#6-open-questions) and [EHQ10](#6-open-questions) are open.

- *Does a rename need an upcast?* **No.** A field, an id or an event can get a new name in the code and
  keep its stored name. That costs nothing, for any event. See [§4.4](#44-a-rename-that-keeps-the-stored-name).
- *Do commands get a version too?* **No.** A command that does not fit is refused and sent again;
  nothing has to be translated. See [EH12](#eh12-a-command-that-does-not-fit-is-refused).

**Id prefixes.** Steps are numbered EH1 to EH19 (**EH** for *event history*, the name this plan first gave to
an event's old versions), open questions EHQ1 to EHQ17.

**Reviewed 2026-12-31** against the decoders and stores in the code. What the review added: upcasts are
found by their log as well as their event type ([§4.2](#42-what-the-framework-does-with-it)), an event
with several producers has one versions file ([§4.1](#41-what-an-app-author-writes)), the read paths
[EH7](#eh7-old-events-are-upcast-on-read) had missed,
[EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events), and
[EHQ7](#6-open-questions) to [EHQ11](#6-open-questions). A second pass for aggregates added: an
aggregate's decision stops on an unreadable event too
([EH2](#eh2-an-unreadable-event-stops-a-decision)), the shape check has a test of its own
([EH3](#eh3-a-changed-event-shape-fails-the-build)), and a reader says whose events it reads
([EH7](#eh7-old-events-are-upcast-on-read)).

A third pass, for correctness and speed, added: an upcast is pure and a chain of upcasts is read and
written once ([§4.2](#42-what-the-framework-does-with-it)), sealed fields are opened by the stored
version's schema wherever they are opened ([EH7](#eh7-old-events-are-upcast-on-read)), a consumer may
not require what the producer made optional ([EH3](#eh3-a-changed-event-shape-fails-the-build)),
only a corrected upcast sets built data aside ([EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events)), and [EHQ13](#6-open-questions) on
retries that end before a deploy does.

A fifth pass took out everything an author had to remember: the `keep` command, the accepted reset
and the `wipes` number. What a deployment is for now decides ([§4.3](#43-which-deployments-keep-their-events)), the build compares with what
production holds ([EH3](#eh3-a-changed-event-shape-fails-the-build)), and each log keeps the shapes it was started with ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)).
[EHQ7](#6-open-questions) and [EHQ8](#6-open-questions) are decided; [EHQ15](#6-open-questions) to [EHQ17](#6-open-questions) are new.

A sixth pass, also on 2026-12-31, widened what is kept. Once an app is in production, its shared
deployments keep their events as production does, so an upcast is tried on real old events before
production runs it, and a shared deployment is not reset for one changed event
([§4.3](#43-which-deployments-keep-their-events), [EHQ15](#6-open-questions)). A reset is the answer only before the first production
deploy, for a review deployment and for a local store. Versions production never held can be given
up on purpose ([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)).

A fourth pass, on renames, added [§4.4](#44-a-rename-that-keeps-the-stored-name): a name changes in the code and stays as it is in the store.
It replaces the answer to [EHQ4](#6-open-questions) and most of
[EH10](#eh10-an-explicit-tag-key-also-names-the-partition), and brings [EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses) and
[EHQ14](#6-open-questions).

## In plain words

An event is stored once and read for years. If `ProductAdded` had a `name` and the code now calls it
`title`, every stored `ProductAdded` still says `name`. The app needs to know that the stored event is
the old kind, and how to turn an old one into a new one. Turning old into new on read is called an
*upcast*. This plan gives each event type a version number, stores it with the event, and lets the app
author write one small function, an upcast, per version.

## 1. What happens today

Run on 2026-12-29 against the compiled framework, with a stored
`{TAG: "ProductAdded", productId: "p1", name: "Lamp"}` and a current type that says `title`:

| Read by | `title: string` | `title?: string` |
|---|---|---|
| Aggregate log (`Message.decodeEvent`) | `title: ""`, invented, with a warning | `title` absent, **no warning** |
| DCB slices (`DcbDecode`) | event **dropped**, with a warning | `title` absent, **no warning** |

So a rename loses the value in all four cases, and three facts follow:

1. **Order matters.** `parseJsonTolerant` fills missing fields before anything could upcast. An upcast
   has to run before it, not after a failed decode as this plan first proposed.
2. **Trying the current shape first is not safe.** With an optional field the old event *fits* the new
   type. Only a stored version can tell them apart.
3. **A dropped event can make a decision wrong.** A slice that does not see `ProductAdded` decides as
   if the product did not exist.

`Message.meta.schemaVersion` exists and is stored, but no producer sets it. `deriveMeta` would also copy
a command's stamp onto the events it causes, which is wrong once it means "the version of *this* payload".

### 1.1 A renamed tag is worse

A slice finds its events by their stored tags. Run on 2026-12-29 with `productId` renamed to `itemId`
in every slice: the query asks for `itemId:p1`, the stored event is tagged `productId:p1`, and it is
not found. No decoder runs, so nothing warns. With the online shop's decisions, `AddProduct` then
accepts a product that exists, and `ChangeProductName` answers `ProductNotFound`. The append condition
uses the same tags, so it does not object.

| Change | Noticed today |
|---|---|
| A slice's only id tag removed | Yes, the boundary is refused |
| The id renamed everywhere | Only by `check:dcb-scope`, which covers this repository's examples and no other app |
| A second tag removed or renamed | Only if it is read across partitions, and only in the examples |
| A slice reads a field no slice produces | Logged as an error; the start goes on |

**A typed id avoids it.** With `itemId: ProductId.t` the tag key comes from the type, and the stored
event was found after the rename. The `key` inside the identity must then never change. The payload
field is still renamed, so a slice that reads it needs an upcast.

`@dcbTag("productId") itemId: string` also finds the event, but the boundary is refused when that
field is the slice's own id. That stays so: [EH10](#eh10-an-explicit-tag-key-also-names-the-partition) is dropped, and the pin below is the way.

**A pinned name avoids it too**, for a plain `string` id: `@as("productId") itemId: string` keeps the
stored name, the tag key and the partition, and the payload field needs no upcast ([§4.4](#44-a-rename-that-keeps-the-stored-name)).

## 2. What sury can do today

Each row was run on sury 11.1.0 with ReScript types.

| Need | In sury 11.1.0 | Result |
|---|---|---|
| Old shape to new shape | `old->S.to(next, ~custom={decode: Sync(up), encode: Never})` | Works, also when fields of `next` convert (string to float) |
| Several upcasts | Chain `S.to` | Works |
| Choose by version | `S.union` of objects with `s.tag("schemaVersion", "1")` | Works; an unknown version is refused |
| Old JSON to new JSON | `S.parseOrThrow(~to=old)`, the function, then `S.convertOrThrow(~from=next, ~to=S.json)` | Works |
| Tell old from new without a version | `S.union([current, old])` | **Unsafe**: an optional rename silently takes the first arm |
| The same, refusing unknown keys | `S.strict` on each arm | Refuses. `S.deepStrict` on the whole union did **not** reach the arms |
| Notice a changed shape | `S.toInputJSONSchemaOrThrow` | Usable. Custom `S.refine` rules do not show |

`S.transform`, which the earlier analysis named, is gone; `S.to` with `~custom` replaced it.

### 2.1 Why the upcast stays outside the event schema

The sury-native form is one schema that accepts every version. We should not use it for `eventSchema`:

- The framework *reads* `eventSchema` to find DCB tags, owners, personal fields and the published JSON
  schema. A chained schema shows its input side, which is the oldest version.
- Encoding through such a union failed in the test, because the old arm cannot be written.
- A consumer declares only the fields it reads (its `consumedEvent`), so an upcast into the producer's
  *type* does not help it. An upcast from JSON to JSON does, and every decoder then stays as it is.

So sury parses the old shape and writes the new one, and the framework picks the upcast.

## 3. What upcoming sury versions may add

11.1.0 (2026-11-04) is the latest release. Checked in the sury repository on 2026-12-29:

- **`S.migrationFrom`** is one line in
  [`IDEAS.md`](https://github.com/DZakh/sury/blob/main/IDEAS.md):
  `S.date.with(S.migrationFrom, S.string, <optionalParser>)`. Its behavior is not specified. By its
  example it lets one field accept an older *type*. That could shorten an upcast such as "`date` was a
  string", but it shows no version selection and no renames.
- **No open pull request** concerns versioning.

Nothing here needs to wait for sury. Two changes would be welcome, neither required: `S.deepStrict`
reaching union arms (useful in tests), and a stated guarantee that the JSON Schema output is stable
between releases, so that [EH3](#eh3-a-changed-event-shape-fails-the-build)'s file moves only when a
type does.

## 4. How it would look

### 4.1 What an app author writes

The event type changes in place. The old shape moves to a versions file beside it, together with the
function that turns it into the next version:

```rescript
// StateChange/AddProduct.res
@schema type event = ProductAdded({productId: string, title: string})

// StateChange/AddProduct_Versions.res
@@reventless.versions

module ProductAdded = {
  module V1 = {
    @schema type event = ProductAdded({productId: string, name: string})

    // `name` is now called `title`.
    let upcast = (ProductAdded({productId, name})) =>
      Next.ProductAdded({productId, title: name})
  }
}
```

There is one module per event, and in it one module per old version. A version holds two things: what
the event looked like, and how it becomes the next version. `Next` always means the next higher
version, or the current type after the highest one. `ProductAdded` is now at version 2: one more than
its number of old versions. The compiler checks both sides of the function.

**The next change.** Products can now be added as drafts, so the event gains a required `listed`. The
shape it had until now becomes `V2`, above `V1`:

```rescript
// StateChange/AddProduct.res
@schema type event = ProductAdded({productId: string, title: string, listed: bool})

// StateChange/AddProduct_Versions.res
@@reventless.versions

module ProductAdded = {
  module V2 = {
    @schema type event = ProductAdded({productId: string, title: string})

    // Before drafts existed, every added product was listed.
    let upcast = (ProductAdded({productId, title})) =>
      Next.ProductAdded({productId, title, listed: true})
  }

  module V1 = {
    @schema type event = ProductAdded({productId: string, name: string})

    // `name` is now called `title`.
    let upcast = (ProductAdded({productId, name})) =>
      Next.ProductAdded({productId, title: name})
  }
}
```

`ProductAdded` is now at version 3. **`V1` did not change**: its `Next` was the current type and is now
`V2`, which has the same shape. An old version is never edited again, with one exception: a rename
in the code reaches the names the newest `upcast` writes after `Next.` ([§4.4](#44-a-rename-that-keeps-the-stored-name)).

**The newest version comes first**, because a ReScript module sees only what stands above it.

**What the author does not write.** The PPX works it out ([EH5](#eh5-versions-files-in-the-ppx-and-the-generator)):

| Worked out | From |
|---|---|
| The event type | The outer module's name |
| The version number | The inner module's name |
| `Next` | The next higher version; for the highest, the slice's or aggregate's spec, known from the file name |
| The list of all versions | Every version module in the file |

**Where the file sits.** Old versions belong to an event type, not to a slice:

- **A slice's event:** beside the slice that produces it. Several slices may produce the same event
  type; they must agree on its shape already (`validateProducedAndConsumed`). The old versions are
  written once, beside any one of them, and a second versions file for the same event type is refused
  ([EH5](#eh5-versions-files-in-the-ppx-and-the-generator)).
- **An aggregate's events:** in `Aggregate/Product_Versions.res`, with one outer module per event of
  that aggregate.

**An old version keeps its own copy of the app's types it uses.** If `V1` named the app's `Address`
type, a later change to `Address` would change `V1` too, and it would no longer describe what is
stored. The copy is declared inside the version module.

Run on 2026-12-31 with the code of [§4.2](#42-what-the-framework-does-with-it), with `Next` and the list
written by hand, since the PPX part is not built:

| Stored | Read as |
|---|---|
| version 1: `{productId: "p1", name: "Lamp"}` | `{productId: "p1", title: "Lamp", listed: true}`, through both functions |
| version 2: `{productId: "p1", title: "Lamp"}` | `{productId: "p1", title: "Lamp", listed: true}`, through the second |

A version 3 event is at the current version and is returned as stored. These mistakes did not compile:
a detail of the next version left out, and `Next.` forgotten, with the new details or with the old ones.

`listed: true` is right because the author knows it held for every old event. Where no such value is
known, make the new field optional instead of inventing one.

A new optional field needs none of this, as today.

### 4.2 What the framework does with it

```rescript
module type Shape = {
  type event
  let eventSchema: S.t<event>
}
module type Version = {
  include Shape
  module Next: Shape
  let upcast: event => Next.event
}

// Where the event is stored: one aggregate's log, or the log the plugin's slices share.
type source = Aggregate(string) | Slices

type step = {source: source, eventType: string, from: int, upcast: JSON.t => JSON.t}

let make = (~source, ~eventType, versions: array<module(Version)>): array<step> =>
  versions->Array.mapWithIndex((version, i) => {
    module V = unpack(version)
    {
      source,
      eventType,
      from: i + 1,
      upcast: json =>
        // A recorded event: its shape is checked, not a value type's rule.
        Semantic.readingRecorded(() => json->S.parseOrThrow(~to=V.eventSchema))
        ->V.upcast
        ->S.convertOrThrow(~from=V.Next.eventSchema, ~to=S.json),
    }
  })
```

**An upcast is found by its source and its event type.** The event type alone is not enough: in the
aggregates example, `Category` and `Product` of one plugin both have an event `Added`. Slices share
one log and one set of event types, so their source is the same for all.

**The old shape is read as a recorded event** (`Semantic.readingRecorded`), as the decoders do today.
Otherwise a value type's rule that was tightened later would refuse an old value inside the upcast.

**An upcast is pure.** It runs on every read of an old event, for as long as the event is stored. An upcast
that reads the clock, a random value or anything outside the event gives a different event on the
next read, and two decisions over the same history can then disagree. The same old event must always
give the same new one. The compiler cannot check this; [EH4](#eh4-the-eventversions-module)'s test
form runs each upcast twice and compares, and the guide says it.

**A chain is read once and written once.** `make` above reads and writes JSON at every upcast, so an
event three versions behind is parsed three times and written three times, on every read. The PPX
knows the whole chain, so for each version it writes one function that leads straight to the current
shape, on typed values:

```rescript
// Generated for V1: both upcasts, with no JSON between them.
let v1ToCurrent = v => v->ProductAdded.V1.upcast->ProductAdded.V2.upcast
```

The framework then parses the stored event once with the old version's schema, calls that function,
and writes once with the current schema. `make` stays as the hand-written form. This sketch was not
run.

**An event at the current version costs one lookup and one comparison.** So does every event of a
type without old versions. The table from source and event type to the upcasts is built once for each
decoder, not for each event.

For the file above, the PPX adds `module Next` to each version and one line at the end, which can also
be written by hand:

```rescript
let versions = EventVersions.make(
  ~source=Slices,
  ~eventType="ProductAdded",
  [module(ProductAdded.V1), module(ProductAdded.V2)],
)
```

No cast is needed; the types stay inside the closure. A prototype of the walk from the stored version
to the current one was run on 2026-12-29. It used an earlier way of writing the upcasts; what an upcast does
is the same. The source and `readingRecorded` were added by the review of 2026-12-31 and were in
neither run:

| Stored | Result |
|---|---|
| version 1, two upcasts behind | current shape; a consumer reading only `title` decodes it |
| current version | returned untouched |
| newer than the code | refused |
| stamped 2, but shaped like 1 | refused |
| old shape with an *erased* personal field | field renamed, still erased |
| old shape with a personal field still *sealed* | refused, so opening comes first |

On write, `meta.schemaVersion` is the event type's current version, a whole number
([EH1](#eh1-the-stamp-belongs-to-one-message)). On read:

1. Take the version from `meta.schemaVersion`; absent means 1.
2. At the current version, go to step 5.
3. Open sealed personal fields **with the old version's schema**, which knows the old field names.
   Opening does not happen in the decoder everywhere ([EH7](#eh7-old-events-are-upcast-on-read)).
4. Apply the upcasts in order. A failed upcast, or a version newer than the code, is an error naming the
   event type and the versions, never the values.
5. Decode as today.

**An event without details.** A stored event is a type name and its details. Sury reads an event
without details (`| ProductArchived`) as the bare name, and one with details as an object. The shared
function converts in both directions, so an upcast can lead from an event without details to one with
them, and back.

### 4.3 Which deployments keep their events

Whether old events are kept is not said in the code and not set for each deployment. It follows from
two things the framework knows already: **whether the app is in production**, and **how the
deployment is fed**.

| The deployment is | Until the app's first production deploy | From then on |
|---|---|---|
| Production | There is none yet | **Kept.** Never reset |
| A shared deployment: an environment of `environments.yaml` that a branch or tags feed (alpha, staging, a demo) | Can be reset | **Kept**, like production |
| A review deployment (one per pull request), the local platform, a stack that is not listed | Can be reset | Can be reset |

A deployment that keeps its events is called a **kept deployment** below. For a kept deployment, a
change its events cannot be read through needs an upcast or a pinned name. For any other, such a
change stops the deployment, which says so and names the reset command.

**Known from** (read in the code on 2026-12-31):

- **Production:** `purpose: production` in `environments.yaml`, or, without that file, a stack in
  the production list (`prod` and `main` unless set otherwise). `ShellEnvironment.resolve` gives
  this answer today, from `DeploymentProvenance` and `Util_HostUiDomain.resolveProdStacks`.
- **Shared or review:** the environment's feed, which `Reventless.Environments` already tells apart
  (`Shared` with a branch or tags, `ReviewOf` a pull request). The purpose plays no part beyond
  `production`.
- **Without the file,** only the production stacks are kept: nothing says which other stack is
  shared.
- **In production:** the shape file ([EH3](#eh3-a-changed-event-shape-fails-the-build)) is on the branch that feeds production.

**Why the shared deployments are kept too.** Kept only on production, an upcast would meet real old
events for the first time there. And a shared deployment would be reset, with everything it holds,
whenever one event that had not reached production changed again.

So an author never says "keep" and never "accepts a reset":

- **A change every kept deployment's events can be read through** (an upcast, a pinned name, a new
  optional field) goes everywhere without anybody doing anything.
- **A change they cannot be read through** fails the build ([EH3](#eh3-a-changed-event-shape-fails-the-build)).
- **A shape that reached no kept deployment** changes freely: work on a developer's machine or in a
  pull request, and everything before the first production deploy. A local store or a deployment
  that stored the older shape refuses its next deploy or start and names the command that resets it
  ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)).
- **Nothing is reset by itself**, on AWS or locally.

**What it costs.** A shape that only a shared deployment ever stored gets a version and an upcast of
its own, and they stay in the code although production never held them. At run time that is a few
small functions more in a chain that is read once and written once ([§4.2](#42-what-the-framework-does-with-it)). A team that
reworked an unreleased event many times can give those versions up on purpose
([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)).

**What "reset" is.** It deletes a deployment's stored events and the views built from them. This plan uses no other word for it; "wipe" appears only in names that exist (the tag `reventless:wipeable`) or were proposed and dropped (the `wipes` number). Nothing
brings them back, except data that can be made again, such as seed data. The tool that does it
(`seed:reset`) keeps its own gates: the stack's name is on its list, the stack says
`reventless:wipeable`, and the operator types the stack's name. Those gates do not follow the
purpose and stay as they are: deleting is the one act where a wrong guess costs data. A stack the
tool will not reset is told what it lacks. A shared deployment on the tool's list can so still be
reset by a person: when it asks, before the first production deploy, and afterwards only on purpose
([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)).

**Production's events are given up by no command.** That is [EHQ17](#6-open-questions).

[the guide](../guides/changing-an-event-that-is-already-stored.md) tells the whole of this for an app author.

### 4.4 A rename that keeps the stored name

A name in the code and the name in the store need not be the same. ReScript's `@as` pins the stored
name, on a field and on a case:

```rescript
// Before: ProductAdded({productId: string, name: string})
@schema type event =
  | @as("ProductAdded") ItemListed({
      @as("productId") itemId: string,
      @as("name") title: string,
    })
```

The code says `ItemListed`, `itemId` and `title`. The log, the tags, the queries and the deliveries
keep saying `ProductAdded`, `productId` and `name`. Nothing stored changes, for old events or new
ones, so there is no version, no upcast and nothing to run on a read. An event that is not renamed
pays nothing, and neither does one that is.

Run on 2026-12-31 against the compiled `reventless-spec`, with the type above, the tag written by
hand (`@s.matches(DcbTag.string)`) and a `consumedEvent` that pins the same names:

| Asked | Result |
|---|---|
| A stored `{TAG: "ProductAdded", productId: "p1", name: "Lamp"}` decoded | `ItemListed({itemId: "p1", title: "Lamp"})` |
| The same value encoded | The stored form, unchanged |
| The tags of the event (`DcbTag.extractTags`) | `productId:p1` |
| The tag keys by event type | `ProductAdded` has `productId` |
| The slice's partition (`DcbScopeInference.resolvePartitions`) | `productId` |
| `DcbDecode` with the consumer's type, asked for `ProductAdded` | The event, under the new names |

The probe was a test file that was deleted after the run. It did not go through the PPX: see below.

**When to pin, and when to write an upcast:**

| Change | Way |
|---|---|
| A field, an id or an event gets another name, and nothing else changes | Pin the stored name |
| A value changes: its type, its meaning, a new required field, a removed one | An upcast ([§4.1](#41-what-an-app-author-writes)) |
| The old word must disappear from the store too | An upcast for a field; not possible for an id or an event ([§5](#5-what-an-upcast-cannot-do)) |

**What comes with a pin:**

- **Every reader pins the same name.** A slice that lists the event in its `consumedEvent` under the
  new name, without the pin, asks for a name nothing is stored under.
  [EH3](#eh3-a-changed-event-shape-fails-the-build) refuses that already, since it compares stored
  names: the consumed name has no producer.
- **A pin is frozen.** Changing or removing it changes the stored shape, which the check sees as the
  breaking change it is.
- **The stored name stays visible** where the framework shows names as stored: the event browser, log
  lines, the shape file, and the names an extension point publishes. For the published names that is
  wanted: they are a contract with other plugins.
- **The PPX does not know pins yet.** Its passes judge a field by its name in the code: `itemId` is
  tagged because it ends in `Id`, and a field renamed to `item` would lose its tag without a word.
  [EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses) makes every pass use the pinned name. Until then, pin only fields that carry no marker, or
  keep the `Id` ending.

**Several renames.** Nothing adds up. A pin holds the one stored name, and each later rename
changes only the name in the code:

```rescript
@as("name") title: string   // the first rename
@as("name") label: string   // the second: the pin is as it was
```

It is the same for a case: `@as("ProductAdded") ItemListed`, then `@as("ProductAdded") ItemPublished`.
There is still one pin, no version and no upcast, after any number of renames. With upcasts, each rename
of a field would add a version.

- **Renamed back.** `@as("name") name` says nothing. The pin is removed; the stored shape is the same
  with it and without it, so the check passes.
- **An old name wanted again.** After `name` became `title`, a new field called `name` would be
  stored as `name` too, which `title`'s pin holds. A new event `ProductAdded` beside
  `@as("ProductAdded") ItemListed` is the same case. The new one needs another stored name, and so
  carries a pin from its first day (`@as("displayName") name`). [EH3](#eh3-a-changed-event-shape-fails-the-build) refuses two fields of one event,
  and two events of one log, with the same stored name. Not checked: what the compiler and sury do
  with it on their own.
- **Which name is pinned.** A name needs a pin only once a kept deployment holds it ([EH3](#eh3-a-changed-event-shape-fails-the-build)). Renames
  before that change the stored name, and a store that held the old one is reset ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)). So the
  pinned name is what the field was called when it first reached a kept deployment, not its first
  name ever.
- **An event that has old versions.** The stored shapes in the version modules do not change. Two
  things do, and [EH5](#eh5-versions-files-in-the-ppx-and-the-generator) holds the rules: the old versions are named by the event's *stored* name, and the
  newest `upcast` writes the current type's names in the code, so it follows the rename.

## 5. What an upcast cannot do

- **Rename a DCB tag key, or change the partition.** Tags are stored beside the event and indexed. An
  upcast changes what is read, not what is found ([§1.1](#11-a-renamed-tag-is-worse)). The *field*
  can be renamed in the code while the key stays ([§4.4](#44-a-rename-that-keeps-the-stored-name)).
  [EH3](#eh3-a-changed-event-shape-fails-the-build) refuses such a change even when an upcast exists. If
  the key must change on an event a kept deployment holds, the events are copied into a new log with new
  tags ([EHQ17](#6-open-questions)).
- **Rename an event type in the store.** Slices query by type name, so the old name would have to be
  queried too. The name in the code can change while the stored one stays ([§4.4](#44-a-rename-that-keeps-the-stored-name),
  [EHQ4](#6-open-questions)).
- **Split one event into two, or make two into one.** An upcast leads from one event to one event of the
  same type ([EH4](#eh4-the-eventversions-module)). Keep the old event and record new ones beside it.
- **Seal a value that was stored in plain form.** A field marked `@pii` after events were stored is
  read through the marker from then on, but the old values stay readable in the log, and erasing the
  person's key does not remove them. See [EHQ9](#6-open-questions).
- **Let older code read newer events.** After a rollback the older code meets events it has no upcast
  for and refuses them ([EHQ3](#6-open-questions)). A rollback after new events were written needs the
  newer code again, or, on a deployment that is not kept, a reset.
- **Translate a command.** Commands have no versions and no upcasts. One that does not fit the code
  that receives it is refused ([EH12](#eh12-a-command-that-does-not-fit-is-refused)).
- **Fix what was already built from the events.** View rows, snapshots and stored work items were
  made from the events as they were read then.
  [EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events) says what is set aside and what
  is rebuilt.
- **Version another plugin's contract.** Extension points have
  [their own protocol versions](../../packages/doc/docs-framework/architecture/extension-point-protocol-versioning.md).

## Steps

### EH1 The stamp belongs to one message

**Built 2026-12-31.** `schemaVersion?: int`; neither `deriveMeta` nor `deriveStableMeta` copies it.

`deriveMeta` stops copying `schemaVersion`. `MetaEnvelopeTest` asserts the copy today and changes
with it.

**The field becomes a whole number:** `schemaVersion?: int`, from 1 up, where absent means 1. It is a
`string` today.

- The framework compares it ("newer than the code?") and counts with it (the upcasts from the stored
  version to the current one). A string would be parsed on every read, and a parse can fail.
- A string also accepts `"2.0"`, `"v2"` and `""`, each of which would need a rule.
- Nothing is lost by the change: no producer has ever set the field, so no stored event holds a
  string. If the envelope is ever mapped to an outside format that wants text, the number is written
  as text there.

**It is set on events only.** Commands have the same meta and no version
([EH12](#eh12-a-command-that-does-not-fit-is-refused)). The field's comment says so, so that nobody
sets it on a command with another meaning.

### EH2 An unreadable event stops a decision

**Built 2026-12-31.** `Message.UnreadableEvent` names the event type and the field. `DcbDecode`
gives a decision's `read`, which raises it, beside a view's `decode`, which warns and skips; a
slice refuses the command with the platform code `UnreadableEvent` (cause `INFRASTRUCTURE`). An
aggregate's replay fails, naming the aggregate; a read model's mapping warns and skips. The fill
stays for the envelope, and for the event details of a schema registered with
`Message.healOnRead`, which the plugin registry's `PluginSpec` is. The newer-version case and its
cause of its own come with the versions ([EH7](#eh7-old-events-are-upcast-on-read)). Chosen alone, and asked of the author with the run's first question: the error code
`UnreadableEvent`.

`DcbDecode` tells "not a type I consume" apart from "a type I consume, but unreadable". A state-change
slice fails on the second. Views keep warning and skipping, so one bad event does not block a
projection.

**An aggregate's decision stops too.** Its log is read by `Message.decodeEvent`, which today fills a
missing required field of the event with an empty value and goes on
([§1](#1-what-happens-today)). For the details of a recorded app event the fill is taken out: replay
fails, naming the aggregate, the event type and the field. Read models that project the event warn
and skip, like views. The fill stays for the envelope and for the framework's own records, where
[the schema evolution wedge](../analysis/plugin-definition-schema-evolution-wedge.md) put it.

One case is not skipped by any part: **an event whose version is newer than the code**
([EHQ3](#6-open-questions)). A view that skipped it during a deploy would miss that row until it is
rebuilt. Every part fails on it, so the delivery is tried again and the new code reads it. Whether
the tries last long enough is [EHQ13](#6-open-questions).

A caller who waits for a command's answer and meets this during a deploy gets `CommandRejected` with
a cause of its own, so a client can send the command again instead of showing an error.

### EH3 A changed event shape fails the build

**Built 2026-12-31.** `EventShapes` (in `reventless-spec`) reads each case's stored shape off the
schema, with its version, the tag keys its schema annotates and its writers' partition, and says why
kept events cannot be read through a change. The `check-event-shapes` bin (`pnpm run
check:event-shapes`, in CI) writes and compares `<plugin>/event-shapes.json`, reads the kept files with
`git show` off the branches `environments.yaml` names (a branch absent on the remote holds nothing; one
on the remote but not fetched fails with the fetch), and refuses a first upcast while production's
branch holds no record. `generate-plugin` exports `aggregateEventSchemas` and writes
`tests/EventShapes_GWT.res`, which fails on a stale record (the kept comparison needs git and stays in
the bin). `validateProducedAndConsumed` refuses a reader that requires what its producer makes
optional (and accepts one that makes a required field optional); its findings are a start refusal
(`event-shape-mismatch`) and fail the generated boundary test, which is now given the aggregates' events.

The review of the first group (2026-12-31) found, and the same day fixed: the registry's commands
and the plugin extension point's commands and events had lost their healing (now registered with
`healOnRead`, the registry's commands in `PluginDecision`, since the PPX replaces `commandSchema` after
the spec's last line); the comparison called an added union member, a new optional field inside a list
and a new optional personal field breaking; a view's or an automation's reading stopped the start
although no generated test checks it (only slices' findings stop it now; the others are logged as
before); a command refused only by a value type's rule was told to try again (it is now `UnfitCommand`
with the cause `DOMAIN`, and the queue lets it go); an envelope without its payload was given an
invented one; and the check read an unpushed local branch as what production holds (only the remote's
branch now, where there is a remote).

Found while building: the compiler already refuses two cases, or two fields, under one stored name
(`Duplicate literal`, `defined several times`), so the check adds nothing there. The tag keys recorded
are those the schemas annotate, not the inferred read scope. Chosen alone 2026-12-31: a deploy
wrapper (`generate-plugin --aws`) is not checked on its own, since it stores its wrapped plugin's events.

`pnpm run check:event-shapes`, with a committed file that records, for each event type, its version,
its JSON Schema, **its tag keys and its partition key**. The JSON Schema alone is not enough: it does
not show a tag key, such as the one inside an identity.

| Change | Result |
|---|---|
| New optional field, tagged or not | `check:event-shapes:update` records it. Old events do not have the value, so no read by it misses them |
| A field, an id or an event renamed with its stored name pinned | No change at all: the file holds stored names ([§4.4](#44-a-rename-that-keeps-the-stored-name)) |
| Any other change to the fields of an event a kept deployment holds | Fails, naming the event type and field, until upcasts lead from every kept version to the current one |
| Tag key or partition key changed or removed; a tag added to a field old events already have, on an event a kept deployment holds | Fails **even with an upcast**, since stored events keep their old tags. The field can keep its stored name; the key cannot change |
| A field newly marked `@pii`, on an event a kept deployment holds | Fails until [EHQ9](#6-open-questions) is decided |
| Any change to a shape no kept deployment holds | `check:event-shapes:update` records it |

The file also records the shape of every old version, and a change to one of those that a kept
deployment holds fails too: it describes events that are already stored.

**What it compares with: what the kept deployments hold** ([EHQ7](#6-open-questions), [§4.3](#43-which-deployments-keep-their-events)). Not a list
somebody has to keep up, and not the developer's last commit.

- **A kept deployment's shapes are those of the shape file on the branch that feeds it**
  (`environments.yaml`; for a deployment fed by tags, the newest such tag; without the file, the
  branch named as the production stack). The check reads those files from git and compares with each.
  Nobody runs a command to say what is kept: reaching that branch is the moment.
- **No shape file on the production branch yet:** the app is not in production, nothing is kept, and
  every change passes ([§4.3](#43-which-deployments-keep-their-events)).
- **An upcast is needed from every version a kept deployment holds.** In an app that is in
  production, a shape pushed to the branch of a shared deployment is fixed from then on, and the next
  change of it is a new version.
- **A version on none of those branches** has been stored by no kept deployment, so its shape and
  its upcast may still change: on a developer's machine and in a pull request. A local store or a
  review deployment that stored it in between refuses its next start ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)).
- **A branch can hold a shape its deployment never stored,** when the deploy after a push failed.
  The shape is fixed all the same. That costs at most one version nobody needed.
- **A branch cannot be read** (a shallow clone, no remote): the check says so and fails, with the
  fetch that fixes it. The deploy workflow fetches the branches.
- **The last gate is the deployment itself.** Git says what a deployment *should* hold; the log says
  what it does ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)). They differ after a deploy from another branch, and then the log decides.

**The file is refreshed as the other committed checks are**: `check:event-shapes` fails when it is
stale, and `check:event-shapes:update` rewrites it. Forgetting that fails the build; it cannot pass
unseen. It is not written by `generate-plugin`, for the reason `LifecycleModel.res` is not: it needs
the compiled schemas, which the build makes after the generator ran.

Copying a log's events into a new log with new tags is a change stored events cannot be read
through. It is done for production by its operator, outside this check ([EHQ17](#6-open-questions)).

**Events of a package.** A plugin that lists a package in `slicesFrom` stores that package's events in
its own log. The file records them too, so a package update that changes a shape without bringing an
upcast fails the app's check ([EHQ10](#6-open-questions)).

**It runs in every app**, not only in the examples here: as a `reventless-spec` bin, and as a test
that `generate-plugin` writes. The test is a file of its own (`tests/EventShapes_GWT.res`), written
for every plugin. The DCB boundary test cannot carry it: it is written only for a plugin with slices
and is handed only their schemas (`Plugin.dcbSliceSchemas`), so a plugin made of aggregates would go
unchecked. For an aggregate the file records each event's version and JSON Schema; there are no tag
keys and no partition key to record.

Two fields of one event may not share a stored name, and neither may two events of one log. A pin
makes that possible: `@as("name") title` beside a new `name` ([§4.4](#44-a-rename-that-keeps-the-stored-name)). The check names both.

A consumer may not require what the producer made optional. A new optional field passes without a
upcast (the first row above). If a slice then declares that field as required in its `consumedEvent`,
every older event is unreadable to it, and with
[EH2](#eh2-an-unreadable-event-stops-a-decision) its decision stops. Read in the code on 2026-12-31:
`validateProducedAndConsumed` checks that a consumed field exists and that its type fits, not this.
It gains the rule: a field optional where it is produced is optional where it is consumed.

In the same step, a slice that consumes an event or a field no slice produces is refused.
`Dcb_Builder` only logs the findings of `validateProducedAndConsumed` today; they become a start
refusal and fail the generated boundary test.

### EH4 The EventVersions module

**Built 2026-12-31.** `reventless/spec/src/components/EventVersions.res`. A version written by hand
carries `let version` beside its `event`, `Next` and `upcast`, so a number comes from the module and
not from its place ([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)); `make` chains the steps, `direct` takes the one typed function the PPX
writes, and `ofVersions` collects those. The current version is one above the highest old one unless
it is given. `table` refuses two lists for one source and event type; `register`/`current` hold the
process's (the generated `Plugin.res` registers its plugin's). `read` returns an event at the current
version untouched, refuses one newer than the code (`Newer`), one without an upcast (`NoUpcast`) and
one the upcast does not take (`Failed`), naming the type and versions only. A version's tag keys are
checked against the next one's (`make`) or the current shape's (`direct`) when the list is built; an
upcast that returns another event type is refused on read. Both sides of an upcast are read as a
recorded event, so a rule tightened since does not refuse an old value.

`reventless/spec/src/components/EventVersions.res`: `Version`, `make`, `currentVersion` and `upcast`, as
in [§4.2](#42-what-the-framework-does-with-it). It works without the PPX, so it is tested on its own. It
refuses a version whose tag keys differ from the next one's, an `upcast` that returns another event
type, and two lists of versions for the same source and event type. Its tests include two aggregates with an
event of the same name, an old value that breaks a rule its value type gained later, an event
without details that gains one, and each upcast run twice on the same event with the same result. The tag refusal needs an old version to exist;
[EH3](#eh3-a-changed-event-shape-fails-the-build) covers a tag renamed without one.

### EH5 Versions files in the PPX and the generator

**Built 2026-12-31.** `VersionsInference` in the PPX, as described below, with two additions found
while building: each `upcast`'s result is typed `Next.event`, since the spec's `consumedEvent` often
shares the case name and the compiler would otherwise take the last type; and an outer module may say
`let current = N` for versions given up ([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)). The field passes run inside each version (`version_field_passes`,
the spec pipeline's field-marker passes). `generate-plugin` skips `_Versions` files as components, lists
them (and a `slicesFrom` package's) as `eventVersions` in `Plugin.res`, registers them with
`EventVersions.register` as the module loads, and passes them to the event-shapes test; the duplicate
check reads the files' top-level modules. The PPX suite covers the refusals; `VersionsFileTest` (core)
reads old events through a versions file in a slice folder.

`@@reventless.versions` adds `module Next` to each version and `let versions` at the end of the file, as
in [§4.1](#41-what-an-app-author-writes). For each version it also writes the one function that leads
straight to the current shape ([§4.2](#42-what-the-framework-does-with-it)). It refuses, naming the module:

- a missing number (`V1` and `V3`, but no `V2`);
- a lower version above a higher one;
- a version without an `event` type or without an `upcast`;
- an `event` type that has other than one case, or a case whose stored name is not the outer
  module's name.

**Old versions are named by the stored name.** The outer module is `ProductAdded` for an event stored as
`ProductAdded`, whatever the case is called in the code after a rename ([§4.4](#44-a-rename-that-keeps-the-stored-name)). The module's name and
the event type given to `EventVersions.make` then never change.

**A rename in the code touches one place in a versions file.** The newest version's `upcast` builds a value
of the current type, so it writes that type's names as the code has them:
`Next.ProductAdded({productId, title: name})` becomes `Next.ItemListed({itemId: productId, label: name})`.
Nothing else in the file changes: the version modules' `event` types hold stored names, and a lower
version's `Next` is the version above it. A rename that forgets this does not compile, so it cannot
go wrong unseen.

**A version is copied as it is written, pins included.** When the current shape becomes a new
version module, a field written `@as("name") title: string` is copied that way. The version then
describes the same stored shape, and its `upcast` reads `title`.

An `upcast` with the wrong result type is reported by the compiler where the version is used, which is
the generated `versions`. The PPX gives that code the position of the `upcast`, so the error shows there.

It also runs the field passes inside each version, two modules deep. Today `PiiInference` handles
top-level types only, so an `@pii` in a version would be missed. A versions file under `Aggregate/`
is treated as the aggregate's spec is: an `@pii` field with no subject is about the aggregate, and is
opened under the stream id.

`generate-plugin` collects the files and passes one list per plugin, because any slice may read any
event of its boundary. It gives each file its source: the aggregate for a file under `Aggregate/`,
the slices' shared log otherwise. It refuses a second versions file for an event type that several slices
produce ([§4.1](#41-what-an-app-author-writes)), naming both files, and it collects the versions files of
the packages the plugin lists in `slicesFrom` ([EHQ10](#6-open-questions)).

The file-name table of the app developer rules gains `<SpecStem>_Versions.res` for `Aggregate/` and
`StateChange/`, and the spec name derivation strips `_Versions`.

### EH6 Events are stamped on write

**Built 2026-12-31**, where the two logs take an event rather than in the two callbacks: the aggregate
log's `append` stamps each sealed event under `Aggregate(<name>)`, the DCB log's under
`SlicesOf(<its service>)`, both from `EventVersions.stampOf`, so an event without old versions stays
unstamped. The first-upcast rule is in `check-event-shapes` ([EH3](#eh3-a-changed-event-shape-fails-the-build)).

Checked 2026-12-31 by reading the code before this release, the question below: its `meta` schema
says `schemaVersion?: string`, and the tolerant parse fills only what is missing, so a number there
fails the whole envelope wherever the meta is parsed (a slice's read, every delivery): older code
refuses a stamped event there rather than misreading it. An aggregate's replay before this release
reads only the item's event and data, not its meta, so it would read a stamped event as version 1.
That is the case the two-deploy rule below exists for.

`Aggregate_Callback` and `StateChangeSlice_Callback` set the event type's current version. A type
without old versions is version 1 and stays unstamped, so existing apps store what they store today.

**Reading is deployed before the first stamp is written.** Code from before
[EH7](#eh7-old-events-are-upcast-on-read) ignores the stamp, so it cannot refuse a newer event as
[EHQ3](#6-open-questions) asks; it reads a version 2 event as if it were version 1.

- **In the framework:** this step is not released before
  [EH7](#eh7-old-events-are-upcast-on-read). The same release, or a later one.
- **In an app:** the first stamp is written by the deploy that brings the app's first upcast. That
  deploy must not also be the one that brings the framework release that reads versions, because
  the parts it has not replaced yet still run the older framework. The app deploys that framework
  release once, and its first upcast in a later deploy.
- **The check says it:** [EH3](#eh3-a-changed-event-shape-fails-the-build) records in the shape file
  that the app was built on a framework that reads versions. A first upcast in the same change as
  that record fails, naming the two deploys.
- **To test before the first stamped deploy:** what the tolerant decoder of already deployed code
  does with a number in a field it expects as text. Not checked.

Checked 2026-12-31: these two are the only places an app's event reaches a log, through
`EventLog_Operations.append` and `DcbEventLog_Operations.append`. The other places that build a
message's meta (`EventMapper_Callback`, the inbound translation, automations) send commands. The
counter's `CountFinished` is the framework's own event and has no old versions
([EHQ10](#6-open-questions)).

### EH7 Old events are upcast on read

**Built 2026-12-31, for the local platform and the in-process readers.** `DcbDecode.makeDecoder` takes
`~versions` (the process's table, `EventVersions.current`, or `none` for another plugin's published
events) and every read gives `~version` and `~source`; `Message.decodeEvent` and `decodeEvent'` take
them too, so a reader without them does not compile. Sealed fields are opened by the stored version's
schema (`EventVersions.schemaOf`, in `DcbDecode`, `Message.upcastEnvelope` and the aggregate log's
`openStored`) before the upcast. A reader's source is `EventVersions.sourceOf(meta.service)` (or its
mapping's `sourceName`): an aggregate the generated `Plugin.res` registered, else the slices' log. An
event newer than the code raises `Message.NewerEvent` in every part: a decision refuses the command with
the cause `VERSION`, a view or a replay fails so the delivery is tried again. The GWT harnesses pass the
process's versions, and their log entries and sourced events carry an optional stored version for
[EH8](#eh8-tests-example-and-guide).

The review of the second group (2026-12-31) found, and the same day fixed: the process's versions were
keyed by event type alone, so on a local platform hosting several plugins one plugin's versions applied
to another's event of the same name (a plugin's `Slices` lists are now registered under its slices' log,
`SlicesOf("<Plugin>DcbEventLog")`, the service its slice events carry, and a list registered again is not
a second one); an old event without details that gained one could not be read by a slice; the flow
harness read an aggregate's stored event with the slices' versions; the deployed view entry point
dropped an event newer than the code (it now reads through the versions and throws such an event on);
and the PPX constrained a named `upcast` wrongly and ignored a computed `current`. Versions files are
only safe together with stamping ([EH6](#eh6-events-are-stamped-on-write)), which lands in the same release.

Follow-up, decided alone 2026-12-31 (the AWS side cannot be run here): the AWS entry points load spec
modules by URL and never import the generated `Plugin.res`, so no versions are registered there. A
deployed function would read an unstamped old event as current and write new events unstamped, so,
after the third group's review, the AWS platform refuses a plugin whose events have old versions at
deploy and preview (`Plugin_BuiltHook.onEventShapesHook`). Registering them needs a module the
generator writes with only the versions and the aggregate names, and its URL in each Lambda's handler
configuration; the refusal goes when that is built.

### EH8 Tests, example and guide

**Tests and limits built 2026-12-31.** `Stored_GWT.event` reads raw stored JSON of a version as the
runtime does, and the forms offer it: `storedEvent(~version, json)` in `Decision_GWT` (slice and
aggregate), `Projection_GWT`, `MultiSourceProjection_GWT`, `Automation_GWT`, `OutboundTranslation_GWT` and
`SideEffect_GWT`, and `givenStoredEvents` in `Flow_GWT` (slice and aggregate steps); `StoredEventDecisionGwtTest`
runs a slice's decision on one and reads an aggregate's. Not offered yet: `EventMapping_GWT` and
`Delegate_GWT`, and each form tested both ways. `VersionedReplayTest` holds the three limits, measured
against the same read without versions in the same run (on 2026-12-31: a replay of 100,000 events
23 ms as before, 35 ms with the lookup; 88 ms three versions behind; a slice's first read 56 ms as
before, 111 ms of old events).

**Example and guide built 2026-12-31.** In `online-shop-dcb`, `OrderPlaced`'s `productIds` became
`items` with `PlaceOrder_Versions.res`; the CancelOrder decision, the Orders view and the AutoShipOrder
automation each have a scenario reading a stored version 1. In `online-shop-aggregates`, Category's
`Added` gained a required `featured` (`Category_Versions.res`), read by its decision and the
Categories view, and the Products view reads a stored Product `Added` beside it unchanged. The dcb
example runs locally only. The aggregates example also deploys to AWS by hand, to the `pr-verify`
stacks, where it reads its old `Added` since group 4 ([EH17](#eh17-the-aws-part-is-tried-and-described)); the hybrid example, deployed to alpha, has no
old versions. The app developer's page is
[Changing an event that is already stored](../../packages/doc/docs-app/changing-stored-events.md); it
replaces "Message Versioning" in
[messages.md](../../packages/doc/docs-framework/internals/messages.md#message-versioning), and
[the process guide](../guides/changing-an-event-that-is-already-stored.md) says what is built.

Found while building: the first-upcast rule of [EH6](#eh6-events-are-stamped-on-write) fires on these examples, since the repository's `main`
holds them without a record. Neither has a production deployment, so each now has an
`environments.yaml` that names none: the dcb example's lists no environment, the aggregates
example's only its `pr-verify` stack, as a test environment (corrected 2026-12-31 in
[EH17](#eh17-the-aws-part-is-tried-and-described); before, its empty list also left the hand deploy matching no environment). (For a while the rule was narrowed to a production record of
a framework that reads no versions; the third group's review showed that left it dead, since every
record says it reads them, and it fires again while production's branch holds no record.)

- A GWT form that gives a stored event as raw JSON with a version, so an app can test its upcasts. It
  is offered wherever a scenario gives events: in `Decision_GWT`, which serves an aggregate's decision
  and a slice's alike, and in the forms of the parts that read events (`Projection_GWT`,
  `MultiSourceProjection_GWT`, `Automation_GWT`, `EventMapping_GWT`, `SideEffect_GWT`,
  `OutboundTranslation_GWT`, `Delegate_GWT`, `Flow_GWT`). Each form is tested once with an
  aggregate's event and once with a slice's, where the part can read both.
- A renamed field in one online-shop example, read by a decision, a view and an automation.
- In the aggregates example, a changed `Added` of one aggregate beside the unchanged `Added` of
  another.
- Replay of 100,000 events, with and without old versions, against today's time. Three numbers are
  held to a limit: a log with no old versions at all (the cost of the lookup alone, which should not show),
  a log of old events three versions behind, and a slice's first read of a long partition of old
  events, which no snapshot shortens.
- The schema evolution guide the [documentation gaps](Backlog/docs-remaining-gaps.md#new-content) ask for,
  written from [the process guide](../guides/changing-an-event-that-is-already-stored.md), which describes the plan and is brought up to date as each
  group lands. It
  replaces "Message Versioning" in
  [messages.md](../../packages/doc/docs-framework/internals/messages.md#message-versioning), which
  recommends upcasting although the framework has none.

### EH9 A deployment refuses events its code has no upcast for

**Built 2026-12-31, for the local platform.** `Plugin_Builder.make` hands each plugin's record
(`EventShapes.ofPlugin`) to `Plugin_BuiltHook.onEventShapesHook`, outside any `Output.apply`. The local
platform's hook (`LocalEventShapes`) keeps the record in its SQLite store (`event_shapes`), compares a
start with it through `EventShapes.start` (the same rules as [EH3](#eh3-a-changed-event-shape-fails-the-build)), keeps event types the code no longer has, and
throws a `StartRefusal` (`stored-events-unreadable`) that names the reset; `seed:reset` removes the
record with the events. A store in memory holds nothing and is not compared.

Not built either: the reset taking away one event type's record when no such event is stored;
`seed:reset` removes a plugin's whole record. Follow-up.

Follow-up, decided alone 2026-12-31 as the smaller, reversible step: the AWS side ([EHQ6](#6-open-questions), at deploy,
outside an `Output.apply`, reading a record item beside each log) and the local Postgres backend are not
built. Both need a store item and a read at deploy that cannot be tried here; the hook is where they
plug in. Until then the build check ([EH3](#eh3-a-changed-event-shape-fails-the-build)) is the gate for a deployed stack, and the refusal's wording
for production and shared deployments is not used yet. The AWS side was built later the same day in
[EH16](#eh16-an-aws-deploy-compares-what-its-logs-hold), which uses that wording; the local Postgres backend is still a follow-up.

**Each log keeps the shapes it was last started with**: for every event type, its version and its
shape as [EH3](#eh3-a-changed-event-shape-fails-the-build) records it. There is no number to raise and nothing to accept. At each deploy and each
start the framework compares what the log says with what the code has:

| The log was started with | The code has | Result |
|---|---|---|
| A version and shape | The same version, the same shape or one with only new optional fields | Starts; the record is brought up to date |
| A version and shape | The same version, another shape | Refused, naming the event type and both shapes |
| A version | A higher version, and a versions file whose module for the log's version has the log's shape | Starts |
| A version | A higher version, and no such module, or one of another shape | Refused: the code has no upcast from what is stored |
| A version | A lower version | Refused: older code ([EHQ3](#6-open-questions)) |
| A tag key or a partition key | Another one | Refused: stored events keep their tags |
| Nothing recorded, and no events | Anything | Starts and records |
| Nothing recorded, but events | Anything | Starts and records, so existing apps start |

**What the refusal says depends on whether the deployment is kept** ([§4.3](#43-which-deployments-keep-their-events)):

- **Production:** *The catalog's log holds `ProductAdded` at version 1 with `name`; this code has no
  upcast from it. Add an upcast, or pin the stored name.* It names no reset command. The build
  should have failed first ([EH3](#eh3-a-changed-event-shape-fails-the-build)); this is the gate behind it.
- **A shared deployment of an app that is in production:** the same two sentences. Then: *If these
  versions were given up on purpose, reset this deployment: `pnpm run seed:reset` in the platform's
  folder* ([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)).
- **Any other deployment,** and every deployment of an app that is not in production: the first
  sentence, then: *This deployment's events can be reset: `pnpm run seed:reset` in the platform's
  folder.*
- **The local platform** is never kept and refuses at start, naming the local reset. A store kept in
  memory holds nothing and never refuses.
- **No refusal resets anything.**
- Whether the app is in production is read at the deploy as the build reads it ([EH3](#eh3-a-changed-event-shape-fails-the-build)). Where
  that cannot be read, the message gives both ways out and says which applies when.

**Why the shapes, and not a number in the code.** A number says that somebody declared a reset. The
shapes say what this log holds, so they also catch what nobody declared:

1. `ProductAdded` is at version 1 on the kept deployments, with `name`. An upcast renames it to
   `title`: version 2 is `{title}`. A developer's local store gets this code and stores events
   stamped 2.
2. Before the change is pushed, a required `listed` is added. Version 2 is changed in place to
   `{title, listed}`, which [EH3](#eh3-a-changed-event-shape-fails-the-build) allows: no kept deployment holds version 2.
3. The local store still holds events stamped 2 without `listed`. Its next start is refused: the
   same version, another shape.

The same happens to a kept deployment if somebody deploys to it from another branch than the one
that feeds it. The refusal then says that the shape in between was stored after all and needs a
version of its own.

- **The shapes are kept, not a hash of them.** A new optional field changes a hash and harms
  nothing; the comparison is the one [EH3](#eh3-a-changed-event-shape-fails-the-build) makes.
- **It is strict.** A log is refused for a changed shape even if it stored no event of that type
  since, because an aggregate's log cannot be asked by event type. The reset tool can take a single
  event type's record away when no such event is stored, and the refusal says so.
- **A version module is checked against the store.** When the code has a higher version than the
  log, the module for the log's version must have the log's shape. A versions file that does not describe
  what is stored fails at the deploy, not on the first old event.
- **It costs** one small record for each log. Every store keeps it beside the events, and the reset
  tools (`seed:reset`, the local reset) remove it with them. Where the comparison runs on AWS is
  [EHQ6](#6-open-questions).

This was not run.

### EH10 An explicit tag key also names the partition

**Dropped 2026-12-31** ([EHQ14](#6-open-questions)). Nothing is built for this step;
[EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses) takes its place.

It would have let `@dcbTag("productId") itemId: string` stand on a slice's own id. That is refused
today, because the event is tagged `productId` while the partition is derived from the field name
`itemId`. A pinned name does the same with less: `@as("productId") itemId: string` keeps the tag key
and the partition, as the run in [§4.4](#44-a-rename-that-keeps-the-stored-name) shows, and it keeps
the payload field's stored name too, which `@dcbTag("productId")` does not. Until
[EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses) is built, a typed id is the way ([§1.1](#11-a-renamed-tag-is-worse)).

### EH11 A corrected upcast sets aside what was built from old events

**Built 2026-12-31, as far as what exists allows.** A versions file's `let corrected = N` reaches each
of its lists (the PPX passes it) and the shape record. An aggregate's snapshot hash takes the sum of
its lists' `corrected` numbers once one is raised, so the snapshots built before are set aside and the
state is replayed; nothing changes for an aggregate never corrected. `check-event-shapes --update`
names each event type whose `corrected` rose, saying that the views reading it are to be rebuilt and
that open work items keep the old value. The rebuild itself waits for
[the catch-up from the stored log](a-part-added-later-catches-up-from-the-stored-log.md), which is not
built; until then the local platform's view rederive is the way.

**A new upcast sets nothing aside.** A snapshot or a view row that exists was built by the code of its
time from the shape of its time, so it is right. An upcast says how an old event reads *now*; it does
not change what the event meant. Throwing snapshots away on every new upcast would replay every
aggregate in full after the deploy, and rebuild every view that reads the event, for no gain. What
does change with the upcast is handled already: a state that gains a field has a new schema, which
sets its snapshots aside as today, and a view whose own shape changed is rebuilt as a changed view.

**A corrected upcast is different.** If an upcast gave a wrong value and is fixed, everything built
through the wrong upcast is wrong, and nothing shows it: the upcast keeps its number.

- **The author says so** (decided 2026-12-31). A versions file holds a number, `corrected`, beside its versions. Raising it
  says: what was read through these upcasts before is not to be trusted.
- **Snapshots.** The hash that keeps a snapshot takes that number in, beside the state's schema. A
  raised number sets the aggregate's snapshots aside and the state is replayed.
- **Views.** The check ([EH3](#eh3-a-changed-event-shape-fails-the-build)) names the views that read
  an event whose `corrected` number rose. They are rebuilt from the log, by
  [the catch-up from the stored log](a-part-added-later-catches-up-from-the-stored-log.md).
- **Stored work items** of automations and outbound translations hold details taken from events at
  the time. They are not rebuilt. The guide says so, and that an open item keeps the old value.
- **In-process caches** end with the process, which a deploy replaces.
- **What a decision already recorded** from the wrong value stays recorded. No rebuild reaches it.

### EH12 A command that does not fit is refused

**Built 2026-12-31.** `Message.decodeCommand'` heals only the envelope, refuses a field the command's
case does not declare, and raises `Message.UnfitCommand`. The three places refuse it with
`CommandTopic_Helpers.refuseUnfit`: the code `UnfitCommand`, the new cause `VERSION`
(`VersionMismatch`), and an `Error` for the queue. Forwarded commands are decoded by the extension
point, not here, so they are left as they are ([EHQ12](#6-open-questions)). Chosen alone, and asked of the author with the run's first question: the names
`UnfitCommand` and `VERSION`.

A command is a request, not a stored fact. It needs no version: one that does not fit can be refused
and sent again by code that knows the current shape. Today it is neither refused nor translated.
Read in the code on 2026-12-31, not run: `Message.decodeCommand'` uses the same tolerant decoder as
stored messages, so for a command of an older shape:

| Change | What happens today |
|---|---|
| A required field renamed or added | The field is filled with an invented empty value, a warning is logged, and the command is **executed**. Its event is stored with that value |
| An optional field renamed | The old command fits the new type. The value is dropped, with no warning |

The first is worse than a misread event. An upcast can repair how an event is read; an event recorded
from a misread command is a wrong fact that stays.

**Where an older command comes from:**

- a queue, during a deploy: async commands, and the follow-ups of automations and event mappings;
- a delayed command, made now and delivered later;
- a dead-letter queue that is redriven days later;
- a browser tab with the old client. This one is refused already, by the GraphQL schema.

**What changes:**

- **No value is invented for a command.** `decodeCommand'` decodes strictly. The fill of the send
  time (`withSentAt`) stays, since the framework sets it and no sender does.
- **An unknown field is refused** ([EHQ12](#6-open-questions)). Only this notices a renamed optional
  field. `S.strict` is put on each case of the command type; `S.deepStrict` on the whole type did not
  reach the cases ([§2](#2-what-sury-can-do-today)).
- **The refusal names the command and the field, never the values.** A caller that waits gets
  `CommandRejected`; a queued command is retried and then parked.

**The guide says how a command is changed:**

- In one deploy a command may gain an optional field, and nothing else.
- A rename takes two deploys: accept both names, then drop the old one when the queues are empty.
- After a breaking change, commands in a dead-letter queue are discarded or entered again by hand,
  not redriven.

**Tests:** an older command with a required field missing, and one with an unknown field, each on
the three places that decode commands (`CommandTopic_Callback`, `StateChangeSlice_Builder`,
`DcbCommandTopicEntryPoint_Ops`); each is refused and no event is recorded.

### EH13 A pinned name is the name every pass uses

**Built 2026-12-31.** `Util.stored_field_name` and `Util.stored_case_name` in the PPX; `DcbTagInference`
(tagging and the `*Ids` key), `ReferenceInference` (the `*Ids` key) and `PiiInference` (the subject,
named either way, written as stored) use them, and `@readWhole` and `@authorize` use the case helper.
The PPX suite compares a pinned event with the unpinned one; `PinnedRenameTest` is the probe of
[§4.4](#44-a-rename-that-keeps-the-stored-name), through the PPX in a slice folder.

Left, decided alone 2026-12-31 as the smaller step: the translation tables of an extension point
name a case by its name in the code, and the PPX cannot see a pin on a type in another file; the
structure check refuses that name, so it is not silent, and the table is written by hand. The view
state markers (`@id`, `@index`, …) still use the name in the code; a view is rebuilt when its shape
changes, so it holds no stored events. A follow-up takes both when an app pins one.

[§4.4](#44-a-rename-that-keeps-the-stored-name) works where a schema is all that is read. The PPX passes read the field as it is written in the
code (`pld_name`), so a pin is invisible to them. Read in the PPX source on 2026-12-31:

| Pass | Uses the code name for | With a pin today |
|---|---|---|
| `DcbTagInference` | Whether a field is tagged at all (the `Id` and `Ids` endings) | `@as("productId") item` is not tagged |
| `DcbTagInference`, `ReferenceInference` | The key of a list field (`productIds` gives `productId`) | The key follows the code name |
| The marker passes that name a sibling (`@pii`'s subject, `@compositePartitionTag`) | Finding the other field | Not checked |

- **Each pass takes the pinned name where it has one.** One helper gives a field's stored name, as
  `AuthorizationInjection` and `ReadWholeInference` have one for a case.
- **Tests:** for each field marker ([the app developer rules](../../.claude/rules/app-developer.md)
  list them), a pinned field gives the same schema as the unpinned field of the old name. For a
  case: `@readWhole`, `@authorize`, and the tables an extension point derives from its `switch` arms.
- **The probe of [§4.4](#44-a-rename-that-keeps-the-stored-name) becomes a test**, this time through the PPX and in a slice folder.
- **The file-level rules say it:** the pinned name is the stored one, and the one tags, partitions
  and published names are made from.

With it a rename needs neither a reset nor an upcast.

### EH14 Versions production never held can be given up on purpose

**Built 2026-12-31, except the rewrite of the versions file.** `check-event-shapes --update --give-up
ProductAdded:2-3` (or `aggregate:Category/Added:2-3` where several logs have the event) records
`ProductAdded (slices): 2 to 3` in the shape file's `givenUp`, which `--update` keeps from then on,
and says that every shared deployment that stored those versions must be reset. It refuses while
production's record holds one of the versions or cannot be read, while the versions file still
describes one, for a range that reaches the current version, and for an event no plugin has. The check accepts a shared deployment's version that was
given up, and never production's; a local store that stored one refuses its start and names the reset.
The outer module's `let current = N` keeps the numbers ([EH5](#eh5-versions-files-in-the-ppx-and-the-generator)), and the version's number comes from its module's
name ([EH4](#eh4-the-eventversions-module)).

Follow-up, decided alone 2026-12-31 as the smaller step the plan allows ("can wait for the first team
that asks"): the command does not yet write the replacing upcast. Composing it from the removed
modules means moving their code, whose `Next` the PPX gives, into the one left; for now the author
writes that upcast, which the plan expects them to simplify anyway.

A shared deployment keeps its events once the app is in production ([§4.3](#43-which-deployments-keep-their-events)), so a shape that only it
stored keeps its version. An event reworked four times before a release then carries four versions.
Nothing is wrong with that, and nobody has to do anything about it. A team that wants them gone can
give them up:

- **One command** takes an event type and replaces the versions between production's and the
  current one by a single upcast, put together from the ones it replaces. The author can then
  simplify it.
- **Only versions production does not hold.** A version on the production branch is never given up
  this way ([EHQ17](#6-open-questions)).
- **The numbers stay.** With production at 1 and the code at 4, the versions file then holds `V1` alone,
  and the current version is still 4. No stamp ever changes its meaning, and events production
  stores later are stamped 4 like the shared deployment's. So a version's number comes from its
  module's name and not from its place in the list ([§4.2](#42-what-the-framework-does-with-it) counts places and changes with this).
- **The shape file says what was given up**, for example `ProductAdded: 2 to 3`. The check accepts
  the missing versions only with that line and only when the production branch does not hold them.
  A reviewer sees it.
- **Every shared deployment that stored those versions must then be reset.** Its next deploy is
  refused, and the refusal names the command ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)). The command says so before it writes anything.
- **What is lost:** the new upcast has read no real old event. Its tests ([EH8](#eh8-tests-example-and-guide)) are all it has
  before production runs it.

Left unused, it harms nothing, so it is not a step that can be forgotten. Not run, and designed no
further than this.

### EH15 Deployed functions read old versions

**Built 2026-12-31.** `generate-plugin` writes `src/PluginEventVersions.res` where a plugin has
versions files, and takes it away where it has none any more: the versions lists, the aggregates'
names, the slices' log and the module's own URL, registered as it loads. `Plugin.res` takes its
`eventVersions` from it. `EventVersions.register` keeps the URLs (`EventVersions.modules`).

Decided alone 2026-12-31, as the smaller change that no builder can leave out:

- **The URLs travel in the code archive**, not in `HANDLER_CONFIG`. `Util_Bundle.buildCodeArchive`,
  which every runtime builder calls, writes them as `eventVersions.json` beside `sliceModules.json`
  and adds the packages that hold them. So the archive and its list cannot disagree, a function that
  serves several plugins gets each plugin's module, and the 4 KB environment does not grow. A support
  function that does not fire the cold-start seam (`~bundleRuntimeExtensions=false`) gets neither.
- **They are loaded in the cold-start seam** (`RuntimeExtensionsReady.mjs`, `EventVersionsLoader`),
  which every entry shell awaits before it builds the handlers that read events, rather than in
  each of the shells.
- **A function fails at its start** when its archive holds a package with a
  `src/PluginEventVersions.res.mjs` that its list does not name. The check reads the archive, so it
  holds whichever builder made it.

The entry points, checked against the code: the aggregate and DCB command functions read and store
events; the view (`StateViewSliceEntryPoint`), read model, automation (which also serves outbound
translations), event mapper and side-effect functions read them; the event collector reads its own
plugin's events through the extension mappings (another plugin's published events are read without
versions). `ProjectionEntryPoint_Ops` and `StreamRoutedEntryPoint_Ops` are helpers of those, with no
function of their own. The extension point, plugin extension point, task bucket, query resolver,
heartbeat, change feed relay and migration functions read no app event. The Postgres DCB log keeps
the whole meta, so the stamp survives it. The AWS deploy refusal is gone in the same commit.

**Tests** (`EventVersionsLoaderTest`): a code archive laid out as a function finds it loads its listed
module and then reads a slice's and an aggregate's old event as current and stamps new ones; an
archive whose list leaves the module out fails at the start; an archive without one loads nothing;
`buildCodeArchive` changes only for archives that load them; and every event-reading shell awaits the
seam. Starting each entry point's handler from its configuration with an old event was left out
here and is built in [EH18](#eh18-each-deployed-handler-reads-an-old-event).

Added 2026-12-31, after the other steps were built for the local platform. [EH7](#eh7-old-events-are-upcast-on-read) and [EH6](#eh6-events-are-stamped-on-write) work where
the generated `Plugin.res` is loaded, since loading it registers the plugin's versions. A deployed
function never loads it: each entry point loads the modules it needs by URL. So on AWS no versions are
registered, an old event would be read as current, and a new one would be stored without its version.
Until this step is built, an AWS deploy refuses a plugin whose events have old versions.

- **A generated module of its own.** `generate-plugin` writes a module that registers the plugin's
  versions and does nothing else: the versions lists, the names of its aggregates and the name of its
  slices' log, as `Plugin.res` registers them today. It imports the versions files and what they need,
  not the plugin's other components, so that a function's start does not grow with the plugin.
  `Plugin.res` uses the same module, so the two cannot differ.
- **Every function that reads or stores an app's event loads it before its first event.** Its URL
  travels in the function's handler configuration, beside the module URLs that are there. A function
  that serves several plugins loads one for each.
- **A function that does not get one fails at its start** when its plugin has old versions, naming the
  plugin. A builder that forgets the URL must not lead to a silent misread.
- **A plugin without versions files costs nothing:** no module is written and no URL is sent.
- **All entry points are covered**, on both event log backends (DynamoDB and Postgres): commands
  (`AggregateEntryPoint_Ops`, `DcbCommandTopicEntryPoint_Ops`), views and read models
  (`StateViewSliceEntryPoint_Ops`, `ProjectionEntryPoint_Ops`, `ReadModelEntryPoint_Ops`,
  `EventCollectorEntryPoint_Ops`), and `AutomationSliceEntryPoint_Ops`, `EventMapperEntryPoint_Ops`,
  `SideEffectEntryPoint_Ops`, `StreamRoutedEntryPoint_Ops`, outbound translations and the extension
  entry points. The step starts by checking this list against the code: which entry points decode or
  append an app's event, and which do not and why.
- **The deployed archive holds the module**, with everything it imports.
- **The refusal at deploy goes** in the commit that makes the last entry point read versions, not
  before.

**Tests:** for each entry point in the list, its handler is started from a handler configuration as
the deploy builds it and given an event of an old version; it reads the current shape. The two command
entry points also store an event, which carries its version. One test starts a function without the
URL and expects the failure.

### EH16 An AWS deploy compares what its logs hold

**Built 2026-12-31** (`Platform_EventShapes`). The generated `Main.res` reads the records with
`Platform.loadStoredEventShapes()` after the groups and before `deployPlugin`; the AWS platform's
`onEventShapesHook` compares each plugin through `EventShapes.start`, the rules of the local store,
and throws the `StoredEventsUnreadable` refusal; `deployPlugin` writes the compared records after
`P.make()`.

Decided alone 2026-12-31, each reversible before a release:

- **Where the record lies:** one small DynamoDB table per plugin stack, named by the project and
  the stack (`reventless-event-shapes-<project>-<stack>`), so the deploy can read it before it
  builds anything, one item per plugin. It carries the stack's tags, so `seed:reset` empties it with
  the event logs; it does so for both event log backends, since the Postgres DCB log changes nothing
  about where the record lies. Not the event log tables themselves: their streams feed the views,
  and a plugin with only a Postgres log or only aggregates has no one table of its own.
- **How it is written:** a `TableItem` resource that depends on every function the program made
  (`RuntimeEnvironment_Lambda.made`), so a preview writes nothing and a deploy that fails before
  its functions writes no record. The item carries the deploy's time, so every deploy writes it and
  a table a reset emptied gets the record back; the cost is a diff on that item at every preview.
- **Which deployment it is:** the stack is looked up among the `environments.yaml` above the
  program: a production environment gets the production wording; another shared one the kept wording
  when production's branch holds a shape record of any of the app's plugins, else the reset; a stack
  the file does not list (a review) the reset. Where there is no file, or the branches cannot be
  read, the refusal gives both ways out and says why it cannot tell.
- **A program that does not call `loadStoredEventShapes`** compares nothing and records nothing.
- **Permissions:** the deploying principal needs `dynamodb:Scan` on the table; a table that exists
  and cannot be read refuses the deploy, naming the permission.

**Tests** (`Platform_EventShapesTest`): every row of the table of
[EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for) against records read as the deploy
reads them, the wordings for production, a kept shared deployment, any other and an unknown one, a
table not there yet and one that cannot be read, that the hook writes nothing and a refused plugin
leaves nothing to write, that `write` registers the table and the item under Pulumi's mock runtime,
that every deploy's item differs (the record comes back after a reset), and the deployment read from
an `environments.yaml`. Not tried: a real deploy, and whether a function a builder makes inside an
`Output.apply` after the plugin is built is among those the record waits for. Both are on the list
of [EH17](#eh17-the-aws-part-is-tried-and-described).

[EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for) compares a start with the shapes the log was last started with, on the local SQLite store only.
This step does the same for AWS, at deploy, as [EHQ6](#6-open-questions) recommends. The table of [EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for) holds
unchanged, and so do its messages for production, for a shared deployment and for any other.

- **The comparison runs where a preview runs it too**: in the hook the plugin builder already calls
  (`Plugin_BuiltHook.onEventShapesHook`), outside any `Output.apply`. That hook cannot wait for a
  read, so the stored record is read before the plugin is built, as the generated `Main.res` already
  does for the groups (`Platform.loadProvidedGroups`).
- **A preview writes nothing.** The new record is stored by the deploy itself, and only when the
  deploy got as far as the functions that read it. A deploy that fails halfway must not leave a record
  that says the new code ran.
- **The record lies beside the events**, on both event log backends, so that `seed:reset` removes it
  with them. After a reset the next deploy must start and write a new one, although the deployment
  tool did not see the record go.
- **A first deploy, and a deployment from before this step,** have no record: they start, and the
  deploy records the shapes.
- **A record that cannot be read** (no permission, no connection) refuses the deploy and says so. Only
  a store that is not there yet counts as having no record.
- **Kept or not** is read as [EH3](#eh3-a-changed-event-shape-fails-the-build) reads it, from `environments.yaml` and the shape file on production's
  branch.

Not in this step: the local Postgres backend, and taking away the record of a single event type.

**Tests:** every row of the table of [EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for) against both backends' stores as the other AWS tests stand
them in; the three wordings of the refusal; that a preview stores nothing; and a deploy after a reset.

### EH17 The AWS part is tried and described

**Built 2026-12-31, as far as a run without a deploy can go.**

- **The example:** `online-shop-aggregates/environments.yaml` names its one deployment,
  `{ name: pr-verify, purpose: test, branch: pr-verify }`, and the note of [EH8](#eh8-tests-example-and-guide) says so. The first-upcast
  check passes because the example has no production: no branch feeds one, so no production runs a
  framework that reads no versions. Found on the way: with the empty list it had, the hand deploy from
  `pr-verify` matched no environment and deployed nothing (`deploy-reventless-aws.yml`, *Resolve
  environment*). The dcb example keeps its empty list; it has no deploy workflow.
- **The size of a handler configuration:** nothing of this group enters a function's environment.
  The versions list is a file in the code archive (`eventVersions.json`, [EH15](#eh15-deployed-functions-read-old-versions)) and the delegate's URL is read
  from the mapping file ([EH19](#eh19-a-deployed-extension-point-finds-an-aliased-delegate)), so `Util_LambdaEnvBudget` sees the keys and values it saw before. Checked
  by reading `Util_Bundle.buildCodeArchive` and the builders; there was nothing to measure.
- **The start of a function**, measured 2026-12-31 with
  [`scripts/measure-versions-start.mjs`](../../scripts/measure-versions-start.mjs) (21 fresh node
  processes each, median): the seam every shell awaits takes 24.2 ms with an archive of the
  aggregates catalog without a versions module and 26.2 ms with its `PluginEventVersions` (which
  loads `Category_Versions` and what it imports); the whole process 44.7 ms and 46.1 ms. A function
  that reads the plugin's events loads most of those modules for its handler anyway; one that reads
  none gets no versions packages since the group's review (below).
- **The documentation:** the documentation page gained *On AWS* (the two deploys, the comparison at
  deploy, and what happens to a message refused during a deploy); the process guide and this plan's
  status no longer say that AWS does not read old versions.
- **[EHQ13](#6-open-questions), what happens today** (read in the code, described on the page): a command through the API
  is refused at once with the cause `VERSION`; a queued command is tried 5 times, 180 s apart, then
  lands in one of the two shared dead-letter queues (14 days), whose function logs it and keeps it,
  and is sent again by a redrive by hand; an event a log's stream delivers is retried, holding back
  its shard, until newer code reads it or the stream drops it after 24 hours (the stream mappings
  set no retry limit).

**Group 4's review, 2026-12-31** (a second reader, over the diff of [EH15](#eh15-deployed-functions-read-old-versions) to [EH19](#eh19-a-deployed-extension-point-finds-an-aliased-delegate)). Fixed:

- Every archive that fires the cold-start seam carried the packages of every versions module, the
  query interceptor's too. `Util_Bundle.buildCodeArchive` takes `~readsAppEvents`, and the eight
  functions [EH15](#eh15-deployed-functions-read-old-versions) found reading no app event pass `false`: they get the list, and load only what
  their own packages hold (which they must, or the loader refuses them).
- The loader counted only real folders as an archive's packages, so a package linked into the
  archive escaped the check that every versions module it holds is listed. A link to a folder counts
  now; `DeployedHandlersTest`'s archive lists the aggregates catalog's module as a deploy would.
- The tests of an event newer than the code accepted any failure; they now expect `NewerEvent`, and
  the view and the read model no row.
- The counter's function reads app events and was in neither list: its shell is in the seam test
  now. It is not started in `DeployedHandlersTest`: it reads the events a count holds back in its
  counts table, and the test app has no count.
- The documentation page: an aggregate's command through the API fails rather than being refused
  with `VERSION`; a stream retries the whole batch; with the logs on Postgres the views get their
  events through a queue (5 tries, then the dead-letter queue). Step 4 of the list below stamped
  nothing (`Renamed` has no old versions).

Follow-ups, dated 2026-12-31:

- **The record can come before the functions** ([EH16](#eh16-an-aws-deploy-compares-what-its-logs-hold)). `Platform_EventShapes.write` depends on
  `RuntimeEnvironment_Lambda.made` as it stands after `P.make()`, but the aggregate, read model and
  task functions are made later, in `finish` calls inside `Output.apply`. An `up` that fails while
  updating one of them may already have written the record. Fixing it needs a point at which every
  function is known; it cannot be tried without a deploy. Until then a deploy that fails halfway
  should be followed by the same code once more before older code is deployed.
- **A retried stream batch repeats work:** the event mapper and the side effect fail the whole batch
  on a newer event, and with no bisecting a retry sends the commands and runs the side effects of
  the events before it again. A partial batch response would keep them done.
- **The Postgres logs are not tested** in `DeployedHandlersTest`, which delivers through DynamoDB
  streams and the API only.
- **The first record is not checked against the stored events** (added 2027-01-01,
  [EH16](#eh16-an-aws-deploy-compares-what-its-logs-hold)). Where a deployment has no record yet,
  `Platform_EventShapes.compare` records what the code stores today, and the local store's first
  start does the same. Events stored earlier in another shape go unnoticed, and later deploys
  compare with a record that is wrong about them. Seen on the hybrid example's alpha stack: 264
  `NotificationRequested` and 263 `NotificationDelivered` events were stored before `deliveryRef`
  became required, the first deploy recorded version 1 with the field, and the
  `NotificationDeliveries` view cannot read them. Every decision there still reads its events. Only
  an app that had events before this release can meet it, and at runtime it is named: a decision
  refuses, a view warns. To build when an app whose events cannot be reset moves to this release:
  - the first deploy warns when it finds no record but a log that is not empty (one item read), and
    names the command below; it blocks nothing;
  - a read-only command decodes a stack's stored events once with the current code, and lists the
    event types that do not fit, the field and the dates, without values;
  - the way out is an optional field, or an upcast whose old version has the field as optional, so
    that it reads events with and without it. To settle then: how that upcast passes the comparison
    with the wrong record.
- Kept as it is: `PluginEventVersions` imports the aggregates' spec modules for their names. A name
  written as text by the generator could differ from the one the spec computes and register the
  versions under a name nothing reads. `EventVersionsLoader.conventionPath` assumes a plugin's
  sources are in `src/`, as `generate-plugin` writes them. The reset the refusal names refuses a
  stack whose name is not `alpha`, `dev` or `pr-…`.

**For the author to walk through on the `pr-verify` stacks** (the run deploys nothing):

**Before step 1, the release** (corrected 2027-01-01): push alpha, and wait until its packages are
published and `build-lambda-layer.yml` has built the Lambda layer from them. A deployed function
loads `reventless-spec` from that layer, not from its code archive, and a `pr-verify` deploy takes
alpha's layer (`deploy-reventless-aws.yml`, *Resolve Lambda Layer ARN*). The layer of the last
release before this plan has no `EventVersions` module, which the new functions import as they
start: the deploy could succeed and its functions would then fail. The same push deploys the hybrid
example, which therefore gets the new framework before this walk-through.

1. **The framework first, no upcast:** on `pr-verify`, take the released alpha's tip and put
   `examples/online-shop-aggregates/catalog` back as it was before its upcast
   (`git show a58d40ae4 -- examples/online-shop-aggregates/catalog | git apply -R --exclude='*Plugin.res*'`,
   then `pnpm run generate` and a build in the catalog, which drop its versions module), commit,
   push, and run
   `gh workflow run deploy-online-shop-aggregates.yml --ref pr-verify`. The deploy finds no shape
   record, starts, and writes one with `Category.Added` at version 1. Note the commit, for step 5.
   CI is red on it: `DeployedHandlersTest` needs the versions module the commit removes. The deploy
   does not wait for CI.
2. Store a category (`Add` on `Category`) through the API, and note its id.
3. **The upcast in a later deploy:** move `pr-verify` to alpha's tip and deploy again. The
   deploy compares the record (version 1) with the code (version 2, an upcast from 1) and goes on.
4. Read the category in the Categories view: it shows `featured: false`, the upcast's value.
   `Rename` it: the decision replays the old `Added` and accepts, and the `Renamed` it stores is
   unstamped (it has no old versions). `Add` a second category: its `Added` carries
   `schemaVersion: 2` (look at the items in the Category log's table).
5. **The older code again:** move `pr-verify` back to the commit of step 1 and deploy. The preview, before anything
   changes, refuses with the reset wording: the log holds `Category.Added` at version 2, newer than
   that code.
6. Destroy the stacks, or run `pnpm run seed:reset` in `examples/online-shop-aggregates/platform-aws`.

- **The example.** `online-shop-aggregates` has an event with an old version since [EH8](#eh8-tests-example-and-guide), and it is
  deployed to AWS by hand (`deploy-online-shop-aggregates.yml`, stack `pr-verify`). Its
  `environments.yaml` and the notes of [EH8](#eh8-tests-example-and-guide) say it runs locally only; both are corrected. The
  first-upcast check ([EH6](#eh6-events-are-stamped-on-write)) must still pass for it, for a true reason.
- **The size of a handler configuration** is checked with the URLs in it (`Util_LambdaEnvBudget`),
  for the example with the most handlers in one function.
- **The start of a function** is measured with and without a versions module, as [EH8](#eh8-tests-example-and-guide) measures the
  reads.
- **The documentation** says what an app on AWS has to do: deploy the framework release that reads
  versions first, and its first upcast in a later deploy ([EH6](#eh6-events-are-stamped-on-write)). The process guide, the documentation
  page and the status of this plan no longer say that AWS does not read old versions.
- **What only a deploy can show is written down as a list to walk through**, for the author, on the
  `pr-verify` stack: deploy the example from before the change, store a category, deploy the version
  with the upcast, read the category in the view and change it with a command, then deploy the older
  code again and see it refused. The run does not deploy.
- **[EHQ13](#6-open-questions) becomes real with this group:** a message that a function refuses during a deploy may
  reach the dead-letter queue before the new code is there. The step measures nothing and builds
  nothing for it. It says in the documentation what happens to such a message today and how it is
  sent again.

### EH18 Each deployed handler reads an old event

**Built 2026-12-31** (`DeployedHandlersTest`, with `deployedFunction.mjs`). A small app of its own,
`DeployedShop` in the AWS package's tests, has one component of each kind, a slice event `ItemAdded`
and an aggregate event `Shelf.Stocked`, each with an old version 1, and its versions module
`DeployedShopVersions` as the generator writes one. Each test lays the code archive out as a deploy
writes it (the app's package, `eventVersions.json`, the assets a builder adds such as
`sliceModules.json`, `pluginDefinition.json` and `queueUrls.json`), puts the handler configuration in the
shape its builder writes into the environment, imports the entry shell and calls its exported
handler with a stream record, a queue message or an API invocation. Only the AWS calls are stood in
for: every DynamoDB, document client, SQS and SNS client sends through one prototype, which a store in
memory answers. What each test checks:

- the aggregate function, through its queue: the stored `"3"` is read as 3, and it stores `5` with
  `schemaVersion: 2`;
- the DCB command function, through the API: the stored item counts as one copy, the stored event is
  the second, with `schemaVersion: 2`;
- the view and the read model: the row written has the current shape;
- the automation and the outbound translation (one function serves both): the command sent, and what
  was handed to the outside service;
- the event mapper: the command sent; the side effect: what it was given; the event collector: what
  its extension point published.

An event newer than the code fails the delivery of each, and the DCB command function refuses its
command with `UnreadableEvent` and the cause `VERSION`, storing nothing. The aggregate function's
replay fails as well rather than refusing, as [EH7](#eh7-old-events-are-upcast-on-read) designs it.
The layout test runs the view in a process of its own, with the archive's resolve hook and the
framework as the layer's fallback: it reads the old event; with a copy of `reventless-spec` put into
the archive, the versions register in that copy and the handler writes no row.

**Tried once, 2026-12-31:** with `DEPLOYED_WITHOUT_VERSIONS=1` the archive carries no versions and all
eight old-event tests fail; the second layout test is the layout's failing case. Tried again after
[EH19](#eh19-a-deployed-extension-point-finds-an-aliased-delegate) and the group's review: the nine old-event tests fail (the aliased delegate's is the ninth),
and so do the two of the aggregates example, whose packages that mode leaves out.

**Fixed in this step:**

- **The side-effect function read no event at all:** a side effect's `module Id = Order.Id` compiles
  to nothing, and its shell, unlike the others, did not put a string id back. It does now.
- **The event mapper and the side effect dropped an event newer than the code:** they logged it and
  went on, so the delivery succeeded and the event was lost. They now fail the delivery.
- **The shells read the archive at `LAMBDA_TASK_ROOT`**, which Lambda sets to `/var/task`, instead of
  a hard-coded path, so a test can lay an archive out elsewhere; the archive files the event
  collector, the DCB and the automation functions read follow it.

A deployed event collector whose extension point mapping aliases its delegate failed at its start;
these tests found it, and [EH19](#eh19-a-deployed-extension-point-finds-an-aliased-delegate) fixes it. The event collector's test runs with the delegate
inline and aliased.

Added 2026-12-31. [EH15](#eh15-deployed-functions-read-old-versions) asks for these tests, and they were left out when it was built: its tests check
once, for all functions, that the versions are loaded. With the refusal at deploy gone, nothing shows
yet that a function's own handler reads an old event. This step is done before the work lands.

- **One test for each function that reads or stores an app's event:** the aggregate and the DCB
  command function, the view, the read model, the automation, the outbound translation, the event
  mapper, the side effect and the event collector.
- **It goes in where AWS does:** through the exported handler of the function's entry shell, with the
  handler configuration its builder writes and a message as the queue or the stream delivers it. Only
  the AWS calls are stood in for.
- **It gives the handler an event of an old version** and checks what came of it: the row that was
  written, the command that was sent, the decision that was made. The two command functions also
  store an event, and the stored one carries the current version.
- **An event newer than the code** fails the delivery, or refuses the command with the cause `VERSION`.
- **The versions reach the copy of the framework the handler reads with.** On AWS the framework comes
  from the Lambda layer and the app from the code archive. If the versions module loaded a second copy
  of `reventless-spec`, it would register there and the handler would read an empty table. One test
  lays the two out as they are deployed and shows that there is one table.
- **A test must be able to fail:** with the versions not loaded, each of them does. This is tried once
  for each and noted here.

A handler that turns out not to read an old event is fixed in this step. One that cannot be started in
a test is named here with the reason, and is not left out silently.

### EH19 A deployed extension point finds an aliased delegate

**Built 2026-12-31.** The PPX adds `let delegateModuleUrl = Delegate.moduleUrl` to an
`*_ExtensionPointMapping.res` file that has a `Delegate` and no such line; the six mapping files of
the examples are recompiled with it. `EventCollectorEntryPoint.mjs` takes the delegate from the
export, else imports it from that URL, else fails at its start naming the mapping file and saying
to rebuild it with the current PPX. For the archive, `Platform.ExtensionPoint` registers the
delegates' URLs under the mapping file's URL (`PluginRuntime_Builder.registerExtensionPointDelegates`),
and the event collector's archive adds their packages (`extensionPointModules`). No module type and
no handler configuration changed.

Tests: the PPX suite (an inline, an aliased and a hand-written URL); `DeployedHandlersTest` runs the
event collector with an inline delegate, an aliased one, one compiled without the URL (it fails at
its start, naming the file), and the aggregates example's two mapping files as they are compiled
(the catalog's publishes `ProductBecameAvailable` from a stored `Added`); `ExtensionPointDelegatesTest`
checks the archive's package list. With the entry point as it was, the four aliased cases fail.

**Checked, 2026-12-31: a deployed event collector leaves out the second and third mapping.**
`Platform.ExtensionPoint.Make2` and `Make3` hand on `Mapping1.moduleUrl` alone, and the entry point
builds one mapping from that one file, with the first delegate's event schema. The events of the
other delegates are then not decoded and nothing is published for them; the local platform, which
uses the compiled mappings directly, publishes all of them. `generate-plugin` writes `Make2` and
`Make3` where two or three mapping files name one extension point; no example in this repository has
that.
Follow-up: carry every mapping file's URL to the event collector.

Added 2026-12-31. The tests of [EH18](#eh18-each-deployed-handler-reads-an-old-event) found a fault that has nothing to do with versions. It is fixed
here because the example of [EH17](#eh17-the-aws-part-is-tried-and-described) has it.

An extension point's mapping file names the component it publishes from. An alias is the usual way for
an aggregate:

```rescript
module Delegate = Product
```

ReScript compiles an alias to nothing: the compiled file says `let Delegate;`, so its export is empty.
The deployed event collector (`EventCollectorEntryPoint.mjs`) takes the delegate from that export and
fails at its start. A delegate written inline is a real export and works, and so does the local
platform, which never goes through the compiled export. In this repository both mapping files of
`online-shop-aggregates` use the alias. Read in the code on 2026-12-31, not run.

- **The mapping file exports the delegate's module URL**, as an extension's mapping does already:
  there the PPX adds `delegateModuleUrl` (`gen_let_delegate_module_url`), for this same reason. It now
  adds it to an `*_ExtensionPointMapping.res` file too, unless the file has one.
- **The event collector imports the delegate from that URL** when the export is empty. A delegate that
  is there is used as today.
- **No module type changes.** The entry point imports the mapping file anyway and reads the URL from
  it. So `ExtensionPointMapping.T` and `Mapping`, their hand-written implementers and the handler
  configuration stay as they are.
- **Neither one nor the other** (a file compiled by an older PPX) fails at the start with a message
  that names the mapping file and says to rebuild it.
- **The archive holds the delegate's package**, also where that is not the mapping file's own.

**Tests:** the PPX adds the URL for an aliased and for an inline delegate, and leaves a hand-written
one. The event collector's test of [EH18](#eh18-each-deployed-handler-reads-an-old-event) runs with an aliased delegate and with an inline one, and the
follow-up noted there is taken out. The mapping files of `online-shop-aggregates` load through the
entry point as they are compiled.

To check in the same step and only note here: `Platform.ExtensionPoint` with two or three mappings
hands on the first mapping's URL alone (`Mapping1.moduleUrl`). Say whether a deployed event collector
then leaves out the others.

## Order

Decided 2026-12-31: all steps but [EH10](#eh10-an-explicit-tag-key-also-names-the-partition), which is dropped, are built now ([EHQ5](#6-open-questions)). The reasons the plan first gave for
waiting do not hold:

- **Stamping changes nothing until an app uses it.** An event type without old versions is never
  stamped ([EH6](#eh6-events-are-stamped-on-write)).
- **Reading has to be deployed before the first stamp.** Built only when the first log has to
  survive, it would come one release too late ([EH6](#eh6-events-are-stamped-on-write)).
- **Alpha is the cheapest time** to change the decoders' arguments and the type of `schemaVersion`.
  Later it is a migration.
- **A rename no longer needs an upcast** ([§4.4](#44-a-rename-that-keeps-the-stored-name)), so what
  upcasts are left for is smaller and clearer.

Four groups. The first three are each releasable on their own:

1. **What protects every app, with or without old versions:** [EH1](#eh1-the-stamp-belongs-to-one-message), [EH2](#eh2-an-unreadable-event-stops-a-decision), [EH3](#eh3-a-changed-event-shape-fails-the-build), [EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for), [EH12](#eh12-a-command-that-does-not-fit-is-refused)
   and [EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses).
2. **Reading:** [EH4](#eh4-the-eventversions-module), [EH5](#eh5-versions-files-in-the-ppx-and-the-generator), [EH7](#eh7-old-events-are-upcast-on-read), with the tests and the three measured limits of [EH8](#eh8-tests-example-and-guide).
   This group touches every read path of every app, so the limits are in place before it lands.
3. **Stamping and the rest:** [EH6](#eh6-events-are-stamped-on-write), [EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events), and the example and guide of [EH8](#eh8-tests-example-and-guide).
   [EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose) comes last and can wait for the first team that asks.
4. **AWS**, added 2026-12-31: [EH15](#eh15-deployed-functions-read-old-versions), [EH16](#eh16-an-aws-deploy-compares-what-its-logs-hold), [EH17](#eh17-the-aws-part-is-tried-and-described), [EH18](#eh18-each-deployed-handler-reads-an-old-event) and [EH19](#eh19-a-deployed-extension-point-finds-an-aliased-delegate). The first three groups were built for the
   local platform, where they can be tried. This group brings them to deployed functions, and it
   lands together with them.

**Nothing is left to answer before a group starts.** What shapes code that is costly to change
afterwards was decided on 2026-12-31: [EHQ11](#6-open-questions) (the name), [EHQ14](#6-open-questions) (the pin),
[EHQ16](#6-open-questions) (where the build reads the kept shapes) and the `corrected` number of
[EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events).

[EHQ9](#6-open-questions), [EHQ10](#6-open-questions) and [EHQ13](#6-open-questions) can be answered while building.

## 6. Open questions

**EHQ1. One version per event type, or per slice?**
**Recommendation:** per event type. Changing one event then leaves its siblings' versions alone.

**EHQ2. A number, or a hash of the shape?** This plan first proposed a hash. A hash changes with a
harmless new optional field and cannot say which of two shapes is newer.
**Recommendation:** a number derived from the upcasts, with
[EH3](#eh3-a-changed-event-shape-fails-the-build) noticing the change a hash was meant to notice.

**EHQ3. What does old code do with a newer event during a deploy?**
**Recommendation:** refuse it, so the message is retried and the new code picks it up. Reading it as
the old shape is the silent loss this plan removes. This holds for views too
([EH2](#eh2-an-unreadable-event-stops-a-decision)), and for a rollback
([§5](#5-what-an-upcast-cannot-do)). On AWS the parts of a plugin are not replaced at the same moment,
so the retries must outlast a deploy, which they do not today ([EHQ13](#6-open-questions)). Refusing needs code that
reads versions, so reading is deployed before the first stamp is written
([EH6](#eh6-events-are-stamped-on-write)).

**EHQ4. Are renamed event types supported?**
**Recommendation:** in the code, yes, today: the case gets its new name and pins the stored one
([§4.4](#44-a-rename-that-keeps-the-stored-name)). Nothing is queried twice and no reader carries a second case. Renaming the *stored* name is
not supported. It would mean a list of former names on the event type, added to every query, append
condition and delivery filter, and to the fences and whole-kind reads, on every store. That list
would be expanded once when a decoder is built, so it would also cost nothing for events that are
not renamed. Take it up only when an app needs the old word gone from the store.

**EHQ5. When to start?**
**Decided 2026-12-31:** now, all steps but [EH10](#eh10-an-explicit-tag-key-also-names-the-partition) ([EHQ14](#6-open-questions)), in the three groups of [Order](#order). The earlier
recommendation was the first group now and the rest when the first event log has to survive a shape
change.

**EHQ6. Where does the comparison of [EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for) run on AWS?** At deploy it stops before anything changes,
but a preview must run it too, so it cannot sit inside an `Output.apply`. At cold start it costs one
read per Lambda and fails only after the deploy.
**Recommendation:** at deploy, with the local platform checking at start.

**EHQ7. What does the shape check compare with?**
**Decided 2026-12-31:** what the kept deployments hold ([§4.3](#43-which-deployments-keep-their-events)), read from the shape file on the
branch that feeds each of them ([EH3](#eh3-a-changed-event-shape-fails-the-build)), and behind it the shapes each log keeps ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)). Nothing is
declared: no command says what is kept, none accepts a reset, and no deployment is configured for
it. Three earlier answers were dropped. The developer's last commit, because every change on the way
to a pull request would need an upcast. A list of kept shapes moved by a `keep` command, because
forgetting the command before a production deploy lost data without a word. Production's branch
alone, because an upcast then met real old events for the first time on production
([EHQ15](#6-open-questions)).

**EHQ8. One `wipes` number for the whole app, or one per event log?**
**Decided 2026-12-31:** neither. There is no such number. Each log keeps the shapes it was started
with ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)), which says more and needs nobody to raise it.

**EHQ9. What happens to a field that is marked `@pii` after its events were stored?** The old values
stay in plain form. No upcast can seal them, since an upcast changes what is read and not what is stored,
and erasing the person leaves them readable. Not checked yet: whether a deployment with an encrypting
provider reads a plain stored value at all.
**Recommendation:** check that first. Then let [EH3](#eh3-a-changed-event-shape-fails-the-build)
refuse the change for an event a kept deployment holds, and build a tool that seals stored values in place
when the first app needs one. An event no kept deployment holds is marked freely.

**EHQ10. Who writes the old versions of a package's events?** A package of slices (the registration
package) defines events that each app stores in its own log. The app cannot write an upcast for a type
it does not own.
**Recommendation:** the package ships its versions files and its own shape file, and
`check:traits` checks them. The generator collects them through `slicesFrom`
([EH5](#eh5-versions-files-in-the-ppx-and-the-generator)). A package release that changes a stored
shape without an upcast is a breaking release. The framework's own stored events (the plugin
registry's, the counter's) are the same case with the framework as the package: they get versions
the same way when their shape next changes.

**EHQ11. What is the part that holds an event's old versions called?**
**Decided 2026-12-31:** after what it holds: the module `EventVersions`, the file
`<SpecStem>_Versions.res`, the annotation `@@reventless.versions`. This plan first called it
*history*. The documentation already uses *event history* for the page that lists a plugin's recorded
events, and `reventless-local` has `EventHistoryResolvers_GraphQL` for it, so two things would have
shared one name.

**EHQ12. Should a command with an unknown field be refused?** It is the only way to notice a renamed
optional field. The cost shows during a deploy: new code sends a new optional field to a handler
that is still old, which refuses it until it is replaced. And a command another plugin forwards
through an extension is that plugin's to shape, under
[its own protocol versions](../../packages/doc/docs-framework/architecture/extension-point-protocol-versioning.md).
**Recommendation:** refuse it for a plugin's own commands, where the retry outlasts the deploy as in
[EHQ3](#6-open-questions). Leave forwarded commands as they are until their protocol says what an
unknown field means.

**EHQ13. How does a refused message outlast a deploy on AWS?** [EHQ3](#6-open-questions),
[EH2](#eh2-an-unreadable-event-stops-a-decision) and
[EH12](#eh12-a-command-that-does-not-fit-is-refused) refuse a message so that it is tried again by
newer code. Read in the code on 2026-12-31: a queue gives up after 5 receives
(`Util_DeadLetterHandler.maxReceiveCount`), and the command queues wait 180 seconds between them, so
about 15 minutes at most. A deploy takes about as long. A refused message can then reach the
dead-letter queue while the deploy still runs. Not checked: the waits of the event queues, and what
the dead-letter handler does with such a message today.
**Recommendation:** a refusal for this reason says so (*newer than this code*, *does not fit this
code*), and the dead-letter handler sends such messages back once the deploy has ended. Raising the
number of receives for every failure would hold a broken message longer too. Measure a deploy before
choosing the limit.
Read 2026-12-31 in [EH17](#eh17-the-aws-part-is-tried-and-described), which builds nothing for it: the event queues were the open half, and an app's
events reach their readers through the logs' streams, whose mappings set no retry limit, so a
refused event is retried until the newer code reads it (or for 24 hours). Only queued commands can
reach a dead-letter queue first; the dead-letter function keeps them and a redrive by hand sends them
back. The documentation page says so. Still open: the recommendation above.

**EHQ14. One way to rename an id and keep its stored key, or two?** `@dcbTag("productId") itemId`
([EH10](#eh10-an-explicit-tag-key-also-names-the-partition)) keeps the tag key and changes the stored
field. `@as("productId") itemId` ([§4.4](#44-a-rename-that-keeps-the-stored-name)) keeps both.
**Decided 2026-12-31:** the pin only. It is one rule for fields, ids and events, it needs no upcast for the
payload, and its schema side works today. Keep `@dcbTag("key")` for what it was made for: a field
whose tag key was never its name.
[EH10](#eh10-an-explicit-tag-key-also-names-the-partition) is dropped and [EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses) is built.

**EHQ15. Is production the only kind of deployment that keeps its events?**
**Decided 2026-12-31:** no. Once an app is in production, its shared deployments keep their events
too ([§4.3](#43-which-deployments-keep-their-events)). The plan first said production only, to have one rule nobody sets. That left two cases
in which a shared deployment was reset after the first production deploy: an event that had not
reached production, and a new version changed in place before its release. Both lost everything the
deployment held, and the upcast production ran next had read no real old event. The rule is still
one nobody sets: it reads the environment's feed, which is there already. Resetting stays the answer
before the first production deploy, for a review deployment and for a local store. The price, more
versions, is paid by [EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose) where a team minds it.

**EHQ16. Where does the build read what the kept deployments hold?** [EH3](#eh3-a-changed-event-shape-fails-the-build) reads the shape file from
the branch that feeds each of them. That is right when a deployment is deployed from its branch
only, and the checkout can reach the branch.
**Decided 2026-12-31:** the branches. It needs no state outside the repository, and it is what the
author can see. With the shared deployments kept, the branch a developer works on is most often the
one compared with, so little has to be fetched. The deployment's own record ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)) covers a deploy
from elsewhere. Reading a deployment's record at build time instead would need credentials in every
build.

**EHQ17. How are production's events given up?** No command does it: the reset tool refuses a
production stack, the build asks for an upcast, and the deployment refuses code without one.
**Recommendation:** leave it so until an app needs it. It is rare and cannot be undone, so it should
cost an operator's deliberate work and a change to the shape file on the production branch that a
reviewer sees, not a flag.

## Risks

| Risk | Mitigation |
|---|---|
| A read path is missed, and one consumer sees old shapes | The decoders take the versions as a required argument ([EH7](#eh7-old-events-are-upcast-on-read)); the [EH8](#eh8-tests-example-and-guide) example reads the old event through each kind of part |
| The author changes a shape and forgets the upcast | [EH3](#eh3-a-changed-event-shape-fails-the-build) fails the build |
| A tag key changes and old events are no longer found | [EH3](#eh3-a-changed-event-shape-fails-the-build) records tag keys and refuses the change, in every app |
| A version changes in place, and a store holds events of what it was before | Only a version no kept deployment holds may change in place ([EH3](#eh3-a-changed-event-shape-fails-the-build)). Each log keeps the shapes it was started with; a start is refused when a version means another shape ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)) |
| Somebody deploys to a kept deployment from another branch than the one that feeds it | The log's own record decides, not git: the next change of that version is refused, and must become a version of its own ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)) |
| Somebody has to remember to say what is kept, or to reset a deployment | Nothing is said: the app being in production and the deployment's feed decide ([§4.3](#43-which-deployments-keep-their-events)). A deployment that needs a reset refuses and names the command ([EH9](#eh9-a-deployment-refuses-events-its-code-has-no-upcast-for)) |
| A deployment is taken for the wrong kind | A shared deployment taken for a review one is only told to reset, and the reset tool's own gates still refuse a stack that is not on its list. A stack that is not listed is not kept, and the guide says to list it ([§4.3](#43-which-deployments-keep-their-events)) |
| An upcast meets real old events for the first time on production | The shared deployments keep their events, so it reads theirs first ([§4.3](#43-which-deployments-keep-their-events)) |
| Versions pile up for shapes production never held | The chain is read once and written once; the versions can be given up on purpose ([EH14](#eh14-versions-production-never-held-can-be-given-up-on-purpose)) |
| An upcast gives a plausible but wrong value | Upcasts are typed and testable in GWT; the stored event is never rewritten, so a corrected upcast repairs every later read. What was built through the wrong upcast is set aside when the author says so ([EH11](#eh11-a-corrected-upcast-sets-aside-what-was-built-from-old-events)) |
| An upcast gives a different event on each read | An upcast is pure; each is run twice in its test ([§4.2](#42-what-the-framework-does-with-it)) |
| A refused message reaches the dead-letter queue before the deploy ends | Such a refusal is marked and sent back after the deploy ([EHQ13](#6-open-questions)) |
| Reading old events slows every command | One parse and one write for a whole chain, nothing for a current event, and three measured limits ([EH8](#eh8-tests-example-and-guide)) |
| A pinned field loses its tag, because a pass judged it by its new name | Every pass uses the pinned name, with a test for each marker ([EH13](#eh13-a-pinned-name-is-the-name-every-pass-uses)) |
| Two event types of one plugin share a name | An upcast is found by source and event type ([§4.2](#42-what-the-framework-does-with-it)) |
| An older command is executed with an invented value | Commands are decoded strictly and refused ([EH12](#eh12-a-command-that-does-not-fit-is-refused)) |
| Code from before this feature reads a stamped event as version 1 | Reading is deployed before the first stamp, and the check refuses a first upcast in the same change ([EH6](#eh6-events-are-stamped-on-write)) |
| A view skips a newer event during a deploy | Every part fails on a newer version and the delivery is retried ([EH2](#eh2-an-unreadable-event-stops-a-decision)) |
| Events stored before stamping were not all version 1 | True for apps that changed a shape without a reset. Their first deploy records the shapes the code has, not what is stored. They need a reset, or a one-time stamp, before their first upcast |
