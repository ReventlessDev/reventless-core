@@reventless.gwt

open Ordering_Examples

// Whether the settings screen may offer push follows the devices on file.

let announced = RecipientAnnounced({recipientId: customerRef, email: Value("buyer@example.com")})

let matrix = (~push): state => {
  recipientId: customerRef,
  email: "buyer@example.com",
  subscriptions: NotificationSubscriptions_Projection.defaultMatrix(
    "buyer@example.com",
  )->Array.map(s => s.channel == Push ? {...s, deliverable: push} : s),
}

describe("NotificationSubscriptions StateViewSliceStream", () => {
  test("push is deliverable once a device is on file", () =>
    givenEvents([announced])
    ->whenEvent(DeviceAnnounced({recipientId: customerRef, devices: 1}))
    ->thenAllStates(Dict.fromArray([("c1", [matrix(~push=true)])]))
  )

  test("push stays deliverable while one of two devices is left", () =>
    givenEvents([announced, DeviceAnnounced({recipientId: customerRef, devices: 2})])
    ->whenEvent(DeviceFailed({recipientId: customerRef, devices: 1}))
    ->thenAllStates(Dict.fromArray([("c1", [matrix(~push=true)])]))
  )

  test("push is not deliverable once the last device is withdrawn", () =>
    givenEvents([announced, DeviceAnnounced({recipientId: customerRef, devices: 1})])
    ->whenEvent(DeviceWithdrawn({recipientId: customerRef, devices: 0}))
    ->thenAllStates(Dict.fromArray([("c1", [matrix(~push=false)])]))
  )
})
