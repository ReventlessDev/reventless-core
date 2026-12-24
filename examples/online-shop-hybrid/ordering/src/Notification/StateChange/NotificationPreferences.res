// NotificationPreferences StateChangeSlice.
//
// The notification competency's one decision point. It holds, per recipient, the
// address to reach them at and which kinds of notification they want on which
// channel, and it turns a request to notify into either an addressed message or
// a recorded reason there was none.
//
// **The address is resolved here, not carried by the occurrence.** `OrderPlaced`
// names a customer, not an inbox — and putting the inbox in it would freeze a
// mutable fact into an append-only log, so a customer who changed their email
// would have old orders confirmed to the old one. The directory below is folded
// from announcements the host already publishes (`Registered`, `EmailUpdated`,
// relayed by `NotificationIntake`), and the address is read at the moment the
// message is composed. That is the address of record.
//
// So an unregistered recipient is not a hole: a customer who registered is in
// the directory because registering announced them, not because they visited a
// preference screen.

@@reventless.spec

// What a recipient subscribes to: a KIND of notification, not a raw event name.
// A preference screen listing event types would be a log dump; these are the
// choices a person can hold an opinion about.
@schema
type category =
  | OrderConfirmation
  | ShippingUpdate
  | Marketing

// How they are reached. Mirrors `Reventless.Messaging.channel` — the domain
// declares its own so the vocabulary carries a schema and survives on the wire;
// `SendNotification_Translation` is the one place the two are mapped. `Inbox` is
// the shop's own list of notices, kept by the `Notices` view and sent nowhere.
@schema
type channel =
  | Email
  | Sms
  | Push
  | Inbox

// Who issued a push address. The device's app or browser knows which.
@schema
type pushService =
  | Apns
  | Fcm
  | WebPush

// Why a request exists: the compiled table in `NotificationIntake`, or a rule
// somebody configured on top of it. Recorded on the request that goes out, so
// "which wording was in force when this was sent" has an answer.
@schema
type origin =
  | Default
  | Configured({ruleId: string, ruleVersion: string})

// Its own past facts, plus the claim set from `NotificationSourceClaims`. The
// claims are per source and this slice is per recipient, so they come from
// another partition — see `RequestNotification` for what makes that read happen.
@schema
type consumedEvent =
  | RecipientAnnounced({recipientId: string, @pii("recipientId") email: string})
  | NotificationSubscribed({recipientId: string, category: category, channel: channel})
  | NotificationUnsubscribed({recipientId: string, category: category, channel: channel})
  | DeviceAnnounced({recipientId: string, @pii("recipientId") device: string})
  | DeviceWithdrawn({recipientId: string, @pii("recipientId") device: string})
  | DeviceFailed({recipientId: string, @pii("recipientId") device: string})
  // What is waiting now. The wording stays off this: the release brings it back.
  | NotificationHeld({
      recipientId: string,
      category: category,
      reference: string,
      subjectType: string,
      subjectRef: string,
      holdSeconds: int,
    })
  | NotificationDropped({recipientId: string, reference: string})
  | NotificationCameDue({recipientId: string, reference: string})
  | NotificationSourceClaimed({sourceId: string, by: string})
  | NotificationSourceReleased({sourceId: string})

