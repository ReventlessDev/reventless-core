// The send half. Everything it decides is the retry split — whether a provider's
// answer is worth another attempt or is the final word — so that is what this
// asserts. Who to write to and whether to write at all were settled upstream.

@@reventless.gwt

open Ordering_Examples

let item: SendNotification.outboundItem = {
  recipientId: "c1",
  reference: "confirm:o1",
  channel: Email,
  address: "buyer@example.com",
  subject: "Your order o1 is confirmed",
  body: "Thanks.",
}

// The real `translate`, against a provider that answers `answer`.
let provider = answer =>
  fakes(~channels=[Email], ~send=async (~recipient as _, ~message as _) => answer, ())

describe("SendNotification OutboundTranslationSlice", () => {
  // scenario-id: 7c7c7c18-4d41-49de-a8c9-812e75014235
  test("an accepted message reports the provider's own id back", () =>
    givenTodo("confirm:o1", item)
    ->givenCapabilities(provider(Ok({ref: "ses-123"})))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDelivery({recipientId: customerRef, reference: confirmReference, providerRef: sesRef}),
    )
  )

  // The half that must not settle. An unreachable provider says nothing about
  // this recipient, and writing the message off would lose a confirmation over a
  // network blip.
  // scenario-id: 21b64329-72c5-45bb-8b35-35dc28e928e9
  test("an outage leaves the TODO to be retried", () =>
    givenTodo("confirm:o1", item)
    ->givenCapabilities(provider(Error(Unavailable("502"))))
    ->whenTranslated
    ->thenTodoStatus("confirm:o1", Failed)
  )

  // The half that must settle. Two more attempts would learn the same thing, and
  // the recipient's row is what needs fixing.
  // scenario-id: aa45c5c6-42f8-4337-9d8a-10be3a73ca6f
  test("a refused address is recorded as failed rather than retried", () =>
    givenTodo("confirm:o1", item)
    ->givenCapabilities(provider(Error(Refused("address on the suppression list"))))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        reason: suppressedReason,
      }),
    )
  )

  // A channel this deployment does not run. Settled for the same reason: no
  // number of attempts provisions one.
  // scenario-id: c7e99104-adf7-4c0b-b0ec-02b512d4cce1
  test("a channel the platform does not provision is recorded, not retried", () =>
    givenTodo("confirm:o1", item)
    ->givenCapabilities(provider(Error(UnsupportedChannel(Sms))))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        reason: "this deployment provisions no Sms channel",
      }),
    )
  )

  // A push preference the directory cannot address. One flat string names neither
  // the issuing service nor a Web Push subscription's keys, so there is nothing to
  // re-fuse and the provider is never asked. Recorded rather than retried: the row
  // needs a real push address, and no attempt supplies one.
  // scenario-id: 95991b91-05fe-4888-85eb-686a58b591fe
  test("a push preference the directory cannot address is recorded, not sent", () =>
    givenTodo("confirm:o1", {...item, channel: Push, address: "device-token"})
    ->givenCapabilities(provider(Ok({ref: "must-not-be-used"})))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        reason: "a push address names its issuing service, and the directory stores one flat address",
      }),
    )
  )

  // An address the directory holds that its own channel's grammar refuses. The
  // provider is never called — there is nothing to send it to.
  // scenario-id: b511e8dc-3962-4819-ace8-f8a833e5a538
  test("an address its channel cannot parse is recorded without asking the provider", () =>
    givenTodo("confirm:o1", {...item, address: "not-an-address"})
    ->givenCapabilities(provider(Ok({ref: "must-not-be-used"})))
    ->whenTranslated
    ->thenCommand(
      "c1",
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        reason: "expected an email address, got \"not-an-address\"",
      }),
    )
  )

  testSync("the request's own reference is the TODO key", () =>
    givenEvent(
      NotificationRequested({
        recipientId: "c1",
        reference: "confirm:o1",
        channel: Email,
        address: Value("buyer@example.com"),
        subject: "Your order o1 is confirmed",
        body: Value("Thanks."),
      }),
    )
    ->whenCollect
    ->thenTodos([("confirm:o1", item)])
  )

  testSync("a notice kept in the shop is not sent", () =>
    givenEvent(
      NotificationRequested({
        recipientId: "c1",
        reference: "confirm:o1",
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
