// The notification trait's own suite, run against this host's graft.
//
// Everything here is the trait's: the directory, the fallback to this shop's
// posture, and the different facts that mean "nothing was sent". None of it
// is restated in `NotificationPreferences_GWT.res`, which keeps only what the
// trait has no opinion on.

module Binding = {
  type category = NotificationPreferences.category
  let transactional: category = OrderConfirmation
  // Off by posture for a shopper who has said nothing — which is what makes the
  // opt-in half of the matrix assertable.
  let optional: category = Marketing

  module Spec = NotificationPreferences
  module Decision = NotificationPreferences_Decision

  let recipientId = "recipient-1"

  // Annotated: this slice reads back exactly what it writes, so each of these
  // names a constructor of both unions and the later declaration would
  // otherwise win. This module is the history side.
  module Consumed = {
    // A DCB slice's entity comes into existence with its first fact, so there is
    // no creation event to seed: an unannounced recipient is one with no history.
    let created: array<Spec.consumedEvent> = []
    let announced = (email): Spec.consumedEvent => RecipientAnnounced({
      recipientId,
      email: Value(email),
    })
    let subscribed = (category, channel): Spec.consumedEvent => NotificationSubscribed({
      recipientId,
      category,
      channel: Decision.channelOf(channel),
    })
    let unsubscribed = (category, channel): Spec.consumedEvent => NotificationUnsubscribed({
      recipientId,
      category,
      channel: Decision.channelOf(channel),
    })
    // Written by NotificationSourceClaims next door and read here across
    // partitions — this slice consumes them and produces neither.
    let claimed = (source, by): Spec.consumedEvent => NotificationSourceClaimed({
      sourceId: source,
      by,
    })
    let released = (source): Spec.consumedEvent => NotificationSourceReleased({sourceId: source})
  }

  let announce = email => Spec.AnnounceRecipient({recipientId, email})
  let subscribe = (category, channel) => Spec.Subscribe({
    recipientId,
    category,
    channel: Decision.channelOf(channel),
  })
  let unsubscribe = (category, channel) => Spec.Unsubscribe({
    recipientId,
    category,
    channel: Decision.channelOf(channel),
  })
  // The wording and the subject are this host's and the trait carries neither, so
  // the suite supplies whatever it likes and asserts nothing about them.
  //
  // One source nothing ever claims, so the fourteen assertions that predate the
  // handover keep deciding exactly as they did.
  let defaultSource = "OrderingDcbEventLog:OrderPlaced"

  let requestFrom = (category, reference, ~source, ~origin) => Spec.RequestNotification({
    recipientId,
    category,
    reference,
    subjectType: "Order",
    subjectRef: "o1",
    subject: "subject",
    body: "body",
    sourceId: source,
    origin: switch (origin: TraitNotification.Notification_Rules.origin) {
    | Default => Default
    | Configured => Configured({ruleId: "rule-1", ruleVersion: "1"})
    },
  })

  let request = (category, reference) =>
    requestFrom(category, reference, ~source=defaultSource, ~origin=Default)

  let announced = email => Spec.RecipientAnnounced({recipientId, email: Value(email)})
  let subscribed = (category, channel) => Spec.NotificationSubscribed({
    recipientId,
    category,
    channel: Decision.channelOf(channel),
  })
  let unsubscribed = (category, channel) => Spec.NotificationUnsubscribed({
    recipientId,
    category,
    channel: Decision.channelOf(channel),
  })
  let requested = (
    category,
    reference,
    channel,
    address,
    ~deliveryRef,
  ) => Spec.NotificationRequested({
    recipientId,
    category,
    reference,
    deliveryRef,
    channel: Decision.channelOf(channel),
    address: Value(address),
    subjectType: "Order",
    subjectRef: "o1",
    subject: "subject",
    body: Value("body"),
    origin: Default,
  })
  let requestedConfigured = (
    category,
    reference,
    channel,
    address,
    ~deliveryRef,
  ) => Spec.NotificationRequested({
    recipientId,
    category,
    reference,
    deliveryRef,
    channel: Decision.channelOf(channel),
    address: Value(address),
    subjectType: "Order",
    subjectRef: "o1",
    subject: "subject",
    body: Value("body"),
    // Matches what `requestFrom(~origin=Configured)` above sends in.
    origin: Configured({ruleId: "rule-1", ruleVersion: "1"}),
  })
  let deferred = (reference, source) => Spec.NotificationDeferred({
    recipientId,
    reference,
    sourceKey: source,
  })
  let markRead = reference => Spec.MarkNotificationRead({recipientId, reference})
  let read = reference => Spec.NotificationRead({recipientId, reference})
  // The subject rides through the two decisions not to send as well: what a
  // suppressed or undeliverable notification was about is the whole reason those
  // rows are worth reading.
  let suppressed = (category, reference) => Spec.NotificationSuppressed({
    recipientId,
    category,
    reference,
    subjectType: "Order",
    subjectRef: "o1",
    origin: Default,
  })
  let undeliverable = (category, reference) => Spec.NotificationUndeliverable({
    recipientId,
    category,
    reference,
    subjectType: "Order",
    subjectRef: "o1",
    origin: Default,
  })

