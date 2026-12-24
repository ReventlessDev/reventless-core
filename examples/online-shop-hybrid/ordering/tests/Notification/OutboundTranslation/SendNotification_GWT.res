// The send half. Everything it decides is the retry split — whether a provider's
// answer is worth another attempt or is the final word — so that is what this
// asserts. Who to write to and whether to write at all were settled upstream.

@@reventless.gwt

open Ordering_Examples

let item: SendNotification.outboundItem = {
  recipientId: "c1",
  reference: "confirm:o1",
  deliveryRef: "confirm:o1:Email",
  channel: Email,
  address: "buyer@example.com",
  subject: "Your order o1 is confirmed",
  body: "Thanks.",
}

let phone: SendNotification.outboundItem = {
  ...item,
  deliveryRef: "confirm:o1:Push:1",
  channel: Push,
  address: "fcm:device-a",
}

let toPhone = (deliveryRef, address) => NotificationRequested({
  recipientId: "c1",
  reference: "confirm:o1",
  deliveryRef,
  channel: Push,
  address: Value(address),
  subject: item.subject,
  body: Value(item.body),
})

// The real `translate`, against a provider that answers `answer`.
let provider = answer =>
  fakes(~channels=[Email], ~send=async (~recipient as _, ~message as _) => answer, ())

describe("SendNotification OutboundTranslationSlice", () => {
  // scenario-id: 7c7c7c18-4d41-49de-a8c9-812e75014235
  test("an accepted message reports the provider's own id back", () =>
    givenTodo("confirm:o1:Email", item)
    ->givenCapabilities(provider(Ok({ref: "ses-123"})))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDelivery({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        providerRef: sesRef,
      }),
    )
  )

  // The half that must not settle. An unreachable provider says nothing about
  // this recipient, and writing the message off would lose a confirmation over a
  // network blip.
  // scenario-id: 21b64329-72c5-45bb-8b35-35dc28e928e9
  test("an outage leaves the TODO to be retried", () =>
    givenTodo("confirm:o1:Email", item)
    ->givenCapabilities(provider(Error(Unavailable("502"))))
    ->whenTranslated
    ->thenTodoStatus("confirm:o1:Email", Failed)
  )

  // The half that must settle. Two more attempts would learn the same thing, and
  // the recipient's row is what needs fixing.
  // scenario-id: aa45c5c6-42f8-4337-9d8a-10be3a73ca6f
  test("a refused address is recorded as failed rather than retried", () =>
    givenTodo("confirm:o1:Email", item)
    ->givenCapabilities(provider(Error(Refused("address on the suppression list"))))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        reason: suppressedReason,
      }),
    )
  )

  // A channel this deployment does not run. Settled for the same reason: no
  // number of attempts provisions one.
  // scenario-id: c7e99104-adf7-4c0b-b0ec-02b512d4cce1
  test("a channel the platform does not provision is recorded, not retried", () =>
    givenTodo("confirm:o1:Email", item)
    ->givenCapabilities(provider(Error(UnsupportedChannel(Sms))))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        reason: "this deployment provisions no Sms channel",
      }),
    )
  )

  test("a device gets its message through the service that issued its address", () =>
    givenTodo("confirm:o1:Push:1", phone)
    ->givenCapabilities(
      fakes(
        ~channels=[],
        ~pushServices=[FcmService],
        ~send=async (~recipient, ~message as _) =>
          recipient == ToPush(Fcm({registrationToken: "device-a"}))
            ? Ok({ref: "fcm-1"})
            : Error(Unavailable("not the device")),
        (),
      ),
    )
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDelivery({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Push:1",
        providerRef: "fcm-1",
      }),
    )
  )

  test("a device its service refuses is reported as refused", () =>
    givenTodo("confirm:o1:Push:1", phone)
    ->givenCapabilities(provider(Error(Refused("unregistered"))))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Push:1",
        reason: "unregistered",
        refusedDevice: "fcm:device-a",
      }),
    )
  )

  // The address is as good as it was: another deployment may run its service.
  test("a device this deployment has no service for is not reported as refused", () =>
    givenTodo("confirm:o1:Push:1", phone)
    ->givenCapabilities(provider(Error(UnsupportedPushService(FcmService))))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Push:1",
        reason: "this deployment provisions push, but not FCM",
      }),
    )
  )

  // Not the request's reference, which the person's other device shares.
  testSync("a second device's message has a TODO row of its own", () =>
    givenEvent(toPhone("confirm:o1:Push:2", "fcm:device-b"))
    ->whenCollect
    ->thenTodos([
      ("confirm:o1:Push:2", {...phone, deliveryRef: "confirm:o1:Push:2", address: "fcm:device-b"}),
    ])
  )

  // An address the directory holds that its own channel's grammar refuses. The
  // provider is never called — there is nothing to send it to.
  // scenario-id: b511e8dc-3962-4819-ace8-f8a833e5a538
  test("an address its channel cannot parse is recorded without asking the provider", () =>
    givenTodo("confirm:o1:Email", {...item, address: "not-an-address"})
    ->givenCapabilities(provider(Ok({ref: "must-not-be-used"})))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        reason: "expected an email address, got \"not-an-address\"",
      }),
    )
  )

  testSync("the message's own key is the TODO key", () =>
    givenEvent(
      NotificationRequested({
        recipientId: "c1",
        reference: "confirm:o1",
        deliveryRef: "confirm:o1:Email",
        channel: Email,
        address: Value("buyer@example.com"),
        subject: "Your order o1 is confirmed",
        body: Value("Thanks."),
      }),
    )
    ->whenCollect
    ->thenTodos([("confirm:o1:Email", item)])
  )

  testSync("a notice kept in the shop is not sent", () =>
    givenEvent(
      NotificationRequested({
        recipientId: "c1",
        reference: "confirm:o1",
        deliveryRef: "confirm:o1:Email",
        channel: Inbox,
        address: Value(""),
        subject: "Your order o1 is confirmed",
        body: Value("Thanks."),
      }),
    )
    ->whenCollect
    ->thenTodos([])
  )
})
