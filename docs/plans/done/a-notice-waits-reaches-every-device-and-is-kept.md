# Plan: a notice waits, reaches every device, and is kept

> **Status:** Built, not released yet. [NWS1](#nws1-the-kept-list) and
> [NWS2](#nws2-several-devices) 2026-12-23, [NWS3](#nws3-the-wait),
> [NWS4](#nws4-what-releases-a-held-notice) and [NWS5](#nws5-the-guide-and-an-example)
> 2026-12-24.
>
> **Questions and short answers:**
>
> 1. *What does the notification trait lack for an app whose people talk with each other?* **Three
>    things.** A notice that waits and is dropped when the person has seen what it is about; push to
>    each of a person's devices, not one address per channel; and a kept list of notices the person
>    reads in the app, behind a bell. Each was found by a review of an app with conversations whose
>    notifications were meant to be the trait's ([§2](#2-what-the-trait-has-and-lacks)).
> 2. *Are they the trait's, or the host's?* **The trait's.** Each is a rule about telling someone
>    something that holds for any host: an order's shipping update can wait for the customer to look
>    at the order as well as a message can wait to be read. What stays the host's is when something
>    is seen and how long a kind waits ([NWQ1](#4-decisions) to [NWQ5](#4-decisions)).
> 3. *In which order?* **The kept list first, then several devices, then the wait.** The kept list
>    needs no new platform part; the devices change the announce path; the wait needs a component
>    driven by time, which the digest needs too ([§5](#5-steps)).
>
> **Relates to:** the trait's README and its decision-gated backlog
> [notification-trait-decision-gated-items.md](../Backlog/notification-trait-decision-gated-items.md),
> whose digest components share the time-driven part with the wait here; the analysis of
> automations that run on a time [automations-that-run-on-a-time.md](../../analysis/automations-that-run-on-a-time.md).
>
> **Ids:** `NWQ` (notice waits, question) for decisions in [§4](#4-decisions), `NWS` (step) for the
> steps in [§5](#5-steps).

---

## 1. In plain words

The notification trait turns "something happened that this person should know" into an email or
a text, as the person chose, and records why when it sends nothing. It is enough for an online
shop's order confirmation.

An app where people write to each other needs three more things. A message should not cause an
email when the person reads it a minute later, so a notice waits and is dropped if it was seen.
A person has a phone and a laptop, and push reaches devices, not people, so a person has several
push addresses. And the app shows the person their notices itself, behind a bell, which needs no
address at all but does need the notices kept.

## 2. What the trait has and lacks

| Needed | The trait today |
|---|---|
| Who to tell, at which address | the contact directory, fed by the contact relay |
| Which kinds a person wants on which channel | the kind × channel matrix, with the host's posture as default |
| Wording without what must not be sent | `Reventless.Template` content; a `@sensitive` field is withheld |
| Why nothing was sent | `Suppressed`, `Undeliverable`, `Deferred`: three facts |
| Gathering occurrences over a window | the rule's `Digest({windowSeconds})` field; nothing gathers yet |
| **A notice that waits, and is dropped when seen** | missing: `Immediate` sends at once; a digest gathers, it does not cancel |
| **One notice per thing while one waits** | missing |
| **Push to every device** | missing: one address per channel, so a person who enables push is recorded `Undeliverable` (the README's *Limits*) |
| **A kept list the person reads in the app** | missing: the channels are `Email`, `Sms`, `Push` |

## 3. The design

**A kept list is a channel.** `Inbox` joins `Email`, `Sms` and `Push`. It needs no address, so a
person is always reachable on it; the matrix still decides whether a kind goes there. A request on
`Inbox` is `Requested` like any other, and the trait's own view keeps one row per notice, owned
by its recipient, with `read` set by a new op `MarkRead`. The view is the trait's, like the
directory: a host grafts it and writes nothing.

**Several addresses on one channel.** `Announce` adds an address to a channel rather than replacing
the one on file, for a channel that allows several (`Push`); `Email` and `Sms` keep replacing. A new
op `Withdraw` takes one address away. A request fans out: one `Requested` per address. When the
platform's sender reports an address refused for good, the send slice relays it and the trait
records `AddressFailed`, which takes it off the directory.

**A notice that waits.** A rule's `delivery` gains `Held({seconds})`. A held request is recorded
`Held` with its subject (the rule's `subjectType` and the subject id). While one is held for the
same recipient and subject, a second request is recorded `Joined` to it and sends nothing of its
own. The host relays `Seen({subjectType, subject})` for a recipient when they have looked at the
thing; every notice held for it is then `Dropped`. When its time is up, a time-driven component
asks the trait to release it, and it becomes `Requested` as if it had come in then.

`Joined` and `Dropped` are facts of their own for the reason the README gives for the three ways to
send nothing: "someone else's notice is already waiting" and "they saw it" are different from
"they declined" and "nobody was reachable".

## 4. Decisions

The decisions are numbered **NWQ1 to NWQ5**. **NWQ** stands for *notice waits, question*.

| Id | Question | Recommended |
|---|---|---|
| NWQ1 | Is the kept list a channel, or a view beside the channels? | A channel: the person's choices then cover it like the others, and a kind they do not want there is `Suppressed`, as on email |
| NWQ2 | What makes two notices one while they wait? | The same recipient and the same subject (the rule's `subjectType` and the subject id); the kind does not matter, since a mention and a message about one conversation are one thing to look at |
| NWQ3 | Who says a notice was seen? | The host, through a relay, as with `Announce`: a client that could mark another person's notices seen would silence their mail. Not the trait reading the host's state |
| NWQ4 | What releases a held notice? | A time-driven component shared with the digest's gatherer ([the backlog's digest item](../Backlog/notification-trait-decision-gated-items.md#what-is-left-and-the-question-each-one-waits-on)), one sweep a minute; a notice is late by at most the sweep |
| NWQ5 | When is a push address dropped? | On the first refusal the platform's sender calls permanent; a refusal it calls retriable keeps it |

## 5. Steps

The steps are numbered **NWS1 to NWS5**. **NWS** stands for *notice waits, step*.

### NWS1: the kept list

`Inbox` in `channel`, always reachable; `MarkRead` and its fact; the trait's per-recipient view of
notices, owner-scoped, with unread first. The emitter writes the view. The conformance suite asserts
that a kind enabled on `Inbox` is kept and one disabled is `Suppressed`.

**Built 2026-12-23.** What the build settled:

- A request on `Inbox` carries the empty address, so the stored event keeps its shape. The send
  slice passes over it.
- One request can be both sent and kept, under one reference. The shop's delivery view is keyed by
  the reference alone, so it passes over `Inbox` too; otherwise the kept notice would replace the
  email's row.
- A notice's row is keyed by recipient and reference. Two people told about one thing share its
  reference, and a caller who marks someone else's reference reaches no row.
- `MarkRead` is recorded without checking whether the notice was read before, since knowing would
  mean folding every reference. The view keeps the first reading.
- Choosing `Inbox` is not refused for a person nobody announced: the refusal is about having no
  address, and `Inbox` needs none.
- The view groups by `reading`, declared unread first, and a client can ask for the unread ones
  alone.
- The shop offers `Inbox` as a choice, off by default. Turning it on for order updates is
  [NWS5](#nws5-the-guide-and-an-example)'s. A subscription row projected before this has no
  `Inbox` cell until its view is rebuilt.

### NWS2: several devices

`Announce` adds on a channel that allows several addresses; `Withdraw`; one `Requested` per
address; `AddressFailed` from the send slice's permanent refusal ([NWQ5](#4-decisions)). The README's
*Limits* lose their first entry. The suite asserts a two-device person gets two requests and keeps
one after the other fails.

**Built 2026-12-23.** What the build settled:

- **Each message has a key of its own**, `deliveryRef` (`confirm:o1:Email`,
  `confirm:o1:Push:2`). The send slice's rows and the delivery view were keyed by the request's
  reference, so of two devices one would never have been sent to. It is a required field on the
  request, delivered and failed facts: a log written before this has no value for it.
- **The stored push address names its service**, `fcm:<token>` or `webpush:<subscription>`, so it
  can be sent to. [A push channel is not one provider](a-push-channel-is-not-one-provider.md)
  left that to the first push transport; several devices needed it sooner. No transport exists yet,
  so on every platform today a push is recorded as failed and its device stays.
- **A device announces itself**, through a client command stamped with the caller. The relay stays
  the way in for an email: a person's app is the only one that knows its push address.
- **A browser's new keys replace its old ones.** A Web Push address is told apart by its endpoint.
- **Only `Refused` takes a device off** ([NWQ5](#4-decisions)). That a deployment runs no such
  service says nothing about the device. A refused email stays on file.
- **The settings matrix says whether push reaches anybody** from the number of devices each device
  fact carries, so no view holds a push address.

### NWS3: the wait

`Held({seconds})` on the rule; the facts `Held`, `Joined`, `Dropped`; the op `Seen` and its relay,
printed by the emitter like the two relays today; `validate` refuses a held rule in a deployment
with nothing that releases it, as it does for a digest.

**Built 2026-12-24.** What the build settled:

- **Coming due is a fact of its own**, `CameDue`, and what the request became follows it. The
  decision keeps only what is waiting now. Without that fact it would have to read back every
  request ever sent to know that a wait had ended.
- **The release brings the wording back.** `ReleaseHeldNotification` carries the subject and body
  that `NotificationHeld` recorded, so the slice folds no sentences.
  [NWS4](#nws4-what-releases-a-held-notice)'s component sends it.
- **Only a request that would be sent waits.** One that nobody wants, or that reaches nobody, is
  `Suppressed` or `Undeliverable` at once. When it comes due, both are asked again.
- **Only held requests join.** An immediate one about the same subject goes out at once beside the
  one that waits.
- **A joined request takes the first one's kind and wording**, so the channels chosen for that kind
  ([NWQ2](#4-decisions)).
- **The whole notice waits, its `Inbox` copy too**, and one that was seen first is not kept.
- **The seen relay is not an automation.** Seeing something nothing waits for publishes no event,
  and an automation's row would wait for one. Its key needs a value that differs for each look.
- **The shop's delivery view** has a row that is `Waiting`, `Joined` or `Dropped`. The shop holds
  nothing back itself, since nothing there says an order was looked at.

### NWS4: what releases a held notice

The time-driven component of [NWQ4](#4-decisions), written so the digest's gatherer can use it.
Built with the digest item of the backlog if that is pulled first, or before it.

**Built 2026-12-24.** What the build settled:

- **It is an ordinary automation**, `HeldNotificationRelease`: an item per held request with the
  time it is due, and a declared schedule that sweeps every minute
  ([a due time](../../../packages/doc/docs-app/components/automationslice.md#a-due-time) and
  [a declared schedule](../../../packages/doc/docs-app/components/automationslice.md#a-declared-schedule)).
  Nothing was added to the framework.
- **What the digest's gatherer shares is the way it works**, and `Notification_Rule.dueAt`. It
  cannot be the same slice, since an automation has one target. No gatherer is built.
- **The emitter writes it**, since it names nothing of the host's but its event log. A host with no
  held rule deletes it, because it wakes once a minute for nothing.
- **It retries 60 times, not three.** At one sweep a minute three tries are over in three minutes,
  and a request given up on would wait for good, with later ones joining it.
- **A person erased while a notice waits is not written to**: the wording is gone with them.

### NWS5: the guide and an example

The trait's guide page says when to choose `Held` and what the host relays as seen; the online
shop's hybrid example uses `Inbox` for its order updates, so a host shows the kept list.

**Built 2026-12-24.** What the build settled:

- **The guide is a part of the traits page**,
  [when to let a notice wait](../../../packages/doc/docs-app/domain-traits.md#when-to-let-a-notice-wait)
  and [keeping notices in the app](../../../packages/doc/docs-app/domain-traits.md#keeping-notices-in-the-app).
- **Both order kinds are kept by default**, the confirmation and the shipping update, beside the
  email. Marketing stays a choice.
- **A kind kept by default is never `Undeliverable`**, since everybody is reachable on `Inbox`. A
  missing email address no longer shows for these kinds. The README says so under its limits.
- **A settings row projected before this shows `Inbox` off, or not at all**, while the decision
  has it on. Rebuilding the subscriptions view puts it right.

## 6. Verification

- The conformance suite passes for the shop's host with each new member of `Binding`, and a host
  that announces no second device passes with the two-device assertions skipped, as
  `unreachableChannel` does today.
- On the local platform, a held notice seen within its time sends nothing and is `Dropped`; one not
  seen is sent once, after its time, with a second request about the same subject `Joined`.