  let recipientUnknown = Spec.RecipientUnknown

  let addressA = "buyer@example.com"
  let addressB = "new@example.com"
  let announcedChannel: TraitNotification.Notification_Rules.channel = Email
  // This shop announces an inbox and nothing else, so SMS is a channel a shopper
  // can want and not be reached on — which is the state the undeliverable arm
  // exists for.
  let unreachableChannel = Some(TraitNotification.Notification_Rules.Sms)

  let addressOf = token =>
    TraitNotification.Notification_PushAddress.toString(Fcm({registrationToken: token}))
  let device = token => Reventless.Pii.Value(addressOf(token))
  let devices: option<
    TraitNotification.Notification.devices<Spec.command, Spec.consumedEvent, Spec.event>,
  > = Some({
    tokenA: "device-a",
    tokenB: "device-b",
    addressOf,
    announce: token => AnnounceDevice({recipientId, service: Fcm, address: token}),
    withdraw: token => WithdrawDevice({recipientId, service: Fcm, address: token}),
    reportRefused: (reference, deliveryRef, token) => RecordDeliveryFailure({
      recipientId,
      reference,
      deliveryRef,
      reason: "gone",
      refusedDevice: addressOf(token),
    }),
    consumedAnnounced: token => DeviceAnnounced({recipientId, device: device(token)}),
    consumedFailed: token => DeviceFailed({recipientId, device: device(token)}),
    announced: (token, ~left) => DeviceAnnounced({
      recipientId,
      device: device(token),
      devices: left,
    }),
    withdrawn: (token, ~left) => DeviceWithdrawn({
      recipientId,
      device: device(token),
      devices: left,
    }),
    failed: (token, ~left) => DeviceFailed({recipientId, device: device(token), devices: left}),
    deliveryFailed: (reference, deliveryRef) => NotificationFailed({
      recipientId,
      reference,
      deliveryRef,
      reason: "gone",
    }),
  })

  let waiting: option<
    TraitNotification.Notification.waiting<category, Spec.command, Spec.consumedEvent, Spec.event>,
  > = Some({
    subject: "o1",
    otherSubject: "o1-other",
    hold: (category, reference, ~subject, ~seconds) => RequestNotification({
      recipientId,
      category,
      reference,
      subjectType: "Order",
      subjectRef: subject,
      subject: "subject",
      body: "body",
      sourceId: defaultSource,
      origin: Default,
      holdSeconds: seconds,
    }),
    seen: subject => MarkSubjectSeen({
      recipientId,
      subjectType: "Order",
      subjectRef: subject,
    }),
    due: reference => ReleaseHeldNotification({
      recipientId,
      reference,
      subjectType: "Order",
      subjectRef: "o1",
      subject: "subject",
      body: "body",
      origin: Default,
    }),
    consumedHeld: (category, reference, ~subject) => NotificationHeld({
      recipientId,
      category,
      reference,
      subjectType: "Order",
      subjectRef: subject,
      holdSeconds: 600,
    }),
    consumedDropped: reference => NotificationDropped({recipientId, reference}),
    consumedCameDue: reference => NotificationCameDue({recipientId, reference}),
    held: (category, reference, ~subject, ~seconds) => NotificationHeld({
      recipientId,
      category,
      reference,
      subjectType: "Order",
      subjectRef: subject,
      subject: "subject",
      body: Value("body"),
      origin: Default,
      holdSeconds: seconds,
    }),
    joined: (category, reference, ~joinedTo) => NotificationJoined({
      recipientId,
      category,
      reference,
      joinedTo,
      subjectType: "Order",
      subjectRef: "o1",
      origin: Default,
    }),
    dropped: reference => NotificationDropped({recipientId, reference}),
    cameDue: reference => NotificationCameDue({recipientId, reference}),
  })
}

module Conformance = TraitNotification.Notification_Conformance.Make(Binding)

Conformance.register()
