# Changing an event that is already stored

> **Built 2026-12-31, on the local platform and on AWS.** The plan is
> [stored events keep their meaning when their shape changes](../plans/sury-event-schema-versioning.md);
> the app developer's page is
> [Changing an event that is already stored](../../packages/doc/docs-app/changing-stored-events.md),
> whose [On AWS](../../packages/doc/docs-app/changing-stored-events.md#on-aws) says what an app on AWS
> does. Deployed functions read old versions, and an AWS deploy compares each plugin with the shapes
> its logs hold, as the local store does at its start. Not yet built: the command that writes the
> one upcast when versions production never held are given up (the author writes it), and sending
> back by itself what a function refused during a deploy. Where a section below describes one of
> these, read "the framework does" as "the framework will do".

**Questions and short answers**

- *Do I have to say somewhere that my events must be kept?* **No.** Until your app's first
  production deploy, every deployment can be reset. From then on production and your shared
  deployments (alpha, staging) keep their events. The framework knows which is which.
- *What do I do when I rename something?* **Pin the stored name.** No old event has to be translated.
- *What do I do when a value changes?* **Write a small function, an upcast,** that turns the old event
  into the new one.
- *What if I forget?* **The build fails,** and if it did not, the deployment refuses to start. Nothing
  is read wrongly without a word.
- *Is an upcast tried before production runs it?* **Yes.** Your shared deployments keep their events
  too, so every upcast reads real old events there first.
- *Is anything deleted by itself?* **Never.** A deployment that has to be reset says so and names the
  command. You run it.

## In plain words

An event is stored once and read for years. When you change what `ProductAdded` looks like, every
`ProductAdded` that is already stored still has the old look. Three things can be done about that:

1. **Nothing needs doing**, because old events can still be read (a new optional field).
2. **The old events are translated when they are read**, by a function you write once (an *upcast*).
3. **The old events are thrown away**, and the store starts empty (a *reset*).

Which of these applies is not something you configure. It follows from what you changed, whether
your app is in production, and what kind of deployment holds the events.

## The one rule

**Before your app is in production, every deployment can be reset. Once it is, production and the
shared deployments keep their events.**

| The deployment is | Until the first production deploy | From then on |
|---|---|---|
| Production | There is none yet | Kept, always |
| A shared deployment: alpha, staging, a demo | Can be reset | Kept, like production |
| A review deployment for a pull request, the local platform | Can be reset | Can be reset |

A deployment that keeps its events is called a *kept deployment* below.

| When the code cannot read the stored events | What happens |
|---|---|
| On a kept deployment | The build fails first. You add an upcast or pin a name |
| On any other | The deployment refuses to start and names the reset command |

**Why the shared deployments are kept too.** An upcast should have read real old events before
production runs it. And alpha should not lose everything it holds because one event changed.

### How the framework knows

You do not set anything for this. It uses what the deploy already knows
([deploy environments](deploy-environments.md)):

- **Production** is the environment whose `purpose` is `production` in `environments.yaml`. Without
  that file it is the stack named `prod` or `main`.
- **A shared deployment** is an environment in that file that a branch or tags feed. An environment
  that follows pull requests is a review deployment.
- **Your app is in production** once its event shapes are on the branch that feeds production.
- **Without an `environments.yaml`,** only production is kept: nothing says which other stack is
  shared. List alpha and staging there to have them kept.
- **The local platform is never kept.**

A deployment that is wrongly taken for one that can be reset is still safe from deletion: it only
*asks* to be reset, and the reset tool has its own checks (below).

## What you do for each kind of change

| You change | You do | Old events |
|---|---|---|
| Add an optional field | Nothing | Read as before, without the field |
| Rename a field, an id or the event | Pin the stored name | Not touched, and read under the new name |
| Add a required field, change a type, remove a field | Write an upcast | Translated each time they are read |
| Change a tag key or the partition | Not possible for an event a kept deployment holds | Would never be found again |
| Anything, before the first production deploy, or on a shape that has not left your machine or a pull request | Nothing | A store that holds the old shape asks to be reset |

### Pinning a stored name

The name in your code and the name in the store need not be the same:

```rescript
// Before: ProductAdded({productId: string, name: string})
@schema type event =
  | @as("ProductAdded") ItemListed({
      @as("productId") itemId: string,
      @as("name") title: string,
    })
```

Your code says `ItemListed`, `itemId` and `title`. The store keeps saying `ProductAdded`,
`productId` and `name`. Nothing stored changes, so nothing has to be translated, and it costs nothing
when events are read. Every part that reads the event pins the same names.

Rename again later, and only the name in the code changes; the pin stays as it is.

### Writing an upcast

The old shape moves into a versions file beside the event, with the function that turns it into the
next shape:

```rescript
// StateChange/AddProduct_Versions.res
@@reventless.versions

module ProductAdded = {
  module V1 = {
    @schema type event = ProductAdded({productId: string, title: string})

    // Before drafts existed, every added product was listed.
    let upcast = (ProductAdded({productId, title})) =>
      Next.ProductAdded({productId, title, listed: true})
  }
}
```

- You write the old shape and the function. The framework works out the version numbers and runs the
  function whenever an old event is read.
- **An upcast uses nothing but the old event.** No clock, no random value, nothing looked up: the same
  old event must always give the same new one.
- **An upcast states a fact about the past.** `listed: true` is right only if it held for every old
  event. Where you do not know such a value, make the new field optional instead.

It is the same for an aggregate's events and for a slice's.

## What happens, step by step

1. **You change an event** and build.
2. **The build compares your events with what the kept deployments hold.** That is the shape file
   on the branch that feeds each of them; you do not maintain a list. If their events can still be
   read, or you added an upcast or a pin, the build is green. If not, it fails and names the event
   and the field. Before your first production deploy nothing is kept, and this always passes.
3. **You try it locally or in a pull request.** If the local store or the review deployment holds
   events your code cannot read, it stops and tells you the reset command.
4. **Your change reaches the branch of a shared deployment,** such as alpha. From now on that shape
   is kept, and the next change is compared with it. Alpha reads its old events through your upcast:
   this is where the upcast is tried on real events.
5. **You merge to the branch that feeds production, and production is deployed.** Its log is checked
   once more against the code. With the build green, this passes, and production runs upcasts alpha
   has already run.

Until a change reaches the branch of a kept deployment you can rework a new shape as often as you
like, with one upcast. After that, each further change of it is a new version with its own upcast.

## What you see when something stops

The wording below is built, for the build, the local store and an AWS deploy, and may differ in
detail. On AWS, "refuses to start" means the deploy (or its preview) refuses, before any function
changes.

**The build fails:**

```text
ProductAdded: alpha and production hold version 1 with `name`; this code has `title` and no upcast
from it.
Pin the stored name (@as("name") title), or add an upcast.
```

*What to do:* pin the name or write the upcast. This is the normal place to find out.

**A local store or a review deployment refuses to start:**

```text
The catalog's log holds ProductAdded at version 2 with {title}; this code has {title, listed} at
the same version, and no upcast from it.
This deployment's events can be reset: pnpm run seed:reset in the platform's folder.
```

*What to do:* run the reset ([local](local-dev.md#resetting-the-store-seedreset), or the same command
in the AWS platform's folder), seed again if you need data, and start again. The framework resets
nothing itself. Before your first production deploy a shared deployment says the same.

**A shared deployment refuses to start, and your app is in production:**

```text
The catalog's log holds ProductAdded at version 2 with {title}; this code has no upcast from it.
Add an upcast, or pin the stored name.
If these versions were given up on purpose, reset this deployment: pnpm run seed:reset in the
platform's folder.
```

*What to do:* fix the code. This happens when the deployment was fed from another branch than its
own, or after versions were given up (below).

**Production refuses to start:**

```text
The catalog's log holds ProductAdded at version 1 with `name`; this code has no upcast from it.
Add an upcast, or pin the stored name.
```

*What to do:* fix the code. No reset is offered, and the reset tool refuses a production stack. If the
build was green and this still happens, production was deployed from another branch than the one that
feeds it; the message says which shape it stored in between.

### Giving up versions production never held

An event you rework four times before a release carries four versions, because alpha stored each
shape. Nothing is wrong with that and nothing has to be done: old events are still read once and
written once. If you want the in-between versions gone, one command replaces them by a single
upcast. The version numbers stay, production is not touched, and every shared deployment that stored
those versions must then be reset. The new upcast has read no real old event, so its tests are all
it has before production runs it.

### About the reset tool

`seed:reset` keeps its own safety checks, which are separate from the rule above: the stack's name
must be on its list, the stack must say `reventless:wipeable`, and you type the stack's name to
confirm. So a stack can be "not production" and still not be resettable by the tool; the refusal then
says what is missing. That is on purpose: deleting is the one act where a wrong guess costs data.

## An example week

The app is in production, and alpha is a shared deployment.

- **Monday.** You rename `name` to `title` and pin the stored name. The build is green. Nothing
  happens anywhere: no store sees a difference.
- **Tuesday.** You add a required `listed` to `ProductAdded`. Alpha and production hold that event,
  so the build fails. You write an upcast that says old products were listed. Green. On your machine
  you change your mind twice about the name of the field; the local store asks to be reset each
  time, and the one upcast is reworked.
- **Wednesday.** You push. The alpha stack gets the code. It held old `ProductAdded` events; the
  upcast reads them. It starts, and you look at old products in the app: they are listed.
- **Thursday.** You decide `listed` should be a `visibility` with three cases. Alpha stored events
  with `listed` on Wednesday, so the build fails until a second upcast leads from `listed` to
  `visibility`. Alpha gets the code and reads both older shapes. Nothing is reset.
- **Friday.** You merge to the production branch. Production's old events are read through both
  upcasts, which alpha has run since Wednesday and Thursday.

## What stays a person's job

| Job | Why it is not automatic | If you forget |
|---|---|---|
| Saying what an old event means now (the upcast's value) | Only you know whether old products were listed | The build fails; no value is ever made up |
| Refreshing the shape file (`check:event-shapes:update`) | It is reviewed like the other committed checks | The build fails |
| Resetting a local store or a review deployment that asks for it | Deleting should be something a person does | It does not start, and says why |
| Listing your shared deployments in `environments.yaml` | Nothing else says which stacks are shared | They are not kept: they ask to be reset where they could have run an upcast. No data is lost without a word |
| Giving up production's events | It cannot be undone | Nothing does it for you; no command exists for it |

None of these can be forgotten without something stopping and saying so.

## Commands are different

A command is a request, not a stored fact, so it has no upcasts. A command that does not fit the code
that receives it is refused and can be sent again: one that lacks a field, or carries one this code
does not know. Nothing is invented for it. A caller that waits gets `CommandRejected` with the code
`UnfitCommand` and the cause `VERSION`; a queued command is tried again and then parked. This part is
built.

- In one deploy, a command may gain an optional field, and nothing else.
- A rename takes two deploys: accept both names, then drop the old one when the queues are empty.
- After a breaking change, commands in a dead-letter queue are discarded or entered again by hand,
  not redriven.
- A command refused with the cause `VERSION` while a deploy ran is different: it did not fit the
  code that took it, or that code met an event newer than itself. Once the deploy is done, redrive
  it, and the newer code takes it. See
  [On AWS](../../packages/doc/docs-app/changing-stored-events.md#on-aws).

## Questions

**Can I still reset alpha?** Yes, by hand, with the reset command. Nothing asks you to once your app
is in production, except after you gave up versions on purpose.

**What about a new event that production has never seen?** Once your app is in production it is
kept as soon as it reaches a shared deployment's branch, like any other.

**What about views and read models?** They are built from the events and are rebuilt when their own
shape changes. A new upcast does not rebuild them: what they hold was right when it was built.

**I fixed an upcast that was wrong. Is everything right again?** Every later read is. Views and snapshots
that were built through the wrong upcast are rebuilt when you say the upcast was corrected. What a
decision already recorded from the wrong value stays recorded.

**Does an upcast slow my app down?** An event that is at its current version, and every event without
old versions, costs one lookup. An old event is parsed once and written once, however many upcasts lie
between it and the current shape.

**Where is all of this decided?** In
[the plan](../plans/sury-event-schema-versioning.md#43-which-deployments-keep-their-events).
