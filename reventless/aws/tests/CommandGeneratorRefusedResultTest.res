// A command a value type refuses, on AppSync: a Lambda error carries only a
// message and a type, so the shell answers with a result the resolver's
// response makes the field error of, its field and rule in `errorInfo`.

open JestGlobals

@schema
type command =
  SetContact({itemId: @s.matches(Reventless.DcbTag.string) string, phone: Reventless.Phone.t})

let generate = CommandGeneratorEntryPoint_Ops.makeCommandGenerator(
  ~publishJsons=async _ => (),
  ~publishJsonsAndWait=None,
  ~serviceName="ContactSlice",
  ~commandSchema=commandSchema->S.castToUnknown,
  ~componentKind=ReventlessCore.CommandGenerator_Callback.StateChangeSlice,
  ~stripIdFromParams=false,
)

let contact = (~phone): ReventlessCore.CommandGenerator.payload =>
  Obj.magic({
    "command": "SetContact",
    "arguments": {"itemId": "item-1", "phone": phone},
    "meta": {"ip": ["127.0.0.1"], "user": "test-user", "info": ""},
  })

let failureOf = async payload =>
  switch await generate(payload)->Effect.runPromise {
  | _ => None
  | exception e => Some(e)
  }

let refusedOf = (result: option<dict<JSON.t>>) =>
  result
  ->Option.flatMap(d => d->Dict.get(CommandGeneratorEntryPoint_Ops.refusedResultKey))
  ->Option.flatMap(JSON.Decode.object)
  ->Option.map(r =>
    ["type", "field", "rule"]->Array.map(k =>
      r->Dict.get(k)->Option.flatMap(JSON.Decode.string)->Option.getOr("")
    )
  )

describe("a refused command on AppSync", () => {
  testPromise("is a result with the field, the rule and BAD_USER_INPUT", async () => {
    let failure = await failureOf(contact(~phone="030 123456"))
    expect(
      failure->Option.flatMap(CommandGeneratorEntryPoint_Ops.refusedResult)->refusedOf,
    )->toEqual(Some(["BAD_USER_INPUT", "phone", "phone"]))
  })

  testPromise("its message says the field and why", async () => {
    let failure = await failureOf(contact(~phone="030 123456"))
    let message =
      failure
      ->Option.flatMap(CommandGeneratorEntryPoint_Ops.refusedResult)
      ->Option.flatMap(d => d->Dict.get(CommandGeneratorEntryPoint_Ops.refusedResultKey))
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(r => r->Dict.get("message"))
      ->Option.flatMap(JSON.Decode.string)
    expect(message->Option.mapOr(false, m => m->String.includes("phone: ")))->toBe(true)
  })

  testSync("any other failure is thrown as before", () => {
    let plain = try JsError.throwWithMessage("boom") catch {
    | e => CommandGeneratorEntryPoint_Ops.refusedResult(e)
    }
    let fault = try ReventlessCore.Plugin_ResolverError.throwCallerFault("bad input") catch {
    | e => CommandGeneratorEntryPoint_Ops.refusedResult(e)
    }
    expect((plain, fault))->toEqual((None, None))
  })

  testSync("the key is the one the resolvers' response reads", () =>
    expect(CommandGeneratorEntryPoint_Ops.refusedResultKey)->toBe(
      PulumiAws.AppSync.Resolver.Functions.refusedResultKey,
    )
  )
})
