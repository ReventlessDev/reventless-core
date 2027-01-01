# Changing an event that is already stored

**Questions and short answers**

- *Can I change an event that is already stored?* **Yes.** Add an optional field freely, pin the
  stored name when you rename, and write an upcast when a value changes.
- *What if I forget?* **The build fails** (`check-event-shapes`), and a local store whose events your
  code cannot read refuses to start. Nothing is read wrongly without a word.
- *Do I have to say which deployments keep their events?* **No.** Until your app's first production
  deploy nothing is kept; from then on production and the shared deployments your
  `environments.yaml` names are.
- *Is anything deleted by itself?* **Never.** A store that has to be reset says so and names the
  command.
- *Does it work on AWS?* **Yes.** Every deployed function reads old versions, and a deploy compares
  each plugin with the shapes its logs hold. Deploy the framework release that reads versions once
  before your first upcast; see [On AWS](#on-aws).

## In plain words

An event is stored once and read for years. When you change what `ProductAdded` looks like, every
`ProductAdded` already stored keeps the old look. Either old events can still be read as they are
(a new optional field), or their stored names stay while the code's names change (a pin), or a small
function you write turns an old event into the new shape whenever one is read (an *upcast*). Each
event type has a version for this: 1 until it has old versions, and one more for each old version.

## What you do for each kind of change

| You change | You do | Old events |
|---|---|---|
| Add an optional field | Nothing | Read as before, without the field |
| Rename a field, an id or the event | Pin the stored name | Not touched, read under the new name |
| Add a required field, change a type, remove a field | Write an upcast | Brought to the new shape when read |
| Change a tag key or the partition | Not possible for an event a kept deployment holds | Would never be found again |
| Anything, before your first production deploy | Nothing | A store that holds the old shape asks to be reset |

## Pinning a stored name

The name in your code and the name in the store need not be the same. ReScript's `@as` pins the
stored one:

```rescript
// Before: ProductAdded({productId: string, name: string})
@schema
type event =
  | @as("ProductAdded") ItemListed({@as("productId") itemId: string, @as("name") title: string})
```

The code says `ItemListed`, `itemId` and `title`; the store keeps `ProductAdded`, `productId` and
`name`. The PPX reads the pinned name, so tags, partitions, a `*Ids` key and a `@pii` subject are
made from it (see [the PPX reference](reventless-ppx.md#a-pinned-name-is-the-stored-name)). Every slice
that reads the event pins the same names. A pin is frozen: changing it changes what is stored.

## Writing an upcast

The old shape moves into `<Spec>_Versions.res` beside the slice or aggregate that produces the event,
with the function that turns it into the next shape:

```rescript
// StateChange/PlaceOrder_Versions.res
@@reventless.versions

module OrderPlaced = {
  module V1 = {
    @schema
    type event = OrderPlaced({orderId: OrderId.t, customerId: CustomerId.t, productIds: array<ProductId.t>})

    // `productIds` is now called `items`.
    let upcast = (OrderPlaced({orderId, customerId, productIds})) =>
      Next.OrderPlaced({orderId, customerId, items: productIds})
  }
}
```

- One outer module per event type, named by its stored name; in it `V1`, `V2`, … the newest first.
- `Next` is the version above, or the current type after the highest. The PPX writes it, and the
  version number, and one typed function per version straight to the current shape.
- **An upcast uses nothing but the old event**: no clock, no random value, nothing looked up.
- **An upcast states a fact about the past.** Write a value only where you know it held for every
  old event (`featured: false` for categories added before featuring existed). Otherwise make the
  new field optional instead.
- An event several slices produce has one versions file, beside any one of them.
- `generate-plugin` lists the versions files in `Plugin.res` and registers them for every reader.

The online-shop examples carry one each: `OrderPlaced` in `online-shop-dcb` (a renamed field, read by
a decision, a view and an automation) and Category's `Added` in `online-shop-aggregates` (a new
required field, beside Product's unchanged `Added`).

## What the framework does

- **On write**, an event whose type has old versions is stamped with its current version
  (`meta.schemaVersion`); every other event stays unstamped, as version 1.
- **On read**, every part reads a stored event through the versions: the decision, the views, the
  automations and translations, the read models and the replay of an aggregate. Sealed personal
  fields are opened by the stored version's schema first. An event at the current version costs one
  lookup.
- **An event newer than the code** is never skipped: a decision refuses its command with the cause
  `VERSION` (send it again; during a deploy the newer code answers), and a view or a replay fails so
  the delivery is tried again.
- **An event that does not fit** stops a decision (`UnreadableEvent`, cause `INFRASTRUCTURE`); a view
  skips it with a warning.

## The build check

The first upcast comes in a later deploy than the framework release that reads versions: until the
branch that feeds production holds an `event-shapes.json`, the check refuses an upcast. A plugin that
branch does not have yet is not in production, and its first upcast passes. An app that deploys
nowhere says so with an `environments.yaml` that lists no environment.

Each plugin keeps `event-shapes.json` beside its `package.json`: every event type's stored shape,
version, tag keys and partition. `check-event-shapes` (in this repository `pnpm run
check:event-shapes`, and a test `generate-plugin` writes for every plugin) fails when the file is
stale; `--update` rewrites it. It also compares with the file on the branch that feeds each kept
deployment and fails, naming the event and the field, on a change those events cannot be read
through.

## The local store

A local store kept on disk remembers the shapes its logs were last started with. A start whose code
cannot read them is refused, and the refusal names the reset (`pnpm run seed:reset`, or start with
`?reset`). A store in memory holds nothing and is never compared.

## Testing an upcast

Give the scenario a stored event as raw JSON of its version; it is read as the runtime reads it:

```rescript
// The plugin's versions, as its Plugin.res registers them.
let () = Reventless.EventVersions.register(Plugin.eventVersions)

test("an order placed before items were called so is cancelled with its products", () =>
  givenEvents([storedEvent(~version=1, `{"TAG":"OrderPlaced","orderId":"o1","customerId":"c1","productIds":["p1"]}`)])
  ->whenCmd(CancelOrder({orderId: o1}))
  ->thenEvent(OrderCancelled({orderId: o1, productIds: [p1]}))
)
```

`storedEvent` is offered by the decision, projection, automation, outbound translation and
side-effect forms; a flow has `givenStoredEvents`.

## A corrected upcast

If an upcast gave a wrong value and you fix it, raise `let corrected = N` in its versions file. An
aggregate's snapshots built through the wrong one are set aside and its state is replayed;
`check-event-shapes --update` names the event types whose views are to be rebuilt. Open work items of
automations and outbound translations keep the value they took; what a decision recorded from the
wrong value stays recorded.

## Giving up versions production never held

Once your app is in production, a shape a shared deployment stored keeps its version, so an event
reworked four times before a release carries four versions. Nothing has to be done about that. To
give some up, write one upcast from production's version straight to the current shape, remove the
modules in between, say the current number in the outer module (`let current = 4`), and record it:

```sh
check-event-shapes --update --give-up ProductAdded:2-3
```

The numbers stay, so no stamp changes its meaning. The command refuses while production holds one of
the versions, or while the versions file still describes one. The shape file then says
`ProductAdded (slices): 2 to 3`, a reviewer sees it, and every shared deployment that stored those
versions must be reset. The new upcast has read no real old event: its tests are all it has.

## Commands

A command is a request, not a stored fact, so it has no versions. One that does not fit the code that
receives it (a missing field, or one the code does not know) is refused with `UnfitCommand` and the
cause `VERSION`, and nothing is invented for it. Change a command in one deploy only by adding an
optional field; a rename takes two deploys.

## On AWS

Each deployed function loads the old versions of its plugins' events at its start, from a list its
code archive carries, and stamps what it stores as the local platform does. A function whose archive
holds versions its list leaves out fails at its start rather than reading old events as current.

**What you do:**

1. **Deploy the framework release that reads versions,** with no upcast of your own yet. The build
   check refuses an upcast until the branch that feeds production holds an `event-shapes.json`, which
   this deploy brings.
2. **Deploy your first upcast in a later deploy.** While a deploy runs, some functions still run the
   code before it. Code from before the release that reads versions would read a stamped event as if
   it were version 1; code from after it refuses one newer than itself, and the message is tried
   again (below).

**The deploy compares what the logs hold.** A deploy (and a preview) reads the shapes each plugin's
logs were last deployed with, and refuses code that cannot read them, with the same rules and
wording as the local store: on production and on a kept shared deployment it names the event and the
field; on any other it names the reset (`pnpm run seed:reset` in the platform's folder). The record
is written only by a deploy that got as far as its functions, and a reset removes it with the events.

**A message refused while a deploy runs.** An event newer than the code that reads it, or a command
that does not fit, is refused so that the newer code can take it:

- A command sent through the API to a slice is answered at once with `CommandRejected` and the
  cause `VERSION`; the client sends it again. One sent to an aggregate fails instead, since the
  aggregate's replay stops at the newer event; the client sees an error and sends it again.
- A queued command is tried 5 times, 3 minutes apart, about 15 minutes in all, and then moved to one
  of the platform's two dead-letter queues (one for FIFO queues, one for the others), where it stays
  for 14 days. A deploy can take about as long, so such a command may land there before the newer
  code is out. Nothing sends it back by itself. Send it again once the deploy is done: in the SQS
  console, *Start DLQ redrive* on the dead-letter queue (or `aws sqs start-message-move-task
  --source-arn <its ARN>`) moves each message back to the queue it came from. That moves every message
  there, so look at the dead-letter function's log first: it names each message's kind, never its
  body. A message the dead-letter function holds at that moment is out of sight for up to 15
  minutes and may be left behind; look again after that, and redrive once more.
- An event a log's stream delivers (to a view, a read model, an automation, an outbound translation,
  an event mapper, a side effect, an extension point) is tried again and again, holding back the
  events after it in its shard, until newer code reads it, or until the stream drops it after 24
  hours. Each try runs the whole batch again, so an event mapper may send the commands of the
  events before it again, and a side effect may run again for them.
- With the logs on Postgres, the views and read models get their events through a queue instead: 5
  tries, 2 minutes apart, then the dead-letter queue, and the redrive above sends them back.

## Not yet

- Giving up versions does not yet write the one upcast for you.
- The dead-letter queue does not yet send back by itself what was refused during a deploy.
