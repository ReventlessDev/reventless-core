// An order that is placed and then ships is TWO notifications, and the reference
// key is the only thing keeping them apart — it is this view's row key, the
// intake relay's TODO id, and how that TODO row is resolved, all at once.
//
// Driven by the relay's own rule table rather than by string literals: a change
// that made the reference the bare order id would collapse both notifications
// onto one row and let the second outcome overwrite the first, with no error
// anywhere. That is the failure these two scenarios exist to make loud.

@@reventless.gwt

open Ordering_Examples

module Rule = TraitNotification.Notification_Rule

// A rule id that no longer exists yields a reference matching neither expected
// key, so the literals below fail rather than the lookup passing quietly.
let referenceOf = ruleId =>
  NotificationIntake_Automation.defaultRules
  ->Rule.byId(ruleId)
  ->Option.mapOr("no such rule", rule => Rule.reference(rule, ~subject="o1"))

let confirm = referenceOf("confirm")
let ship = referenceOf("ship")

let confirmEmail = `${confirm}:Email`
let shipEmail = `${ship}:Email`

let row = (category, reference, outcome, detail, settledAt): state => {
  reference,
  recipientId: "c1",
  category,
  outcome,
  channel: "Email",
  subjectType: "Order",
  subjectRef: "o1",
  origin: "Default",
  detail,
  decidedAt: "1970-01-01T00:00:00Z",
  ?settledAt,
}