@schema
type command =
  // Relayed from the host's own announcements, never called by a client — a
  // caller who could register someone else's address would be redirecting their
  // mail.
  | @noApi AnnounceRecipient({recipientId: string, @pii("recipientId") email: string})
  // The client door. A recipient manages one cell of their kind × channel matrix
  // at a time; the screen renders the matrix from the read model beside it.
  // `@owner` is what stops them managing somebody else's: the resolver overwrites
  // the field with the authenticated caller before the command is published.
  | Subscribe({@owner recipientId: string, category: category, channel: channel})
  | Unsubscribe({@owner recipientId: string, category: category, channel: channel})
  // The recipient's phone or browser says where it is reached. A client door, unlike
  // `AnnounceRecipient`: only the device knows its address, and `@owner` makes it the
  // caller's own. `address` is the token, or a Web Push subscription's endpoint; the
  // two keys are the subscription's. Plain fields, since an input holds no union.
  | AnnounceDevice({
      @owner recipientId: string,
      service: pushService,
      @pii("recipientId") address: string,
      @pii("recipientId") p256dh?: string,
      @pii("recipientId") auth?: string,
    })
  // Sent as a device signs out, so the next person to use it gets none of these.
  | WithdrawDevice({
      @owner recipientId: string,
      service: pushService,
      @pii("recipientId") address: string,
    })
  // The recipient has read one of their kept notices. `@owner` decides whose, so a
  // reference that is somebody else's marks nothing.
  | MarkNotificationRead({@owner recipientId: string, reference: string})
  // When in the day the recipient wants the marketing digest, on their own clock:
  // an hour and minute, read in `zone` (an IANA name such as "Europe/Berlin"; empty
  // is UTC). Plain fields rather than a `Schedule.time`, because a person picks a
  // time of day, and an input cannot carry a tagged union. `MarketingDigest` turns
  // it into the recipient's schedule.
  | ChooseDigestTime({@owner recipientId: string, hour: int, minute: int, zone: string})
  // Also relayed: a notifiable thing happened. `reference` is the requester's own
  // key for it, echoed back on whichever outcome follows, so the automation that
  // asked can tell its work is finished. Opaque here on purpose — this slice must
  // not know what an order is.
  | @noApi
  RequestNotification({
      recipientId: string,
      category: category,
      reference: string,
      // What the notification is about. `reference` is a correlation key whose
      // format is the requester's own business; these two name the thing plainly,
      // so a row can be read back without decoding somebody else's string.
      // `subjectType` is the referenced component's name as the deployment
      // registers it, `subjectRef` that row's own id. Empty is legal — a
      // notification about nothing in particular is a real case, and a fabricated
      // subject is worse than an absent one.
      subjectType: string,
      subjectRef: string,
      subject: string,
      @pii("recipientId") body: string,
      // Which stream this came from, `"<log>:<eventType>"`, and who is asking.
      // Together they are the handover: a `Default` request for a source another
      // producer has claimed yields, a `Configured` one always goes through.
      //
      // `sourceId` is a DCB tag, and it has to be — the decision must read the
      // claim facts, which live in another partition (they are per source, this
      // slice is per recipient). Because the slice consumes `sourceId` without
      // producing it, the framework infers the cross-partition read from the
      // slice graph, and the claim write fences in-flight requests for that
      // source. Renaming it off the `*Id` convention would silently drop both.
      sourceId: string,
      origin: origin,
      // Set, the request waits this long and is dropped if the recipient looks at
      // the subject first. Absent, it goes out at once.
      holdSeconds?: int,
    })
  // The recipient has looked at something, so nothing that waits about it is sent.
  // Relayed: a client that could say it for somebody else would silence their mail.
  | @noApi MarkSubjectSeen({recipientId: string, subjectType: string, subjectRef: string})
  // The time of a waiting request is up. It carries the wording back from
  // `NotificationHeld`, so this slice does not fold a sentence for each one.
  | @noApi
  ReleaseHeldNotification({
      recipientId: string,
      reference: string,
      subjectType: string,
      subjectRef: string,
      subject: string,
      @pii("recipientId") body: string,
      origin: origin,
    })
  // Reported by the send slice once the provider has settled. Trait-owned state,
  // so this is not a host side effect — the host is never written to at all.
  | @noApi
  RecordDelivery({
      recipientId: string,
      reference: string,
      deliveryRef: string,
      providerRef: string,
    })
  // `refusedDevice` when the push service refused the device itself, for good.
  | @noApi
  RecordDeliveryFailure({
      recipientId: string,
      reference: string,
      deliveryRef: string,
      reason: string,
      @pii("recipientId") refusedDevice?: string,
    })

@schema
type error =
  // Subscribing someone the directory has never heard of. A client-facing
  // refusal, unlike the relayed commands, which record a fact instead: a person
  // is at the other end of this one and can be told.
  | RecipientUnknown
  // An empty push address, or a Web Push one without its keys or its https endpoint.
  | DeviceAddressInvalid
  // An hour outside 0 to 23 or a minute outside 0 to 59.
  | DigestTimeInvalid
  // A digest time for a recipient who does not take marketing by email: every
  // digest would be suppressed, and their unsubscribing, which changes nothing,
  // could never stop the schedule.
  | MarketingNotSubscribed

