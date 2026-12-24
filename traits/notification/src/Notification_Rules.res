/**
The notification competency's rules, compiled once and called by every host: a
recipient is reachable at an address per channel, subscribes to a *kind* of
notification per channel, and a request to notify them resolves to an addressed
message, a suppression, or a record that nobody could be reached.

A host maps its own constructors onto `op` and `fact` and keeps the spec surface —
the variants, their annotations, its refusals. Nothing here knows what an order
is, or what a customer is. `Notification_Conformance` asserts these rules through
a host.

## The one thing this module cannot know

Whether an unheard-from recipient should be notified is **per category and per
host**: a confirmation is one the recipient asked for by ordering, and marketing
is the opposite. So the fallback *rule* lives here — an absent choice defers to
the posture — and the *table* is passed in as `~posture`. A trait that hard-coded
either answer would be wrong for half its hosts.
*/
/** How a recipient is reached. The first three mirror `Reventless.Messaging.channel`,
    the platform capability's vocabulary; this one is the domain's, so it carries
    a host's schema and travels on the wire. The host's send slice maps the two.

    `Inbox` is the list the app itself shows a recipient. Nothing is sent for it:
    a request on it is kept as a row the recipient reads and marks read. */
type channel =
  | Email
  | Sms
  | Push
  | Inbox

let channels = [Email, Sms, Push, Inbox]

/** Whether a channel reaches an address outside the app. `Inbox` does not, so it
    is never undeliverable and choosing it needs no announced contact. */
let needsAddress = channel =>
  switch channel {
  | Email | Sms | Push => true
  | Inbox => false
  }

/** Whether a recipient has several addresses on a channel. A person has one inbox,
    and a push address for each of their devices. */
let allowsSeveral = channel =>
  switch channel {
  | Push => true
  | Email | Sms | Inbox => false
  }

/** A selectable kind of notification, as its host spells it. A key rather than a
    variant for the same reason the attachments trait's `ref` is a string: the
    host's own `category` is a real variant with a schema, and wrapping it here
    would only mean unwrapping it on every arm. What kinds exist is the host's
    vocabulary — this module never enumerates them. */
type category = string

/** Which stream of occurrences a request came from, as `"<log>:<eventType>"`.
    Opaque here: the competency never parses it, it only compares it against what
    has been claimed. */
type source = string

/** Why a request exists. The compiled table that ships with a host, or a rule
    somebody configured on top of it.

    No payload on `Configured`: the trait needs exactly one thing from this — which
    of the two yields when a source has been taken over — and *which* rule it was
    is the host's fact to record on its own event. */
type origin =
  | Default
  | Configured

/** How long a request waits, and what it is about: what a later request joins it
    by, and what the recipient is said to have seen. */
type hold = {seconds: int, subjectType: string, subject: string}

/** A request that is waiting. */
type waiting = {
  category: category,
  reference: string,
  subjectType: string,
  subject: string,
}

/** Refolded per decision, never stored — the host's slice state is. */
type t = {
  /** One address per channel, several on one that `allowsSeveral`: an email is one
      address per person, a push address one per *install*. */
  contacts: array<(channel, string)>,
  /** Only the cells a recipient has an opinion about; the rest is `~posture`. */
  choices: array<(category, channel, bool)>,
  /** Sources a second producer has taken over, and who took each one. Empty for
      every host with one producer, which is what makes the deferral below inert
      until something actually claims a source. */
  claims: array<(source, string)>,
  /** Requests waiting for their time. Each leaves when it comes due or is dropped,
      so this holds what is open now and not everything that ever waited. */
  waiting: array<waiting>,
}

let empty = {contacts: [], choices: [], claims: [], waiting: []}

let claimedBy = (t, source) =>
  t.claims->Array.find(((s, _)) => s == source)->Option.map(((_, by)) => by)

