# @reventlessdev/trait-notification

A **domain trait**: telling somebody something happened. It holds a per-recipient
contact directory and a kind × channel subscription matrix, and decides — per
request — whether that becomes an addressed message, a suppression, or a record
that nobody could be reached. The rules are a module the host calls; the types are
the host's own:

| Part | Where |
|---|---|
| Push addresses as one string | `src/Notification_PushAddress.res` (`make`, `toString`, `fromString`) |
| The competency's rules | `src/Notification_Rules.res` (`empty`, `op`, `fact`, `decide`, `evolve`, `addressFor`) |
| The host contract, as a type | `src/Notification.res` (`module type Binding`) |
| The conformance suite | `src/Notification_Conformance.res` (`Make(Binding).register()`) |
| The emitter | `src/Notification_Scaffold.res` (`emit(~config, ~into, ~tests)`) |

`Notification_Rules` is compiled code a host imports at runtime, so a change to it
is a behavior change for every host: version it `fix:`/`feat:` accordingly.

## What makes this one different

The first two traits add arms to something the host already had. This one **brings
its own components**: two StateChangeSlices, an outbound send, the automation that
releases a notice that waits, and the view of kept notices, none of which the host had before. So the emitter writes more than either of
the others — eleven files whole — and the host's part shrinks to its **relays**, which are printed
rather than written because what a host's events *mean* is the one thing a trait
cannot be told in names. There are two, and a third for a host that lets a notice wait.

It also never writes to the host. Not one field, not one arm: the directory, the
matrix and the delivery log are all the trait's own state, so a host can graft this
onto components that have no opinion about mail at all.

## The rules it owns

- **The address is resolved when the message is composed, not when the occurrence
  happened.** A request names a recipient and a kind; the address comes off the
  directory at decision time. Putting it on the occurrence instead would freeze a
  mutable fact into an append-only log, and a recipient who changed their address
  would have old occurrences confirmed to the old one.
- **An absent choice falls back to a posture the host supplies.** The rule is the
  trait's; the table is not — whether an unheard-from recipient should be notified
  is per kind and per host, and a trait that hard-coded either answer would be
  wrong for half of them.
- **Three ways to send nothing, and they stay three facts.** A recipient who
  declined is `Suppressed`; one who enabled a channel nobody holds an address for
  is `Undeliverable`; one nobody announced is `Undeliverable` too. Collapsing the
  second into the first would hide every delivery gap behind a legitimate
  preference, permanently.
- **A kept list is a channel.** `Inbox` stands beside `Email`, `Sms` and `Push`, so a
  recipient chooses per kind whether it goes there, and a kind they do not want there
  is `Suppressed` as on email. It needs no address: a recipient is always reachable on
  it, announced or not. A request on it is `Requested` like any other; the send slice
  passes over it, and the emitted `<Noun>Notices` view keeps one row per notice until
  the recipient marks it read.
- **A person has several devices, and push reaches each.** `Announce` replaces an
  address on email and SMS and adds one on push, where a request is one message per
  device. Every message has a `deliveryRef` of its own beside the request's
  `reference`. `Withdraw` takes an address away; a push address its service refuses for
  good is taken off as `AddressFailed`. An email is not, because it is the only one: it
  stays, and its failures can be seen.
- **A notice can wait, and is dropped when it was seen.** A rule delivered as
  `Held({seconds})` is recorded as `Held` and sends nothing yet. If the host says the
  recipient has `Seen` the subject, it is `Dropped`. While it waits, another held request
  about the same subject is `Joined` to it, whatever its kind, and sends nothing of its
  own. When its time is up, the emitted `Held<Noun>NotificationRelease` asks for it, it
  `CameDue`, and what follows is decided then: by what the
  recipient wants and where they are reached at that moment. Only a request that would be
  sent waits; one nobody wants, or that reaches nobody, is recorded as that at once.
- **Announcing an address already on file appends nothing.** The relay that feeds
  it re-announces on every contact event a host publishes, and its row completes
  on the publish rather than on an event coming back — so the no-op is safe, and
  recording a change that did not happen would not be.

Delivery itself is the platform's: the send slice reaches
`Reventless.Capabilities.messaging`, declares the `Messaging` capability need, and
takes its retry split from `Reventless.Messaging.retriable`.

## Which framework it fits

The framework is a peer of this package, not a dependency: `reventless-gwt`,
`reventless-spec`, `sury` and `sury-ppx` are named under `peerDependencies`, each as a
range from the oldest version the package fits upwards. Your app installs them, and
compiles the package with them, so one framework is in the build. `npm view
@reventlessdev/trait-notification peerDependencies` shows the range of a version.

Within the range you move the framework and this package separately. A newer framework
keeps the version of the package you have, as long as the range admits it; a newer
version of the package fits a framework at or above its lower end. A version outside
the range is named by your install as an unmet peer, before anything builds.

## Grafting a host

