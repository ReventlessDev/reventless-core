@@reventless.decision

// The directory, the matrix and the dispatch decision are the trait's; this file
// is the mapping onto them plus the two things the trait has no opinion about —
// which kinds this shop offers, and whether an unheard-from shopper gets them.
module Rules = TraitNotification.Notification_Rules
module PushAddress = TraitNotification.Notification_PushAddress

// Whether a recipient who has said nothing should be notified. Per category,
// never globally: a confirmation is one they asked for by placing the order, and
// withholding it until they opt in would be a broken shop; marketing is the
// opposite, and one global default forces both onto whichever answer is worse for
// the other.
//
// Email only. A channel a shopper has not chosen is not a channel they gave an
// address for, so defaulting SMS on would mean guessing where to send.
let posture = (category: string, channel: Rules.channel) =>
  switch (category, channel) {
  | ("OrderConfirmation", Email)
  | ("ShippingUpdate", Email) => true
  | _ => false
  }

let categoryKey = (category: category) =>
  switch category {
  | OrderConfirmation => "OrderConfirmation"
  | ShippingUpdate => "ShippingUpdate"
  | Marketing => "Marketing"
  }

let categoryOf = (key: string) =>
  switch key {
  | "ShippingUpdate" => ShippingUpdate
  | "Marketing" => Marketing
  // The transactional default. A key this build does not know can only come from
  // an event an older or newer version of this slice wrote, and confirming an
  // order the shopper placed is the safer of the two ways to be wrong.
  | _ => OrderConfirmation
  }

let channelKey = (channel: channel): Rules.channel =>
  switch channel {
  | Email => Email
  | Sms => Sms
  | Push => Push
  | Inbox => Inbox
  }

let channelOf = (channel: Rules.channel): channel =>
  switch channel {
  | Email => Email
  | Sms => Sms
  | Push => Push
  | Inbox => Inbox
  }

let serviceKey = (service: pushService): PushAddress.service =>
  switch service {
  | Apns => Apns
  | Fcm => Fcm
  | WebPush => WebPush
  }

// The trait's own value, refolded per decision. The host stores nothing else:
// what the shop knows about a recipient's notification preferences IS the trait's
// directory, so a second record beside it would be a second source of truth.
type state = Rules.t

let initialState = Rules.empty

let evolve = (state, event: consumedEvent) =>
  switch event {
  | RecipientAnnounced({email: Value(email)}) =>
    state->Rules.evolve(Announced({channel: Email, address: email}))
  // An erased recipient has no address: what is owed them is undeliverable.
  | RecipientAnnounced(_) => state
  | NotificationSubscribed({category, channel}) =>
    state->Rules.evolve(Subscribed({category: categoryKey(category), channel: channelKey(channel)}))
  | NotificationUnsubscribed({category, channel}) =>
    state->Rules.evolve(
      Unsubscribed({category: categoryKey(category), channel: channelKey(channel)}),
    )
  | DeviceAnnounced({device: Value(address)}) =>
    state->Rules.evolve(Announced({channel: Push, address}))
  | DeviceWithdrawn({device: Value(address)}) =>
    state->Rules.evolve(Withdrawn({channel: Push, address}))
  | DeviceFailed({device: Value(address)}) =>
    state->Rules.evolve(AddressFailed({channel: Push, address}))
  // An erased recipient has no device either.
  | DeviceAnnounced(_) | DeviceWithdrawn(_) | DeviceFailed(_) => state
  | NotificationHeld({category, reference, subjectType, subjectRef, holdSeconds}) =>
    state->Rules.evolve(
      Held({
        category: categoryKey(category),
        reference,
        subjectType,
        subject: subjectRef,
        seconds: holdSeconds,
      }),
    )
  | NotificationDropped({reference}) => state->Rules.evolve(Dropped({reference: reference}))
  | NotificationCameDue({reference}) => state->Rules.evolve(CameDue({reference: reference}))
  // Read across partitions from `NotificationSourceClaims` — see the source field
  // on `RequestNotification`.
  | NotificationSourceClaimed({sourceId, by}) =>
    state->Rules.evolve(Claimed({source: sourceId, by}))
  | NotificationSourceReleased({sourceId}) => state->Rules.evolve(Released({source: sourceId}))
  }