/** What a host asks the competency to do. */
type op =
  /** Relayed from whatever the host publishes when it learns where somebody is.
        Not a client's command: a caller who could announce another person's
        address would be redirecting their mail. */
  | Announce({channel: channel, address: string})
  /** The recipient is no longer reached there: a device signed out. */
  | Withdraw({channel: channel, address: string})
  /** The provider refused this address for good. Reported by the send, and only
        for a refusal: an outage, or a service this deployment does not run, says
        nothing about the address. */
  | RefuseAddress({channel: channel, address: string})
  | Subscribe({category: category, channel: channel})
  | Unsubscribe({category: category, channel: channel})
  /** Something worth telling them about happened. `reference` is the caller's
        own key for it, echoed back on whichever outcome follows, so the relay
        that asked can tell its work is finished. Opaque here on purpose.

        `source` says which stream it came from and `origin` says who is asking;
        together they are the whole of the handover — see `decide`.

        `hold` makes it wait, so it can be dropped if the recipient sees what it
        is about first. Without one it goes out at once. */
  | Request({category: category, reference: string, source: source, origin: origin, hold?: hold})
  /** The recipient has looked at something. Relayed by the host, never a client's
        command: a caller who could say it for somebody else would silence their
        mail. */
  | Seen({subjectType: string, subject: string})
  /** The time of a waiting request is up. */
  | Due({reference: string})
  /** A second producer takes over one source. Relayed like `Announce`: a
        client that could claim a source would be silencing somebody else's mail. */
  | Claim({source: source, by: string})
  | Release({source: source})
  /** The recipient has read one kept notice. A client's command: whose notice it
        is comes from the caller, never from the reference. */
  | MarkRead({reference: string})

/** What the competency decided, for the host to name in its own events. */
type fact =
  | Announced({channel: channel, address: string})
  | Withdrawn({channel: channel, address: string})
  /** Taken off the directory because the provider will not deliver to it. Apart
        from `Withdrawn`, since nobody asked for it. */
  | AddressFailed({channel: channel, address: string})
  | Subscribed({category: category, channel: channel})
  | Unsubscribed({category: category, channel: channel})
  /** The addressed message. `address` is the snapshot delivery uses, which is
        why it is on the fact and not looked up again later. Empty on `Inbox`,
        which has none. One request can be several messages, so each carries a
        `deliveryRef` of its own; `reference` is what they have in common. */
  | Requested({
      category: category,
      reference: string,
      deliveryRef: string,
      channel: channel,
      address: string,
    })
  /** They are reachable and said no. */
  | Suppressed({category: category, reference: string})
  /** They want it and nobody can be reached — no address on file for any
        channel they left enabled. A different fact from `Suppressed` on purpose:
        one is the system working and the other is the system falling short, and
        reporting both the same way hides every delivery gap behind a legitimate
        preference. */
  | Undeliverable({category: category, reference: string})
  /** Not acted on because another producer owns this source. A third way of
        not sending, and its own fact for the same reason `Suppressed` and
        `Undeliverable` are two rather than one: "they declined", "nobody was
        reachable" and "somebody else has this" are three different things, and a
        shared fact would hide two of them behind whichever name it took.

        It is also load-bearing rather than tidy. The relay upstream resolves its
        TODO row on an outcome; without a fourth one a deferred request retries
        its whole budget and lands in `onExhausted`, which is a slow silent
        failure with nothing in the log to explain it. */
  | Deferred({reference: string, source: source})
  | Claimed({source: source, by: string})
  | Released({source: source})
  | Read({reference: string})
  /** Waiting: nothing is sent until it comes due, and nothing at all if the
        recipient sees the subject first. */
  | Held({
      category: category,
      reference: string,
      subjectType: string,
      subject: string,
      seconds: int,
    })
  /** Not sent because `joinedTo`, about the same subject, is already waiting. */
  | Joined({category: category, reference: string, joinedTo: string})
  /** Not sent because the recipient saw the subject while it waited. */
  | Dropped({reference: string})
  /** The wait is over. What the request then became follows it, as for a request
        that came in at that moment. */
  | CameDue({reference: string})

/** Everywhere a channel reaches this recipient, empty when it cannot. `Inbox`
    always can, at the empty address. */
let addressesFor = (t, channel) =>
  needsAddress(channel)
    ? t.contacts->Array.filterMap(((c, address)) => c == channel ? Some(address) : None)
    : [""]

let addressFor = (t, channel) => addressesFor(t, channel)->Array.get(0)

/** The key of one addressed message. `position` counts from 1 among a recipient's
    addresses, and is written only where there can be more than one. */
let deliveryRef = (~reference, ~channel, ~position) => {
  let name = switch channel {
  | Email => "Email"
  | Sms => "Sms"
  | Push => "Push"
  | Inbox => "Inbox"
  }
  allowsSeveral(channel) ? `${reference}:${name}:${position->Int.toString}` : `${reference}:${name}`
}

