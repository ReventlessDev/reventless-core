open JestGlobals

// The log transport's record of a message carries the message as fields beside its
// text, so a reader lists what a platform sent from the log feed without parsing it.

let records: ref<array<Logger.record>> = ref([])

let capture = async f => {
  records := []
  Logger.setLevel(~comp=Messaging_Log_Backend.comp, Some(Logger.Debug))
  let remove = Logger.addSink(r =>
    if r.comp == Some(Messaging_Log_Backend.comp) {
      records := records.contents->Array.concat([r])
    }
  )
  let result = await f()
  remove()
  Logger.setLevel(~comp=Messaging_Log_Backend.comp, None)
  (result, records.contents)
}

let message: Reventless.Messaging.message = {
  subject: "Your order",
  body: "It is on its way.",
  causedBy: {correlationId: "cmd-1", msgId: "evt-2"},
}

let email = Reventless.Email.fromString("ada@example.test")->Result.getOrThrow

describe("Messaging_Log_Backend's record", () => {
  testPromise(
    "an accepted message: its number, channel, recipient, subject and command",
    async () => {
      let (result, lines) = await capture(
        () =>
          Messaging_Log_Backend.send(
            ~sender="Shop <shop@example.test>",
            ~recipient=ToEmail(email),
            ~message,
          ),
      )
      let number = Messaging_Log_Backend.sent.contents
      expect(result)->toEqual(Ok({Reventless.Messaging.ref: `log:${number->Int.toString}`}))
      expect(lines->Array.length)->toBe(1)
      let line = lines->Array.getUnsafe(0)
      expect(line.level)->toEqual(Logger.Info)
      expect(line.detail)->toEqual(
        Some(
          JSON.parseOrThrow(
            `{"kind":"message","outcome":"logged","number":${number->Int.toString},"ref":"log:${number->Int.toString}","channel":"Email","recipient":"ada@example.test","subject":"Your order","command":"cmd-1","causedBy":"evt-2"}`,
          ),
        ),
      )
      expect(line.annotations)->toEqual(
        Dict.fromArray([("correlationId", "cmd-1"), ("causationId", "evt-2")]),
      )
      expect(line.message->String.includes("It is on its way."))->toBe(true)
    },
  )

  testPromise("a refused channel: no number, the outcome refused", async () => {
    let phone = Reventless.Phone.fromString("+4915112345678")->Result.getOrThrow
    let (result, lines) = await capture(
      () =>
        Messaging_Log_Backend.send(
          ~sender="Shop <shop@example.test>",
          ~recipient=ToSms(phone),
          ~message={body: "Hello"},
        ),
    )
    expect(result)->toEqual(Error(Reventless.Messaging.UnsupportedChannel(Sms)))
    let line = lines->Array.getUnsafe(0)
    expect(line.level)->toEqual(Logger.Warn)
    expect(line.detail)->toEqual(
      Some(
        JSON.parseOrThrow(`{"kind":"message","outcome":"refused","channel":"Sms","recipient":"+4915112345678"}`),
      ),
    )
    expect(line.annotations)->toEqual(Dict.make())
  })

  testPromise("the cause a provider is given travels with each message it sends", async () => {
    let provider =
      Messaging_Log_Backend.provider(
        ~sender="Shop <shop@example.test>",
      )->Reventless.Messaging.withCause(~cause={correlationId: "cmd-9", msgId: "evt-9"})
    let (_, lines) = await capture(
      () => provider.send(~recipient=ToEmail(email), ~message={body: "Hi"}),
    )
    expect((lines->Array.getUnsafe(0)).annotations->Dict.get("correlationId"))->toEqual(
      Some("cmd-9"),
    )
  })
})
