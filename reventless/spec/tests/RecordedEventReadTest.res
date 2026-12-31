open JestGlobals

// A recorded event is read by its shape: a rule tightened on one of its fields
// after it was written still lets it be read, while a command is refused.

// The rule as it is now: an order line has at least one item. The event below
// was recorded when zero was allowed.
@schema
type event =
  | LineAdded({orderId: string, quantity: @s.matches(Count.atLeast(1)) int})
  | Closed

let recorded = `{"TAG":"LineAdded","orderId":"o-1","quantity":0}`->JSON.parseOrThrow

let refuses = (read: unit => 'a): bool =>
  switch read() {
  | _ => false
  | exception _ => true
  }

describe("a rule tightened on a field of a recorded event", () => {
  testSync("still refuses the value where it enters", () =>
    expect(refuses(() => recorded->Message.decode(eventSchema)))->toBe(true)
  )

  testSync("leaves the recorded event readable", () =>
    expect(recorded->Message.decodeEventDetails(eventSchema))->toEqual(
      LineAdded({orderId: "o-1", quantity: 0}),
    )
  )

  testSync("leaves it readable in its envelope", () => {
    let envelope = Message.composeEventJson'(
      "o-1",
      {service: "orders", time: "2026-01-01T00:00:00Z", msgId: "m-1", correlationId: "m-1"},
      recorded,
    )
    let read = refuses(
      () =>
        envelope->Message.decodeEvent'(
          S.string,
          eventSchema,
          ~versions=EventVersions.none,
          ~source=EventVersions.Slices,
        ),
    )
    expect(read)->toBe(false)
  })

  testSync("leaves it readable from the event log", () => {
    let decoder = DcbDecode.makeDecoder(eventSchema, ~versions=EventVersions.none)
    let data = dict{"orderId": JSON.String("o-1"), "quantity": JSON.Number(0.0)}
    expect(
      decoder.decode(~eventType="LineAdded", ~data, ~version=None, ~source=EventVersions.Slices),
    )->toEqual(Some(LineAdded({orderId: "o-1", quantity: 0})))
  })

  testSync("still checks the event's shape", () => {
    let wrongShape = `{"TAG":"LineAdded","orderId":"o-1","quantity":"none"}`->JSON.parseOrThrow
    expect(refuses(() => wrongShape->Message.decodeEventDetails(eventSchema)))->toBe(true)
  })

  testSync("applies the rule again once the reading is over, even after a failed one", () => {
    let _ = refuses(
      () => Semantic.readingRecorded(() => JsError.throwWithMessage("the read failed")),
    )
    expect(Semantic.isReadingRecorded())->toBe(false)
    expect(refuses(() => recorded->Message.decode(eventSchema)))->toBe(true)
  })
})