@schema
type event =
  | RecipientAnnounced({recipientId: string, @pii("recipientId") email: string})
  | NotificationSubscribed({recipientId: string, category: category, channel: channel})
  | NotificationUnsubscribed({recipientId: string, category: category, channel: channel})
  // `device` is the push address as the trait stores it, naming its service.
  // `devices` is how many are on file after the fact, so a view can say whether
  // push reaches anybody without holding the addresses.
  | DeviceAnnounced({recipientId: string, @pii("recipientId") device: string, devices: int})
  | DeviceWithdrawn({recipientId: string, @pii("recipientId") device: string, devices: int})
  // Its service will not deliver to it any more: the app was removed, say.
  | DeviceFailed({recipientId: string, @pii("recipientId") device: string, devices: int})
  | DigestTimeChosen({recipientId: string, hour: int, minute: int, zone: string})
  // The addressed message. `address` is the snapshot the send slice delivers to,
  // and the reason this event exists rather than the send slice reading state.
  | NotificationRequested({
      recipientId: string,
      category: category,
      reference: string,
      // This message's own key. One request is a message per channel, and on push
      // one per device; `reference` is what they have in common.
      deliveryRef: string,
      channel: channel,
      // Kept on the event and deliberately not on the delivery view: the send
      // slice cannot deliver without it, and this is the record of the address a
      // message actually went to, as opposed to the address of record the
      // directory holds. Answering "where was this confirmation sent" therefore
      // means reading the log, which is the right reach for personal data —
      // available to an investigation, not to every reader of a view.
      // Empty on `Inbox`, which has no address.
      @pii("recipientId") address: string,
      subjectType: string,
      subjectRef: string,
      subject: string,
      @pii("recipientId") body: string,
      // What was in force when this went out. A message should record why it was
      // sent, and until this field existed nothing did.
      origin: origin,
    })
  // Both of the ways not to send, kept apart because they mean opposite things.
  // A recipient who declined is the system working; a recipient with no address
  // is the system missing something, and one fact for both would hide every
  // delivery gap behind a legitimate preference.
  | NotificationSuppressed({
      recipientId: string,
      category: category,
      reference: string,
      subjectType: string,
      subjectRef: string,
      origin: origin,
    })
  | NotificationUndeliverable({
      recipientId: string,
      category: category,
      reference: string,
      subjectType: string,
      subjectRef: string,
      origin: origin,
    })
  // The third way of not sending: another producer owns this source. Its own
  // fact for the same reason the two above are two — and load-bearing besides,
  // because the relay resolves its TODO row on an outcome, and without this one a
  // deferred request retries its whole budget and is abandoned with nothing in
  // the log to say why.
  //
  // `sourceKey` and not `sourceId`, deliberately, and this is the one place the
  // two names differ: the slice's partition is derived from the `*Id` fields its
  // own events declare, so a produced `sourceId` here would give it two candidate
  // partitions, resolve to neither, and — worse — stop `sourceId` counting as a
  // consumed-but-not-produced key, which is what makes the claim read cross
  // partitions at all. The value is the same; only the fact is descriptive.
  | NotificationDeferred({recipientId: string, reference: string, sourceKey: string})
  // Waiting for `holdSeconds`. It holds the whole message, for the release to send.
  | NotificationHeld({
      recipientId: string,
      category: category,
      reference: string,
      subjectType: string,
      subjectRef: string,
      subject: string,
      @pii("recipientId") body: string,
      origin: origin,
      holdSeconds: int,
    })
  // Two more ways of not sending: `joinedTo`, about the same subject, is already
  // waiting; and the recipient saw the subject while this waited.
  | NotificationJoined({
      recipientId: string,
      category: category,
      reference: string,
      joinedTo: string,
      subjectType: string,
      subjectRef: string,
      origin: origin,
    })
  | NotificationDropped({recipientId: string, reference: string})
  // The wait is over; what became of the request is the next event.
  | NotificationCameDue({recipientId: string, reference: string})
  | NotificationRead({recipientId: string, reference: string})
  | NotificationDelivered({
      recipientId: string,
      reference: string,
      deliveryRef: string,
      providerRef: string,
    })
  | NotificationFailed({
      recipientId: string,
      reference: string,
      deliveryRef: string,
      reason: string,
    })

// Grafted, and this is the only record of it that survives into a deployed
// plugin — every other signal (the dependency, the spread, the rules alias, the
// conformance binding) is source-side. The value comes from the trait, so a
// rename or a removed dependency is a build error rather than a stale row.
let traits = [TraitNotification.Notification.declaration]
