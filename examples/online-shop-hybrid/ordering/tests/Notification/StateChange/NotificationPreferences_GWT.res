@@reventless.gwt

open Ordering_Examples

// What is left after the trait's suite took the competency.
//
// The directory, the matrix and the three ways to send nothing are asserted by
// `NotificationConformance_GWT.res` and are deliberately not restated here: a
// rule the suite covers must not also live in the host's tests, or the two drift
// and neither is the source of truth.
//
// What stays is what this shop knows and the trait does not — its wording, and
// what it does with a provider's answer.

describe("NotificationPreferences StateChangeSlice", () => {
  let announced: array<consumedEvent> = [
    RecipientAnnounced({recipientId: "c1", email: Value("buyer@example.com")}),
  ]

  // The trait's `Requested` fact carries a recipient, a kind, a reference, a
  // channel and an address — no sentence, because a trait has no business holding
  // one, and no subject, because it refuses to know what an occurrence is. So
  // both travel on the command and are put back after the decision, which is host
  // code and is the one part of this mapping that is not a rename.
  // scenario-id: d290b174-0fd6-4bbc-8993-bc5b40743474
  test("the requester's own wording and subject survive the decision", () =>
    givenEvents(announced)
    ->whenCmd(
      RequestNotification({
        recipientId: customerRef,
        category: OrderConfirmation,
        reference: confirmReference,
        subjectType: orderSubject,
        subjectRef: orderRef,
        subject: confirmationSubject,
        body: confirmationBody,
        sourceId: orderPlacedSource,
        origin: Default,
      }),
    )
    ->thenEvents([
      NotificationRequested({
        recipientId: customerRef,
        category: OrderConfirmation,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        channel: Email,
        address: Value("buyer@example.com"),
        subjectType: orderSubject,
        subjectRef: orderRef,
        subject: confirmationSubject,
        body: Value(confirmationBody),
        origin: Default,
      }),
      NotificationRequested({
        recipientId: customerRef,
        category: OrderConfirmation,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Inbox",
        channel: Inbox,
        address: Value(""),
        subjectType: orderSubject,
        subjectRef: orderRef,
        subject: confirmationSubject,
        body: Value(confirmationBody),
        origin: Default,
      }),
    ])
  )

  test("a shopper who wants shipping updates by email alone gets no kept one", () =>
    givenEvents(
      announced->Array.concat([
        NotificationUnsubscribed({
          recipientId: customerRef,
          category: ShippingUpdate,
          channel: Inbox,
        }),
      ]),
    )
    ->whenCmd(
      RequestNotification({
        recipientId: customerRef,
        category: ShippingUpdate,
        reference: "shipped:o1",
        subjectType: orderSubject,
        subjectRef: orderRef,
        subject: "Your order o1 is on its way",
        body: "It left our warehouse.",
        sourceId: orderPlacedSource,
        origin: Default,
      }),
    )
    ->thenEvent(
      NotificationRequested({
        recipientId: customerRef,
        category: ShippingUpdate,
        reference: "shipped:o1",
        deliveryRef: "shipped:o1:Email",
        channel: Email,
        address: Value("buyer@example.com"),
        subjectType: orderSubject,
        subjectRef: orderRef,
        subject: "Your order o1 is on its way",
        body: Value("It left our warehouse."),
        origin: Default,
      }),
    )
  )

  // The subject rides through a decision NOT to send as well. A suppressed row
  // that could not say what it was about would leave the view able to report that
  // something was withheld and not which order it concerned.
  // scenario-id: f1a44d87-8963-4d34-8ce1-d3b590cd1894
  test("a suppressed request still records what it was about", () =>
    givenEvents(announced)
    ->whenCmd(
      RequestNotification({
        recipientId: customerRef,
        category: Marketing,
        reference: "promo:o1",
        subjectType: orderSubject,
        subjectRef: orderRef,
        subject: "Deals for you",
        body: "Have a look.",
        sourceId: orderPlacedSource,
        origin: Default,
      }),
    )
    ->thenEvent(
      NotificationSuppressed({
        recipientId: customerRef,
        category: Marketing,
        reference: "promo:o1",
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: Default,
      }),
    )
  )

  // No rule to state — the outcome is whatever the provider said — which is why
  // these two arms stayed in the host rather than being pushed through a trait
  // that would only pass them along.
  // scenario-id: b80a14eb-1927-409b-b17c-f0b9212b4250
  test("an accepted send is recorded with the provider's own id", () =>
    givenEvents(announced)
    ->whenCmd(
      RecordDelivery({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        providerRef: sesRef,
      }),
    )
    ->thenEvent(
      NotificationDelivered({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        providerRef: sesRef,
      }),
    )
  )

  // scenario-id: 22353423-b156-46a3-956a-a1aa92053f82
  test("a settled refusal is recorded with its reason", () =>
    givenEvents(announced)
    ->whenCmd(
      RecordDeliveryFailure({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        reason: suppressedReason,
      }),
    )
    ->thenEvent(
      NotificationFailed({
        recipientId: customerRef,
        reference: confirmReference,
        deliveryRef: "confirm:o1:Email",
        reason: suppressedReason,
      }),
    )
  )

  // The time a recipient chooses for the marketing digest is recorded as they gave
  // it; `MarketingDigest` turns it into their schedule.
  // scenario-id: f5727c49-9c2f-4369-905f-95f7feeff996
  test("a recipient who takes marketing by email chooses when their digest comes", () =>
    givenEvents(
      announced->Array.concat([
        NotificationSubscribed({recipientId: customerRef, category: Marketing, channel: Email}),
      ]),
    )
    ->whenCmd(
      ChooseDigestTime({recipientId: customerRef, hour: 7, minute: 30, zone: "Europe/Berlin"}),
    )
    ->thenEvent(
      DigestTimeChosen({recipientId: customerRef, hour: 7, minute: 30, zone: "Europe/Berlin"}),
    )
  )

  // scenario-id: 196824d8-138d-4f47-b508-1bfb7717f180
  test("a recipient the directory has never heard of cannot choose one", () =>
    givenEvents([])
    ->whenCmd(ChooseDigestTime({recipientId: customerRef, hour: 7, minute: 30, zone: ""}))
    ->thenError(RecipientUnknown)
  )

  // Marketing is off unless chosen, so without this every digest would be
  // suppressed, and an unsubscribe that changes nothing could never stop it.
  // scenario-id: 4ef71cf6-5290-4edf-8a5f-cadd573ed841
  test("a recipient who does not take marketing by email cannot choose one", () =>
    givenEvents(
      announced->Array.concat([
        NotificationSubscribed({recipientId: customerRef, category: Marketing, channel: Sms}),
      ]),
    )
    ->whenCmd(ChooseDigestTime({recipientId: customerRef, hour: 7, minute: 30, zone: ""}))
    ->thenError(MarketingNotSubscribed)
  )

  // scenario-id: 1aa9178d-50b2-4c70-a255-e56e9aae9ac4
  test("a time of day that does not exist is refused", () =>
    givenEvents(announced)
    ->whenCmd(ChooseDigestTime({recipientId: customerRef, hour: 24, minute: 0, zone: ""}))
    ->thenError(DigestTimeInvalid)
  )

  // A browser may hand out new keys for the subscription it has. Kept beside the old
  // ones it would be a second device, and the person would be told twice.
  test("a browser's new keys take the place of its old ones", () =>
    givenEvents([
      DeviceAnnounced({
        recipientId: "c1",
        device: Value(`webpush:{"endpoint":"https://push.example/1","p256dh":"old","auth":"old"}`),
      }),
    ])
    ->whenCmd(
      AnnounceDevice({
        recipientId: customerRef,
        service: WebPush,
        address: "https://push.example/1",
        p256dh: "new",
        auth: "new",
      }),
    )
    ->thenEvent(
      DeviceAnnounced({
        recipientId: customerRef,
        device: Value(`webpush:{"endpoint":"https://push.example/1","p256dh":"new","auth":"new"}`),
        devices: 1,
      }),
    )
  )

  test("a browser is withdrawn by its endpoint, without its keys", () =>
    givenEvents([
      DeviceAnnounced({
        recipientId: "c1",
        device: Value(`webpush:{"endpoint":"https://push.example/1","p256dh":"k","auth":"a"}`),
      }),
    ])
    ->whenCmd(
      WithdrawDevice({
        recipientId: customerRef,
        service: WebPush,
        address: "https://push.example/1",
      }),
    )
    ->thenEvent(
      DeviceWithdrawn({
        recipientId: customerRef,
        device: Value(`webpush:{"endpoint":"https://push.example/1","p256dh":"k","auth":"a"}`),
        devices: 0,
      }),
    )
  )

  test("a Web Push address without its keys is refused", () =>
    givenEvents([])
    ->whenCmd(
      AnnounceDevice({
        recipientId: customerRef,
        service: WebPush,
        address: "https://push.example/1",
      }),
    )
    ->thenError(DeviceAddressInvalid)
  )

  test("a Web Push endpoint that is not https is refused", () =>
    givenEvents([])
    ->whenCmd(
      AnnounceDevice({
        recipientId: customerRef,
        service: WebPush,
        address: "http://169.254.169.254/",
        p256dh: "k",
        auth: "a",
      }),
    )
    ->thenError(DeviceAddressInvalid)
  )
})
