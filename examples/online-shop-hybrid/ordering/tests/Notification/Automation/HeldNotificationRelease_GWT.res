// A notification that waits is released when its time is up, once, and not at all
// when the wait ended before that.

@@reventless.gwt

include Mapping(FromOrderingDcb)

open OrderingDcbSource

let recorded = Date.fromString("2026-10-16T18:00:00Z")->Date.getTime
let minutes = n => recorded +. n *. 60. *. 1000.

let held = (
  ~recipientId="c1",
  ~reference="confirm:o1",
  ~holdSeconds=600,
  ~origin=NotificationPreferences.Default,
) => NotificationHeld({
  recipientId,
  reference,
  subjectType: "Order",
  subjectRef: "o1",
  subject: "Your order o1 is confirmed",
  body: Value("Thanks for your order."),
  origin,
  holdSeconds,
})

let release = (
  ~recipientId="c1",
  ~reference="confirm:o1",
  ~origin=NotificationPreferences.Default,
) => (
  recipientId,
  HeldNotificationRelease.ReleaseHeldNotification({
    recipientId,
    reference,
    subjectType: "Order",
    subjectRef: "o1",
    subject: "Your order o1 is confirmed",
    body: "Thanks for your order.",
    origin,
  }),
)

describe("HeldNotificationRelease AutomationSlice", () => {
  test("it waits while its time is not up", () =>
    givenEventsAt([(held(), recorded)])->whenTick(~at=minutes(9.))->thenCommands([])
  )

  test("the tick at its time releases it, with the wording it was held with", () =>
    givenEventsAt([(held(), recorded)])->whenTick(~at=minutes(10.))->thenCommands([release()])
  )

  test("one that was seen first is not released", () =>
    givenEventsAt([
      (held(), recorded),
      (NotificationDropped({recipientId: "c1", reference: "confirm:o1"}), minutes(5.)),
    ])
    ->whenTick(~at=minutes(10.))
    ->thenCommands([])
  )

  test("coming due finishes it", () =>
    givenEventsAt([(held(), recorded)])
    ->whenTick(~at=minutes(10.))
    ->andThenEvents([NotificationCameDue({recipientId: "c1", reference: "confirm:o1"})])
    ->thenScenarioTodos([])
  )

  test("two recipients told about one thing wait each on their own", () =>
    givenEventsAt([
      (held(), recorded),
      (held(~recipientId="c2"), recorded),
      (NotificationDropped({recipientId: "c1", reference: "confirm:o1"}), minutes(5.)),
    ])
    ->whenTick(~at=minutes(10.))
    ->thenCommands([release(~recipientId="c2")])
  )

  test("each waits as long as its own rule says", () =>
    givenEventsAt([(held(), recorded), (held(~reference="ship:o1", ~holdSeconds=3600), recorded)])
    ->whenTick(~at=minutes(10.))
    ->thenCommands([release()])
  )

  test("the release says which configured rule asked", () => {
    let origin = NotificationPreferences.Configured({ruleId: "vip", ruleVersion: "2"})
    givenEventsAt([(held(~origin), recorded)])
    ->whenTick(~at=minutes(10.))
    ->thenCommands([release(~origin)])
  })

  test("a recipient erased while it waited is not written to", () =>
    givenEventsAt([
      (
        NotificationHeld({
          recipientId: "c1",
          reference: "confirm:o1",
          subjectType: "Order",
          subjectRef: "o1",
          subject: "Your order o1 is confirmed",
          body: Erased,
          origin: Default,
          holdSeconds: 600,
        }),
        recorded,
      ),
    ])
    ->whenTick(~at=minutes(10.))
    ->thenCommands([])
  )
})
