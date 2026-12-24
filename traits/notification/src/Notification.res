/**
The host contract of the notification trait: a per-recipient contact directory, a
kind × channel subscription matrix, and the decision to send, suppress or record
a message as undeliverable.

Like the attachments trait and unlike the geocoding one, the graft *is* a
StateChangeSlice of the host, so the contract is over that slice. Unlike either,
this trait **brings its own components** rather than adding arms to something the
host already had — the slice, the send, and both views are its own, and only the
two relays that feed it are shaped by the host.

The rules live in `Notification_Rules` and are asserted through a host by
`Notification_Conformance`; the spec surface the host maps onto them is written by
`Notification_Scaffold`.

## What this trait refuses to know

What an occurrence *is*. It is told a recipient, a kind, and a reference; it is
never told there was an order. That is why the two relays are the only files a
graft has to be given, and everything else can be handed over whole.
*/
/**
This trait's own account of itself — see `AddressGeocoding.declaration` for why the
version is read rather than written.

`SelfContained` is the whole reason this specimen was built third: it brings its own
components and grafts by reading host events alone, writing nothing back. The two
earlier traits share a posture; this one is the reason `posture` exists.
*/
let declaration: Reventless.Trait.t = {
  trait: "@reventlessdev/trait-notification",
  version: Reventless.PackageVersion.fromModuleUrl(%raw(`import.meta.url`)),
  posture: SelfContained,
}

/**
The platform capabilities a host of this trait needs, for its send slice's
`capabilityNeeds` to name.

Exported as a value rather than written into the emitted text, for the reason the
geocoding trait exports its own: forgetting it is silent. An unprovisioned sender
answers `Unavailable`, every send retries its budget, and every message this host
was ever asked for is recorded as failed — a permanent wrong outcome with no error
anywhere. A host that spells this gets a deploy-time refusal instead.

It is also what lets a listing say what the trait needs without running the
emitter: a literal buried in generated text is not a fact anything can read.
*/
let capabilityNeeds: array<Reventless.CapabilityNeed.t> = [Messaging]

/** How a host that takes push addresses spells them, for the suite. `token` is what
    a device's service issued; the host decides how its commands carry it. */
type devices<'command, 'consumedEvent, 'event> = {
  tokenA: string,
  tokenB: string,
  /** The address the directory stores for a token. */
  addressOf: string => string,
  announce: string => 'command,
  withdraw: string => 'command,
  /** The send reports `(reference, deliveryRef)` refused for good by this device. */
  reportRefused: (string, string, string) => 'command,
  consumedAnnounced: string => 'consumedEvent,
  consumedFailed: string => 'consumedEvent,
  /** `~left` is how many devices are on file after the fact. */
  announced: (string, ~left: int) => 'event,
  withdrawn: (string, ~left: int) => 'event,
  failed: (string, ~left: int) => 'event,
  /** What the host records of the delivery itself, beside `failed`. */
  deliveryFailed: (string, string) => 'event,
}

