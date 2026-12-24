// The wait across its slices: `NotificationPreferences` holds a request,
// `HeldNotificationRelease` asks for it at its time, and the same slice sends it.
@@reventless.gwt

let at = minutes => `2026-10-16T18:${minutes}:00.000Z`

let request = (~reference): NotificationPreferences.command => RequestNotification({
  recipientId: "c1",
  category: OrderConfirmation,
  reference,
  subjectType: "Order",
  subjectRef: "o1",
  subject: "Your order o1 is confirmed",
  body: "Thanks for your order.",
  sourceId: "OrderingDcbEventLog:OrderPlaced",
  origin: Default,
  holdSeconds: 600,
})

let waiting = () =>
  start
  ->Flow.NotificationPreferences.givenEvents([
    RecipientAnnounced({recipientId: "c1", email: Value("ada@example.com")}),
  ])
  ->Flow.NotificationPreferences.whenCommand(~at=at("00"), request(~reference="confirm:o1"))

describe("A held notification — wait → release or drop", () => {
  test("one nobody looked at is sent when its time is up", () =>
    waiting()
    ->Flow.HeldNotificationRelease.whenReacts(~at=at("10"))
    ->Flow.HeldNotificationRelease.thenIssuesCommand(
      ReleaseHeldNotification({
        recipientId: "c1",
        reference: "confirm:o1",
        subjectType: "Order",
        subjectRef: "o1",
        subject: "Your order o1 is confirmed",
        body: "Thanks for your order.",
        origin: Default,
      }),
    )
    ->Flow.NotificationPreferences.whenIssued(~at=at("10"))
    ->Flow.NotificationPreferences.thenEvents([
      NotificationCameDue({recipientId: "c1", reference: "confirm:o1"}),
      NotificationRequested({
        recipientId: "c1",
        category: OrderConfirmation,
        reference: "confirm:o1",
        deliveryRef: "confirm:o1:Email",
        channel: Email,
        address: Value("ada@example.com"),
        subjectType: "Order",
        subjectRef: "o1",
        subject: "Your order o1 is confirmed",
        body: Value("Thanks for your order."),
        origin: Default,
      }),
      NotificationRequested({
        recipientId: "c1",
        category: OrderConfirmation,
        reference: "confirm:o1",
        deliveryRef: "confirm:o1:Inbox",
        channel: Inbox,
        address: Value(""),
        subjectType: "Order",
        subjectRef: "o1",
        subject: "Your order o1 is confirmed",
        body: Value("Thanks for your order."),
        origin: Default,
      }),
    ])
    // Released once: the next sweep asks for nothing.
    ->Flow.HeldNotificationRelease.whenReacts(~at=at("11"))
    ->Flow.HeldNotificationRelease.thenIssuesNoCommand
  )

  test("one the recipient saw first is not sent", () =>
    waiting()
    ->Flow.NotificationPreferences.whenCommand(
      ~at=at("05"),
      MarkSubjectSeen({recipientId: "c1", subjectType: "Order", subjectRef: "o1"}),
    )
    ->Flow.HeldNotificationRelease.whenReacts(~at=at("10"))
    ->Flow.HeldNotificationRelease.thenIssuesNoCommand
  )
})
