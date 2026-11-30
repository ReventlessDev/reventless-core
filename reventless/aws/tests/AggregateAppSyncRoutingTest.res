// Two aggregates in one Lambda with a command of the same name: on AppSync the
// mutation field says which aggregate the command is for, so the other one's
// value types never answer it.

open JestGlobals

// A desk's booking takes a phone number; a room's takes any text.
@schema
type deskCommand = Book({phone: Reventless.Phone.t})

@schema
type roomCommand = Book({phone: string})

let sentBy: array<string> = []

let generatorOf = (~name, ~commandSchema) =>
  CommandGeneratorEntryPoint_Ops.makeCommandGenerator(
    ~publishJsons=async _ => sentBy->Array.push(name),
    ~publishJsonsAndWait=None,
    ~serviceName=name,
    ~commandSchema,
    ~componentKind=ReventlessCore.CommandGenerator_Callback.Aggregate,
    ~stripIdFromParams=true,
  )

type registered = {
  handler: (
    ReventlessCore.CommandGenerator.payload,
    unit,
  ) => Effect.t<ReventlessCore.CommandTopic.commandOutcome, unit, unit>,
  comp: string,
}

let registeredOf = (~name, ~commandSchema) => {
  let generate = generatorOf(~name, ~commandSchema)
  {handler: (payload, ()) => generate(payload), comp: `AggregateRuntime(${name})`}
}

// The desk is registered first: before routing by the field, it was the one
// tried first and its refusal was the answer for the room's command too.
let handlers = dict{
  "Desk": registeredOf(~name="Desk", ~commandSchema=deskCommandSchema->S.castToUnknown),
  "Room": registeredOf(~name="Room", ~commandSchema=roomCommandSchema->S.castToUnknown),
}

let dispatch: (dict<registered>, JSON.t) => promise<JSON.t> = %raw(`
  async (handlers, event) => {
    const { dispatchAppSyncCommand } = await import(
      "@reventlessdev/reventless-aws/src/adapter/Runtime/AggregateEntryPoint.mjs"
    );
    return dispatchAppSyncCommand(handlers, event, undefined);
  }
`)

let booking = (~field): JSON.t =>
  Obj.magic({
    "command": "Book",
    "arguments": {"id": "b-1", "phone": "030 123456"},
    "meta": {"ip": ["127.0.0.1"], "user": "test-user", "info": `Mutation.${field}`},
  })

let refusedRule = (result: JSON.t) =>
  result
  ->JSON.Decode.object
  ->Option.flatMap(d => d->Dict.get(CommandGeneratorEntryPoint_Ops.refusedResultKey))
  ->Option.flatMap(JSON.Decode.object)
  ->Option.flatMap(r => r->Dict.get("rule"))
  ->Option.flatMap(JSON.Decode.string)

describe("an AppSync command two aggregates share the name of", () => {
  beforeEach(() => sentBy->Array.splice(~start=0, ~remove=sentBy->Array.length, ~insert=[]))

  testPromise("runs on the aggregate its field names, past the other's refusal", async () => {
    let result = await dispatch(handlers, booking(~field="Bookings_Room_Book"))
    expect((refusedRule(result), sentBy))->toEqual((None, ["Room"]))
  })

  testPromise("is refused by the aggregate its field names", async () => {
    let result = await dispatch(handlers, booking(~field="Bookings_Desk_Book"))
    expect((refusedRule(result), sentBy))->toEqual((Some("phone"), []))
  })

  testSync("is matched to the longest aggregate name that ends the field", () =>
    expect(
      CommandGeneratorEntryPoint_Ops.aggregateOfField(
        ~aggregates=["Line", "Order_Line", "Desk"],
        ~field=Some("Shop_Order_Line_Book"),
        ~command="Book",
      ),
    )->toEqual(Some("Order_Line"))
  )

  testSync("names no aggregate without a field that ends in one", () =>
    expect((
      CommandGeneratorEntryPoint_Ops.aggregateOfField(
        ~aggregates=["Desk"],
        ~field=None,
        ~command="Book",
      ),
      CommandGeneratorEntryPoint_Ops.aggregateOfField(
        ~aggregates=["Desk"],
        ~field=Some("Bookings_Room_Book"),
        ~command="Book",
      ),
    ))->toEqual((None, None))
  )
})