describe("NotificationDeliveries StateViewSliceStream", () => {
  // The expected keys are written out rather than taken from the relay, and that
  // is the whole point: a dict keyed by the derived values would collapse to one
  // entry exactly when the relay does, and the scenario would keep passing while
  // a notification went missing. Spelling them out also pins the format, which
  // is load-bearing in three places — this row key, the relay's TODO id, and how
  // that TODO row is resolved.
  // scenario-id: 3cc93af9-eecb-4b91-a669-bd0d2824b2cd
  test("placing and then shipping one order leaves two rows", () =>
    givenEvents([])
    ->whenEvents([
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.OrderConfirmation,
        reference: confirm,
        deliveryRef: confirmEmail,
        channel: NotificationPreferences.Email,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.ShippingUpdate,
        reference: ship,
        deliveryRef: shipEmail,
        channel: NotificationPreferences.Email,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
    ])
    ->thenAllStates(
      Dict.fromArray([
        (
          "confirm:o1:Email",
          [row(NotificationPreferences.OrderConfirmation, confirm, Requested, "", None)],
        ),
        ("ship:o1:Email", [row(NotificationPreferences.ShippingUpdate, ship, Requested, "", None)]),
      ]),
    )
  )

  // The half that fails silently. One outcome must close one row: if the two
  // notifications shared a key, delivering the confirmation would also settle the
  // shipping update, and the shop would report a message it never sent.
  // scenario-id: d4fe96b7-929d-4515-a622-8242be3c1f91
  test("settling the confirmation leaves the shipping update still open", () =>
    givenEvents([
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.OrderConfirmation,
        reference: confirm,
        deliveryRef: confirmEmail,
        channel: NotificationPreferences.Email,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.ShippingUpdate,
        reference: ship,
        deliveryRef: shipEmail,
        channel: NotificationPreferences.Email,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
    ])
    ->whenEvent(
      NotificationDelivered({
        recipientId: customerRef,
        deliveryRef: confirmEmail,
        providerRef: "provider-1",
      }),
    )
    ->thenAllStates(
      Dict.fromArray([
        (
          confirmEmail,
          [
            row(
              NotificationPreferences.OrderConfirmation,
              confirm,
              Delivered,
              "provider-1",
              Some("1970-01-01T00:00:00Z"),
            ),
          ],
        ),
        (shipEmail, [row(NotificationPreferences.ShippingUpdate, ship, Requested, "", None)]),
      ]),
    )
  )

  // One request on email and on the inbox is two facts, and only the email is a
  // delivery.
  test("a notice also kept in the shop leaves the email's row alone", () =>
    givenEvents([
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.OrderConfirmation,
        reference: confirm,
        deliveryRef: confirmEmail,
        channel: NotificationPreferences.Email,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
    ])
    ->whenEvent(
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.OrderConfirmation,
        reference: confirm,
        deliveryRef: `${confirm}:Inbox`,
        channel: NotificationPreferences.Inbox,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
    )
    ->thenAllStates(
      Dict.fromArray([
        (
          confirmEmail,
          [row(NotificationPreferences.OrderConfirmation, confirm, Requested, "", None)],
        ),
      ]),
    )
  )

  // Keyed by the request they would share a row, and the phone that failed would be
  // hidden behind the one that rang.
  test("two devices settle on rows of their own", () => {
    let toDevice = deliveryRef => NotificationRequested({
      recipientId: customerRef,
      category: NotificationPreferences.OrderConfirmation,
      reference: confirm,
      deliveryRef,
      channel: NotificationPreferences.Push,
      subjectType: orderSubject,
      subjectRef: orderRef,
      origin: NotificationPreferences.Default,
    })
    let settled = Some("1970-01-01T00:00:00Z")
    let pushed = (outcome, detail) => {
      ...row(NotificationPreferences.OrderConfirmation, confirm, outcome, detail, settled),
      channel: "Push",
    }
    givenEvents([toDevice("confirm:o1:Push:1"), toDevice("confirm:o1:Push:2")])
    ->whenEvents([
      NotificationDelivered({
        recipientId: customerRef,
        deliveryRef: "confirm:o1:Push:1",
        providerRef: "fcm-1",
      }),
      NotificationFailed({
        recipientId: customerRef,
        deliveryRef: "confirm:o1:Push:2",
        reason: "unregistered",
      }),
    ])
    ->thenAllStates(
      Dict.fromArray([
        ("confirm:o1:Push:1", [pushed(Delivered, "fcm-1")]),
        ("confirm:o1:Push:2", [pushed(Failed, "unregistered")]),
      ]),
    )
  })

  let heldBack = NotificationHeld({
    recipientId: customerRef,
    category: NotificationPreferences.OrderConfirmation,
    reference: confirm,
    subjectType: orderSubject,
    subjectRef: orderRef,
    origin: NotificationPreferences.Default,
  })

  test("a notification that waits is open, and settles when the order is seen first", () =>
    givenEvents([heldBack])
    ->whenEvents([NotificationDropped({recipientId: customerRef, reference: confirm})])
    ->thenAllStates(
      Dict.fromArray([
        (
          confirm,
          [
            {
              ...row(
                NotificationPreferences.OrderConfirmation,
                confirm,
                Dropped,
                "the recipient saw it before it was sent",
                Some("1970-01-01T00:00:00Z"),
              ),
              channel: "",
            },
          ],
        ),
      ]),
    )
  )

  // The message it became has a row of its own; two would say it was sent twice.
  test("one that comes due leaves the row to the message it became", () =>
    givenEvents([heldBack])
    ->whenEvents([
      NotificationCameDue({recipientId: customerRef, reference: confirm}),
      NotificationRequested({
        recipientId: customerRef,
        category: NotificationPreferences.OrderConfirmation,
        reference: confirm,
        deliveryRef: "confirm:o1:Email",
        channel: NotificationPreferences.Email,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
    ])
    ->thenAllStates(
      Dict.fromArray([
        (confirm, []),
        (
          "confirm:o1:Email",
          [
            {
              ...row(NotificationPreferences.OrderConfirmation, confirm, Requested, "", None),
              channel: "Email",
            },
          ],
        ),
      ]),
    )
  )

  test("one that joined another names the one that waits", () =>
    givenEvents([])
    ->whenEvents([
      NotificationJoined({
        recipientId: customerRef,
        category: NotificationPreferences.ShippingUpdate,
        reference: "ship:o1",
        joinedTo: confirm,
        subjectType: orderSubject,
        subjectRef: orderRef,
        origin: NotificationPreferences.Default,
      }),
    ])
    ->thenAllStates(
      Dict.fromArray([
        (
          "ship:o1",
          [
            {
              ...row(
                NotificationPreferences.ShippingUpdate,
                "ship:o1",
                Joined,
                confirm,
                Some("1970-01-01T00:00:00Z"),
              ),
              channel: "",
            },
          ],
        ),
      ]),
    )
  )
})
