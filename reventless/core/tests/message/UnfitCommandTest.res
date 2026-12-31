// A command is decoded strictly, and the refusal says whether its shape or a value
// type's rule refused it. The framework's own commands still heal.

open JestGlobals

@schema
type command = Order({orderId: string, quantity: @s.matches(Reventless.Count.atLeast(1)) int})

let envelope = command =>
  `{"id":"o-1","meta":{"service":"orders","time":"t","msgId":"m-1","correlationId":"m-1"},"command":${command}}`->JSON.parseOrThrow

let refusal = json =>
  switch json->Message.decodeCommand'(S.string, commandSchema) {
  | _ => None
  | exception Message.UnfitCommand({byRule}) => Some(byRule)
  }

describe("a command that does not fit", () => {
  testSync("is refused for its shape when a field is missing", () =>
    expect(refusal(envelope(`{"TAG":"Order","orderId":"o-1"}`)))->toEqual(Some(false))
  )

  testSync("is refused by a rule when only a value breaks one", () =>
    expect(refusal(envelope(`{"TAG":"Order","orderId":"o-1","quantity":0}`)))->toEqual(Some(true))
  )

  testSync("is refused when its envelope has no command", () =>
    expect(
      refusal(
        `{"id":"o-1","meta":{"service":"orders","time":"t","msgId":"m-1","correlationId":"m-1"}}`->JSON.parseOrThrow,
      ),
    )->toEqual(Some(false))
  )
})

describe("the plugin registry's commands", () => {
  testSync("are healed on read, as its events are", () =>
    expect(
      PluginDecision.moduleUrl != "" && Reventless.Message.healsOnRead(PluginSpec.commandSchema),
    )->toBe(true)
  )
})