// The trait decides; this names what it decided in the shop's own vocabulary.
//
// `option` because two of the trait's facts belong to the claims slice next door:
// this component reads them and never writes them, so there is no event of its
// own to name them with.
let named = (state, recipientId, fact: Rules.fact) => {
  let devices = () => state->Rules.evolve(fact)->Rules.addressesFor(Push)->Array.length
  switch fact {
  | Announced({channel: Push, address}) =>
    Some(DeviceAnnounced({recipientId, device: Value(address), devices: devices()}))
  | Withdrawn({channel: Push, address}) =>
    Some(DeviceWithdrawn({recipientId, device: Value(address), devices: devices()}))
  | AddressFailed({channel: Push, address}) =>
    Some(DeviceFailed({recipientId, device: Value(address), devices: devices()}))
  // This shop never withdraws an email, and the trait fails none.
  | Withdrawn(_)
  | AddressFailed(_)
  | Claimed(_)
  | Released(_) =>
    None
  | Deferred({reference, source}) =>
    Some(NotificationDeferred({recipientId, reference, sourceKey: source}))
  | Read({reference}) => Some(NotificationRead({recipientId, reference}))
  | Held({category, reference, subjectType, subject, seconds}) =>
    Some(
      NotificationHeld({
        recipientId,
        category: categoryOf(category),
        reference,
        subjectType,
        subjectRef: subject,
        subject: "",
        body: Value(""),
        origin: Default,
        holdSeconds: seconds,
      }),
    )
  | Joined({category, reference, joinedTo}) =>
    Some(
      NotificationJoined({
        recipientId,
        category: categoryOf(category),
        reference,
        joinedTo,
        subjectType: "",
        subjectRef: "",
        origin: Default,
      }),
    )
  | Dropped({reference}) => Some(NotificationDropped({recipientId, reference}))
  | CameDue({reference}) => Some(NotificationCameDue({recipientId, reference}))
  | Announced({address}) => Some(RecipientAnnounced({recipientId, email: Value(address)}))
  | Subscribed({category, channel}) =>
    Some(
      NotificationSubscribed({
        recipientId,
        category: categoryOf(category),
        channel: channelOf(channel),
      }),
    )
  | Unsubscribed({category, channel}) =>
    Some(
      NotificationUnsubscribed({
        recipientId,
        category: categoryOf(category),
        channel: channelOf(channel),
      }),
    )
  | Requested({category, reference, deliveryRef, channel, address}) =>
    Some(
      NotificationRequested({
        recipientId,
        category: categoryOf(category),
        reference,
        deliveryRef,
        channel: channelOf(channel),
        address: Value(address),
        // Composed by the requester and carried through untouched — the trait has
        // no opinion about wording, about what an occurrence is, or about which
        // rule asked. All of it rides on the command and is put back in `decide`.
        subjectType: "",
        subjectRef: "",
        subject: "",
        body: Value(""),
        origin: Default,
      }),
    )
  | Suppressed({category, reference}) =>
    Some(
      NotificationSuppressed({
        recipientId,
        category: categoryOf(category),
        reference,
        subjectType: "",
        subjectRef: "",
        origin: Default,
      }),
    )
  | Undeliverable({category, reference}) =>
    Some(
      NotificationUndeliverable({
        recipientId,
        category: categoryOf(category),
        reference,
        subjectType: "",
        subjectRef: "",
        origin: Default,
      }),
    )
  }
}

let through = (state, recipientId, op) =>
  switch state->Rules.decide(op, ~posture) {
  | Ok(facts) => Ok(facts->Array.filterMap(named(state, recipientId, _)))
  | Error(Rules.RecipientUnknown) => Error(RecipientUnknown)
  }

// The words and the subject belong to the requester, and the trait's facts carry
// neither, because a trait has no business holding a sentence and refuses to know
// what an occurrence is. So the facts are named as usual and both are put back.
//
// Every outcome gets the subject, not just the sent one: what a suppressed or
// undeliverable notification was about is exactly what makes those rows worth
// reading.
let worded = (events, ~subjectType, ~subjectRef, ~subject, ~body, ~origin) =>
  events->Array.map(event =>
    switch event {
    | NotificationRequested(fields) =>
      NotificationRequested({
        ...fields,
        subjectType,
        subjectRef,
        subject,
        body: Reventless.Pii.Value(body),
        origin,
      })
    | NotificationHeld(fields) => NotificationHeld({...fields, subject, body: Value(body), origin})
    | NotificationJoined(fields) => NotificationJoined({...fields, subjectType, subjectRef, origin})
    | NotificationSuppressed(fields) =>
      NotificationSuppressed({...fields, subjectType, subjectRef, origin})
    | NotificationUndeliverable(fields) =>
      NotificationUndeliverable({...fields, subjectType, subjectRef, origin})
    | other => other
    }
  )