/** How a host whose requests can wait spells it, for the suite. */
type waiting<'category, 'command, 'consumedEvent, 'event> = {
  /** The subject every request and fact of the binding is about, and another. */
  subject: string,
  otherSubject: string,
  /** A request that waits, otherwise as `request` makes it. */
  hold: ('category, string, ~subject: string, ~seconds: int) => 'command,
  /** The recipient has looked at a subject. */
  seen: string => 'command,
  /** The time of a waiting request is up. */
  due: string => 'command,
  consumedHeld: ('category, string, ~subject: string) => 'consumedEvent,
  consumedDropped: string => 'consumedEvent,
  consumedCameDue: string => 'consumedEvent,
  held: ('category, string, ~subject: string, ~seconds: int) => 'event,
  joined: ('category, string, ~joinedTo: string) => 'event,
  dropped: string => 'event,
  cameDue: string => 'event,
}

/** One host, bound.

    `category` is abstract: a host's kinds are its own vocabulary, and the rules
    hold for any of them. `posture` is the host's answer to the one question the
    rules cannot settle — whether an unheard-from recipient should be notified —
    and it is a member rather than a constant because it is per category. */
module type Binding = {
  /** The host's own kind-of-notification type. */
  type category
  /** Two kinds that differ in posture: one an unheard-from recipient gets, and
      one they do not. A host with only transactional kinds cannot satisfy this,
      which is the suite refusing to certify a matrix with nothing to choose. */
  let transactional: category
  let optional: category

  module Spec: ReventlessGwt.Decision_GWT.DecisionSpec
  module Decision: ReventlessGwt.Decision_GWT.Decision with module Spec = Spec

  /** The same facts as the slice **consumes** them, for building history.

      A slice declares `consumedEvent` and `event` separately and they differ —
      the consumed form carries no recipient id, because the partition already
      says whose it is. So a suite needs both spellings of the same fact: one to
      lay down history, one to assert what was emitted.

      Grouped rather than suffixed. The pairs used to read `announcedC` against
      `announced`, which said "consumed" only to someone who already knew — and
      in a codebase where every binding also carries commands, a bare `C` reads
      just as naturally as one. */
  module Consumed: {
    /** History that brings the recipient into existence with nothing on file. */
    let created: array<Spec.consumedEvent>
    let announced: string => Spec.consumedEvent
    let subscribed: (category, Notification_Rules.channel) => Spec.consumedEvent
    let unsubscribed: (category, Notification_Rules.channel) => Spec.consumedEvent
    /** A source taken over, as the slice reads it back. Claims are per source
        and not per recipient, so a host produces these from wherever it keeps
        them — what this contract requires is only that the decision can see
        them. */
    let claimed: (string, string) => Spec.consumedEvent
    let released: string => Spec.consumedEvent
  }

  let announce: string => Spec.command
  let subscribe: (category, Notification_Rules.channel) => Spec.command
  let unsubscribe: (category, Notification_Rules.channel) => Spec.command
  /** `reference` is the requester's key, echoed on whichever outcome follows.
      The host's own relay's request: `Default` origin, from `defaultSource`. */
  let request: (category, string) => Spec.command
  /** The same, with the two fields the handover turns on spelled out. */
  let requestFrom: (
    category,
    string,
    ~source: string,
    ~origin: Notification_Rules.origin,
  ) => Spec.command
  /** The source `request` above comes from, and one nothing ever claims. */
  let defaultSource: string

  /** The competency's facts, as the slice emits them. */
  let announced: string => Spec.event
  let subscribed: (category, Notification_Rules.channel) => Spec.event
  let unsubscribed: (category, Notification_Rules.channel) => Spec.event
  let requested: (
    category,
    string,
    Notification_Rules.channel,
    string,
    ~deliveryRef: string,
  ) => Spec.event
  let suppressed: (category, string) => Spec.event
  let undeliverable: (category, string) => Spec.event
  /** `(reference, source)` — the request another producer owns. */
  let deferred: (string, string) => Spec.event
  /** The recipient marks one kept notice read, by its reference. */
  let markRead: string => Spec.command
  let read: string => Spec.event
  /** `requested` as it comes out for a `Configured` request. A separate member
      because *which* rule asked is the host's own shape — the trait's fact
      carries no origin at all, so it cannot construct this one. */
  let requestedConfigured: (
    category,
    string,
    Notification_Rules.channel,
    string,
    ~deliveryRef: string,
  ) => Spec.event

  /** The refusal for managing preferences for somebody nobody has announced. */
  let recipientUnknown: Spec.error

  /** An address the host's announce command accepts, and the channel it lands on.
      Email today for every host; named rather than assumed so the suite asserts
      against the channel the host actually announces. */
  let addressA: string
  let addressB: string
  let announcedChannel: Notification_Rules.channel
  /** A channel the host announces no address for, so the suite can tell
      "unreachable" apart from "not wanted". `None` for a host that announces
      every channel it offers — the two assertions that need it are skipped. */
  let unreachableChannel: option<Notification_Rules.channel>
  /** `None` for a host that takes no push address; the assertions about several
      devices are skipped. */
  let devices: option<devices<Spec.command, Spec.consumedEvent, Spec.event>>
  /** `None` for a host whose requests never wait; the assertions about waiting are
      skipped. */
  let waiting: option<waiting<category, Spec.command, Spec.consumedEvent, Spec.event>>
}