/** The contacts an announced address takes the place of: the channel's one, or on a
    channel with several the same install under new keys. */
let replaces = (~channel, ~address, (c, held)) =>
  c == channel &&
    (!allowsSeveral(channel) ||
    Notification_PushAddress.installOf(held) == Notification_PushAddress.installOf(address))

let without = (t, channel, address) => {
  ...t,
  contacts: t.contacts->Array.filter(((c, held)) => !(c == channel && held == address)),
}

/** Whether this cell is on: the recipient's own choice if they made one, else the
    host's posture for that kind. */
let enabled = (t, ~posture: (category, channel) => bool, category, channel) =>
  switch t.choices->Array.find(((cat, ch, _)) => cat == category && ch == channel) {
  | Some((_, _, isEnabled)) => isEnabled
  | None => posture(category, channel)
  }

let withChoice = (t, category, channel, isEnabled) => {
  ...t,
  choices: Array.concat(
    t.choices->Array.filter(((cat, ch, _)) => !(cat == category && ch == channel)),
    [(category, channel, isEnabled)],
  ),
}

let withoutWaiting = (t, reference) => {
  ...t,
  waiting: t.waiting->Array.filter(w => w.reference != reference),
}

/** The waiting request about this subject. An empty subject is about nothing in
    particular, so no two are about the same one. */
let waitingFor = (t, ~subjectType, ~subject) =>
  subject == ""
    ? None
    : t.waiting->Array.find(w => w.subjectType == subjectType && w.subject == subject)

let evolve = (t, fact) =>
  switch fact {
  | Announced({channel, address}) => {
      ...t,
      contacts: Array.concat(
        t.contacts->Array.filter(contact => !replaces(~channel, ~address, contact)),
        [(channel, address)],
      ),
    }
  | Withdrawn({channel, address})
  | AddressFailed({channel, address}) =>
    without(t, channel, address)
  | Subscribed({category, channel}) => withChoice(t, category, channel, true)
  | Unsubscribed({category, channel}) => withChoice(t, category, channel, false)
  // Claims are per source and not per recipient, so they arrive from outside this
  // recipient's own history — the host reads them across partitions, which is why
  // the request carries the source it came from.
  | Claimed({source, by}) => {
      ...t,
      claims: Array.concat(t.claims->Array.filter(((s, _)) => s != source), [(source, by)]),
    }
  | Released({source}) => {...t, claims: t.claims->Array.filter(((s, _)) => s != source)}
  | Held({category, reference, subjectType, subject}) => {
      ...t,
      waiting: withoutWaiting(t, reference).waiting->Array.concat([
        {category, reference, subjectType, subject},
      ]),
    }
  | Dropped({reference})
  | CameDue({reference}) =>
    withoutWaiting(t, reference)
  // Neither the outcome of a request nor a delivery report changes who somebody
  // is or what they want, so the fold ignores them. What a host must NOT do is
  // read them back as consumed events to make this state bigger — the directory
  // is snapshotted, and a set of every reference ever seen would grow forever.
  | Requested(_)
  | Suppressed(_)
  | Undeliverable(_)
  | Deferred(_)
  | Joined(_)
  | Read(_) => t
  }

/** The one refusal: preferences for somebody the directory has never heard of. */
type refusal = RecipientUnknown

/** Nobody has announced them, and this channel needs somebody to have. */
let unknownOn = (t, channel) => needsAddress(channel) && t.contacts->Array.length == 0

/** What a request comes to at this moment: a message per address the recipient
    wants it at, or the reason there is none. */
let outcomeOf = (t, ~posture, ~category, ~reference): array<fact> => {
  let wanted = channels->Array.filter(channel => enabled(t, ~posture, category, channel))
  let addressed = wanted->Array.flatMap(channel =>
    addressesFor(t, channel)->Array.mapWithIndex((address, index) => Requested({
      category,
      reference,
      deliveryRef: deliveryRef(~reference, ~channel, ~position=index + 1),
      channel,
      address,
    }))
  )
  switch addressed {
  | [] =>
    // Wanted-but-unreachable and not-wanted are the two ways to send nothing,
    // and telling them apart is the whole reason `Undeliverable` exists.
    wanted->Array.length == 0
      ? [Suppressed({category, reference})]
      : [Undeliverable({category, reference})]
  | facts => facts
  }
}