let decide = (state, command) =>
  switch command {
  | AnnounceRecipient({recipientId, email}) =>
    through(state, recipientId, Announce({channel: Email, address: email}))
  | Subscribe({recipientId, category, channel}) =>
    through(
      state,
      recipientId,
      Subscribe({category: categoryKey(category), channel: channelKey(channel)}),
    )
  | Unsubscribe({recipientId, category, channel}) =>
    through(
      state,
      recipientId,
      Unsubscribe({category: categoryKey(category), channel: channelKey(channel)}),
    )

  | AnnounceDevice({recipientId, service, address, ?p256dh, ?auth}) =>
    switch PushAddress.make(~service=serviceKey(service), ~address, ~p256dh?, ~auth?) {
    | Ok(device) =>
      through(state, recipientId, Announce({channel: Push, address: device->PushAddress.toString}))
    | Error(_) => Error(DeviceAddressInvalid)
    }
  | WithdrawDevice({recipientId, service, address}) =>
    switch state
    ->Rules.addressesFor(Push)
    ->Array.find(held => held->PushAddress.names(~service=serviceKey(service), ~address)) {
    | Some(device) => through(state, recipientId, Withdraw({channel: Push, address: device}))
    | None => Ok([])
    }

  | MarkNotificationRead({recipientId, reference}) =>
    through(state, recipientId, MarkRead({reference: reference}))

  | RequestNotification({
      recipientId,
      category,
      reference,
      subjectType,
      subjectRef,
      subject,
      body,
      sourceId,
      origin,
      ?holdSeconds,
    }) =>
    through(
      state,
      recipientId,
      Request({
        category: categoryKey(category),
        reference,
        source: sourceId,
        // The trait needs only which of the two yields to a claim; which rule it
        // was is this shop's fact, put back below.
        origin: switch origin {
        | Default => Default
        | Configured(_) => Configured
        },
        hold: ?(
          holdSeconds->Option.map((seconds): Rules.hold => {
            seconds,
            subjectType,
            subject: subjectRef,
          })
        ),
      }),
    )->Result.map(worded(_, ~subjectType, ~subjectRef, ~subject, ~body, ~origin))

  | MarkSubjectSeen({recipientId, subjectType, subjectRef}) =>
    through(state, recipientId, Seen({subjectType, subject: subjectRef}))
  | ReleaseHeldNotification({
      recipientId,
      reference,
      subjectType,
      subjectRef,
      subject,
      body,
      origin,
    }) =>
    through(state, recipientId, Due({reference: reference}))->Result.map(
      worded(_, ~subjectType, ~subjectRef, ~subject, ~body, ~origin),
    )

  // Not the trait's: when a digest comes is this shop's offer, and the trait holds
  // no time. Only a recipient the directory knows, who takes marketing by email,
  // may choose one; unsubscribing from it is then what stops the digest.
  | ChooseDigestTime({recipientId, hour, minute, zone}) =>
    if state.contacts->Array.length == 0 {
      Error(RecipientUnknown)
    } else if hour < 0 || hour > 23 || minute < 0 || minute > 59 {
      Error(DigestTimeInvalid)
    } else if !(state->Rules.enabled(~posture, "Marketing", Email)) {
      Error(MarketingNotSubscribed)
    } else {
      Ok([DigestTimeChosen({recipientId, hour, minute, zone})])
    }

  // Reported by the send slice once the provider has settled. No rule to state —
  // the outcome is whatever the provider said — so these stay here rather than
  // being pushed through a trait that would only pass them along.
  | RecordDelivery({recipientId, reference, deliveryRef, providerRef}) =>
    Ok([NotificationDelivered({recipientId, reference, deliveryRef, providerRef})])
  | RecordDeliveryFailure({recipientId, reference, deliveryRef, reason, ?refusedDevice}) =>
    let failed = NotificationFailed({recipientId, reference, deliveryRef, reason})
    switch refusedDevice {
    | None => Ok([failed])
    | Some(address) =>
      through(state, recipientId, RefuseAddress({channel: Push, address}))->Result.map(facts =>
        [failed]->Array.concat(facts)
      )
    }
  }
