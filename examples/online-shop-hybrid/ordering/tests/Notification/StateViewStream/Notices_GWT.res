@@reventless.gwt

open Ordering_Examples

let kept = (
  ~recipientId=customerRef,
  ~channel=NotificationPreferences.Inbox,
) => NotificationRequested({
  recipientId,
  category: NotificationPreferences.OrderConfirmation,
  reference: confirmReference,
  channel,
  subjectType: orderSubject,
  subjectRef: orderRef,
  subject: confirmationSubject,
  body: Value(confirmationBody),
})

let notice: state = {
  recipientId: customerRef,
  reference: confirmReference,
  category: NotificationPreferences.OrderConfirmation,
  reading: Unread,
  subject: confirmationSubject,
  body: confirmationBody,
  subjectType: orderSubject,
  subjectRef: orderRef,
  noticedAt: "1970-01-01T00:00:00Z",
}

let readNotice: state = {...notice, reading: Read, readAt: "1970-01-01T00:00:00Z"}

describe("Notices StateViewSliceStream", () => {
  test("a notice on the inbox is kept unread", () =>
    givenEvents([])
    ->whenEvent(kept())
    ->thenAllStates(Dict.fromArray([("c1:confirm:o1", [notice])]))
  )

  test("a notice sent by email is not kept", () =>
    givenEvents([])->whenEvent(kept(~channel=Email))->thenAllStates(Dict.make())
  )

  test("a notice the recipient has read says so", () =>
    givenEvents([kept()])
    ->whenEvent(NotificationRead({recipientId: customerRef, reference: confirmReference}))
    ->thenAllStates(Dict.fromArray([("c1:confirm:o1", [readNotice])]))
  )

  test("a request that arrives twice leaves a read notice read", () =>
    givenEvents([kept(), NotificationRead({recipientId: customerRef, reference: confirmReference})])
    ->whenEvent(kept())
    ->thenAllStates(Dict.fromArray([("c1:confirm:o1", [readNotice])]))
  )

  // Two people told about one order share its reference.
  test("one recipient reading a notice leaves another's unread", () =>
    givenEvents([kept(), kept(~recipientId="c2")])
    ->whenEvent(NotificationRead({recipientId: "c2", reference: confirmReference}))
    ->thenAllStates(
      Dict.fromArray([
        ("c1:confirm:o1", [notice]),
        ("c2:confirm:o1", [{...readNotice, recipientId: "c2"}]),
      ]),
    )
  )
})