/** The whole competency, in one function.

    `array<fact>` rather than `option<fact>`: a request can go out on more than
    one channel, and each is its own message. An empty array is the no-op a
    retried subscribe produces; a request returns one only while its own reference
    is already waiting, since the relay upstream has had its outcome by then. Any
    other silent path is a row that retries until it is abandoned.

    The one refusal is a client managing preferences for somebody the directory
    has never heard of — a person is at the other end of that one and can be
    told, unlike the relayed ops, which record a fact instead. */
let decide = (t, op, ~posture: (category, channel) => bool): result<array<fact>, refusal> =>
  switch op {
  | Announce({channel, address}) =>
    addressesFor(t, channel)->Array.includes(address) ? Ok([]) : Ok([Announced({channel, address})])

  | Withdraw({channel, address}) =>
    needsAddress(channel) && addressesFor(t, channel)->Array.includes(address)
      ? Ok([Withdrawn({channel, address})])
      : Ok([])

  // Only where another address may be left. A person's one email stays on file:
  // what is owed them is then a failure someone can see and put right.
  | RefuseAddress({channel, address}) =>
    allowsSeveral(channel) && addressesFor(t, channel)->Array.includes(address)
      ? Ok([AddressFailed({channel, address})])
      : Ok([])

  | Subscribe({category, channel}) =>
    unknownOn(t, channel)
      ? Error(RecipientUnknown)
      : enabled(t, ~posture, category, channel)
      ? Ok([])
      : Ok([Subscribed({category, channel})])

  | Unsubscribe({category, channel}) =>
    unknownOn(t, channel)
      ? Error(RecipientUnknown)
      : enabled(t, ~posture, category, channel)
      ? Ok([Unsubscribed({category, channel})])
      : Ok([])

  | Claim({source: src, by}) =>
    claimedBy(t, src) == Some(by) ? Ok([]) : Ok([Claimed({source: src, by})])

  | Release({source: src}) =>
    switch claimedBy(t, src) {
    | None => Ok([])
    | Some(_) => Ok([Released({source: src})])
    }

  // Recorded without asking whether it was read before: knowing would mean folding
  // every reference ever kept. The view it closes is idempotent.
  | MarkRead({reference}) => Ok([Read({reference: reference})])

  // The handover, and the whole of it. A `Configured` request is the second
  // producer's own and always goes through; a `Default` one is the compiled
  // table still firing for a source somebody else has taken over, and it yields.
  //
  // Precedence has to be per source rather than per deployment, which is why this
  // is folded state and not a swapped-in implementation: a second producer that
  // takes over some of the table and leaves the rest compiled cannot be expressed
  // by choosing one of two implementations at build time.
  | Request({source, origin: Default, reference}) if claimedBy(t, source) != None =>
    Ok([Deferred({reference, source})])

  // Only a request that would be sent waits: there is nothing to hold back from
  // somebody who does not want it or cannot be reached.
  | Request({category, reference, ?hold}) =>
    let facts = outcomeOf(t, ~posture, ~category, ~reference)
    let sends = facts->Array.some(fact =>
      switch fact {
      | Requested(_) => true
      | _ => false
      }
    )
    switch hold {
    | Some({seconds, subjectType, subject}) if sends && seconds > 0 =>
      if t.waiting->Array.some(w => w.reference == reference) {
        Ok([])
      } else {
        switch waitingFor(t, ~subjectType, ~subject) {
        | Some(first) => Ok([Joined({category, reference, joinedTo: first.reference})])
        | None => Ok([Held({category, reference, subjectType, subject, seconds})])
        }
      }
    | _ => Ok(facts)
    }

  | Seen({subjectType, subject}) =>
    switch waitingFor(t, ~subjectType, ~subject) {
    | Some({reference}) => Ok([Dropped({reference: reference})])
    | None => Ok([])
    }

  // Decided by what the recipient wants and where they are reached now. The claims
  // are not asked again: whoever took the source over since never saw this one.
  | Due({reference}) =>
    switch t.waiting->Array.find(w => w.reference == reference) {
    | Some({category}) =>
      Ok(
        [CameDue({reference: reference})]->Array.concat(
          outcomeOf(t, ~posture, ~category, ~reference),
        ),
      )
    | None => Ok([])
    }
  }