1. **Run the emitter.** Every `--key` is a field of its config, and it validates
   them, so a misspelled one is refused before anything is written.

   ```
   pnpm exec graft-trait @reventlessdev/trait-notification \
     --into src/Notification --tests tests/Notification \
     --chapter Notification --noun Recipient \
     --categories OrderConfirmation,ShippingUpdate,Marketing \
     --transactional OrderConfirmation,ShippingUpdate \
     --contactSource Customer --contactEvents Registered,EmailUpdated \
     --contactField email \
     --occurrence OrderPlaced --occurrenceId orderId \
     --occurrenceRecipient customerId --occurrenceCategory OrderConfirmation
   ```

2. **Write the printed relays.** They arrive with their shape filled in and
   their meaning marked `TODO(graft)`: which of your events announce a contact,
   and what your notification actually says. The contact relay is an
   `OutboundTranslationSlice` rather than an automation on purpose — an
   automation's mapping is handed no source id, and an aggregate's event does not
   repeat the id that addressed it.

   The third, the seen relay, is only for a host with a `Held` rule: which of your
   events says somebody has looked at the thing. Its event needs a value that differs
   for each look, a time say, because an item whose key was relayed before is not
   relayed again. Name the subject exactly as the rule does, by its `subjectType` and
   the id its `subjectPath` reads.

   Without a `Held` rule, delete `Held<Noun>NotificationRelease` too. It wakes once a
   minute to look for a notice whose time is up. With it in place, pass
   `~heldReleased=true` to `Notification_Rule.validate`, which otherwise refuses a
   `Held` rule.

3. **Fill the emitted `TODO(graft)` markers.** The posture table, the wording, and the
   name of your plugin's event log, which the release automation reads.
   `Inbox` is opt-in until the posture says otherwise.
   Nothing else is left open.

4. **Let the app announce its devices.** `AnnounceDevice` and `WithdrawDevice` are for
   the signed-in person's own phone or browser: the token its service issued, or a Web
   Push subscription's endpoint and two keys. Announce at every start, which is free
   when nothing changed, and withdraw at sign-out.

5. **Provision a sender.** The send slice declares `Messaging`, so a deployment
   that provisions none fails the deploy rather than queueing every message until
   it is abandoned.

## What the suite checks, and what it does not

`Notification_Conformance` asserts the directory, the posture fallback, the kept list,
several devices, the wait and the ways to send nothing. It says nothing about your wording, your
authorization, or what your views render — those are yours, and a rule the suite
covers must not also live in your own tests.

A host that takes no push address binds `devices` as `None`, and the assertions about
devices are skipped. One whose requests never wait binds `waiting` as `None`, likewise.

Two `Binding` members exist for the suite's sake and are worth reading before you
fill them: `transactional` and `optional` must be kinds whose posture actually
differs, and `unreachableChannel` is a channel your host announces no address for.
A host that announces every channel it offers passes `None` and two assertions are
skipped — which is the honest outcome, not a gap.

## Limits worth knowing

- **A held notice is late by up to a minute.** One sweep a minute releases them. If the
  release cannot be sent, it is tried again at each sweep, 60 times.
- **Nothing gathers a digest yet.** `Digest` is a field the relay passes over, so
  `validate` refuses such a rule unless you pass `~digestRouted=true`. A component you
  write for it can work as the release does: an item whose due time comes from
  `Notification_Rule.dueAt`, and a sweep every minute.
- **Joined notices go out as the first one.** Its wording and its kind are used, and so
  the channels chosen for that kind. A joined request of a kind wanted on more channels
  does not add them.
- **The whole notice waits, its `Inbox` copy too.** A kept notice appears when the
  others are sent, and one that was seen first is not kept.
- **A kind kept by default has no `Undeliverable`.** A recipient with no email is still
  reached in `Inbox`, so the request is kept there and nothing records that the email had
  nowhere to go. Leave `Inbox` off in the posture for a kind where that gap must show.
- **Seen before it was held does not count.** A recipient who is looking at the subject
  as the request comes in is told after the wait, unless the host says seen again.
- **A push message needs a push transport.** The directory, the fan-out and the send
  slice carry push, and a platform that provisions no push service answers
  `UnsupportedChannel`: the delivery is recorded as failed and the device stays.
- **A push transport answers `Refused` only for the device.** It is what takes a
  device off the directory, so a message refused for its own sake, one too long say,
  must not be answered that way.
- **A delivery log of your own is keyed by `deliveryRef`, and passes over `Inbox`.** The
  reference is the request's, which several messages share. A kept notice is no
  delivery, so nothing would ever settle its row.
- **Marking a notice read twice records it twice.** Knowing it was read would mean
  folding every reference ever kept; the view keeps the first reading.
- **No dedupe on `reference`.** The relay upstream is a TODO list, which publishes
  once per item and resolves on the outcome. Keeping every reference ever seen in
  a snapshotted state to re-check that guarantee would cost more than it buys.
