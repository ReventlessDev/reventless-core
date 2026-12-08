// An id an event holds only in a list names several things, so it is never the
// partition. A shipment's dispatch lists lines of several orders: inferring
// `orderId` from them clashed with the tag check (the nested id is no tag), and
// the `@partitionTag shipmentId` that check advised was refused as a contradiction.

open JestGlobals

let unk = s => s->S.castToUnknown

module ShipmentId = Id.Make({
  let key = "shipmentId"
})
module OrderId = Id.Make({
  let key = "orderId"
})

let shipment = ShipmentId.schema->DcbTag.mark

module Line = {
  @schema
  type t = {orderId: OrderId.t, quantity: int}
}

module Plan = {
  @schema
  type command = PlanShipment({shipmentId: @s.matches(shipment) ShipmentId.t})

  @schema
  type consumedEvent = ShipmentPlanned({shipmentId: @s.matches(shipment) ShipmentId.t})

  @schema
  type event = ShipmentPlanned({shipmentId: @s.matches(shipment) ShipmentId.t})
}

module Dispatch = {
  @schema
  type command =
    DispatchShipment({shipmentId: @s.matches(shipment) ShipmentId.t, lines: array<Line.t>})

  @schema
  type consumedEvent = ShipmentPlanned({shipmentId: @s.matches(shipment) ShipmentId.t})

  @schema
  type event =
    ShipmentDispatched({shipmentId: @s.matches(shipment) ShipmentId.t, lines: array<Line.t>})
}

let slices: array<DcbTag.sliceSchemas> = [
  {
    name: "PlanShipment",
    commandSchema: Plan.commandSchema->unk,
    consumedEventSchema: Plan.consumedEventSchema->unk,
    eventSchema: Plan.eventSchema->unk,
  },
  {
    name: "DispatchShipment",
    commandSchema: Dispatch.commandSchema->unk,
    consumedEventSchema: Dispatch.consumedEventSchema->unk,
    eventSchema: Dispatch.eventSchema->unk,
  },
]

let shapes = slices->Array.map(DcbTag.sliceShape)
let dispatch = shapes->Array.find(s => s.sliceName == "DispatchShipment")->Option.getUnsafe

describe("an id held only in a list of records", () => {
  testSync("is still a key the event carries", () =>
    expect(DcbScopeInference.producedKeys(dispatch))->toEqual(["orderId", "shipmentId"])
  )

  testSync("is no key the slice could be partitioned by", () =>
    expect(DcbScopeInference.sharedProducedKeys(dispatch))->toEqual(["shipmentId"])
  )

  testSync("leaves the slice partitioned by the id it carries once", () =>
    expect(
      DcbScopeInference.resolvePartitions(shapes).partitionBySlice->Dict.get("DispatchShipment"),
    )->toEqual(Some("shipmentId"))
  )

  testSync("lets the boundary's events be filed by the tag they carry", () =>
    expect(
      switch DcbTag.deriveBoundaryPartition(slices).partitionTag {
      | ByEventType(byEventType) => byEventType->Dict.get("ShipmentDispatched")
      | _ => None
      },
    )->toEqual(Some("shipmentId"))
  )

  testSync("makes a @partitionTag on the id carried once redundant, not a contradiction", () => {
    let hinted =
      shapes->Array.map(
        s => s.sliceName == "DispatchShipment" ? {...s, partitionHint: Some("shipmentId")} : s,
      )
    let issues = DcbValidation.validatePartitionHintsVsInference(~shapes=hinted)
    expect((issues.contradictions->Array.length, issues.redundancies->Array.length))->toEqual((
      0,
      1,
    ))
  })
})
