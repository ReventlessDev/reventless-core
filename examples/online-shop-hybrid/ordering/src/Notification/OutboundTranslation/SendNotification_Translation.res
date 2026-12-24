@@reventless.translation

// Keyed by the message, not by the request: a request is a message per channel and
// per device, and each is sent. A redelivery lands on the row already there.
let collect = (event, ~sourceId as _) =>
  switch event {
  // Kept in the shop by the `Notices` view; there is nothing to send.
  | NotificationRequested({channel: Inbox}) => []
  | NotificationRequested({
      recipientId,
      reference,
      deliveryRef,
      channel,
      address: Value(address),
      subject,
      body: Value(body),
    }) => [(deliveryRef, {recipientId, reference, deliveryRef, channel, address, subject, body})]
  // The recipient was erased before the message went: nothing to deliver to.
  | NotificationRequested(_) => []
  }

// The one place the domain's channel vocabulary meets the platform's. Two
// declarations rather than one shared type because a schema type has to travel
// on the wire and the capability's does not — and this switch is where a channel
// the platform grows would show up as a compile error rather than as a silence.
let recipientFor = (item: outboundItem) =>
  switch item.channel {
  | Email =>
    item.address
    ->Reventless.Email.fromString
    ->Result.map(email => Reventless.Messaging.ToEmail(email))
  | Sms =>
    item.address
    ->Reventless.Phone.fromString
    ->Result.map(phone => Reventless.Messaging.ToSms(phone))
  // The stored string names its service, so it is one this can take apart.
  | Push =>
    item.address
    ->TraitNotification.Notification_PushAddress.fromString
    ->Result.map(address => Reventless.Messaging.ToPush(address))
  // `collect` opens no row for one, so this is only what the switch requires.
  | Inbox => Error("a kept notice is not sent")
  }

// The device to take off the directory. Only when the provider refused it: an
// address this deployment has no service for is as good as it was.
let refusedDevice = (item: outboundItem, failure: Reventless.Messaging.failure) =>
  switch (item.channel, failure) {
  | (Push, Refused(_)) => Some(item.address)
  | _ => None
  }

let translate = async (_id, item: outboundItem, ~capabilities: Reventless.Capabilities.t) =>
  switch recipientFor(item) {
  // An address the directory holds that its own channel cannot use. Not retryable
  // and not the provider's fault, so it is recorded as a failure rather than
  // raised: the recipient's row is what needs fixing.
  | Error(why) =>
    Ok(
      Some((
        item.recipientId,
        RecordDeliveryFailure({
          recipientId: item.recipientId,
          reference: item.reference,
          deliveryRef: item.deliveryRef,
          reason: why,
          refusedDevice: ?(item.channel == Push ? Some(item.address) : None),
        }),
      )),
    )
  | Ok(recipient) =>
    switch await capabilities.messaging.send(
      ~recipient,
      ~message={subject: item.subject, body: item.body},
    ) {
    | Ok({ref}) =>
      Ok(
        Some((
          item.recipientId,
          RecordDelivery({
            recipientId: item.recipientId,
            reference: item.reference,
            deliveryRef: item.deliveryRef,
            providerRef: ref,
          }),
        )),
      )
    // The retry split, taken from the port rather than re-decided here. An outage
    // goes back as `Error` and is swept; a refusal is settled, so reporting it as
    // a failure now beats spending two more attempts to learn the same thing.
    | Error(failure) =>
      Reventless.Messaging.retriable(failure)
        ? Error(Reventless.Messaging.failureReason(failure))
        : Ok(
            Some((
              item.recipientId,
              RecordDeliveryFailure({
                recipientId: item.recipientId,
                reference: item.reference,
                deliveryRef: item.deliveryRef,
                reason: Reventless.Messaging.failureReason(failure),
                refusedDevice: ?refusedDevice(item, failure),
              }),
            )),
          )
    }
  }

// The budget is spent and the provider never answered. Recording it beats leaving
// the row pending forever — and it is the second reason the capability must be
// declared, since an unprovisioned sender reaches here every single time.
let onExhausted = (_id, item: outboundItem, ~lastError) => Some((
  item.recipientId,
  RecordDeliveryFailure({
    recipientId: item.recipientId,
    reference: item.reference,
    deliveryRef: item.deliveryRef,
    reason: lastError->Option.getOr("the messaging provider never answered"),
  }),
))
