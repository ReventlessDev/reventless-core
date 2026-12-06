// An inbound translation whose input is a variant: one webhook whose body says
// which case it is, one mutation per case, and each command published as the
// slice's that declares it.

@@warning("-44")

open JestGlobals

let _ = TestRunner.setup()

module Callback = ReventlessCore.InboundTranslationSlice_Callback

// What a charger sends, each message a case with its own fields.
module ChargerSpec = {
  let name = "TakeFromCharger"
  let moduleUrl = "take-from-charger://spec"
  @schema
  type externalInput =
    | StartSession({
        sessionId: string,
        chargerId: string,
        token: @s.matches(Reventless.Sensitive.string) string,
      })
    | EndSession({sessionId: string, meterReading: float})
    | Heartbeat
  @schema
  type command =
    | StartSession({sessionId: @s.matches(Reventless.DcbTag.string) string, chargerId: string})
    | EndSession({sessionId: @s.matches(Reventless.DcbTag.string) string, meterReading: float})
    | RecordHeartbeat({chargerId: @s.matches(Reventless.DcbTag.string) string})
  let targetName = "StartSession"
  let externalSystem = Some("Charger")
  type role = Reventless.Role.name
  let authorizationOf = (_: string): Reventless.Authorization.rule<role> => AllowAuthenticated
  let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []
  let endpoint = Some({Reventless.InboundTranslationSlice.path: "charger", auth: Open})
}

module ChargerCallback = Callback.Make(
  ChargerSpec,
  {
    let translate = async (
      input: ChargerSpec.externalInput,
      ~capabilities as _: Reventless.Capabilities.t,
      ~caller as _: option<Reventless.Identity.t>,
    ) =>
      switch input {
      | StartSession({sessionId, chargerId}) =>
        Ok([(sessionId, ChargerSpec.StartSession({sessionId, chargerId}))])
      | EndSession({sessionId, meterReading}) =>
        Ok([(sessionId, ChargerSpec.EndSession({sessionId, meterReading}))])
      | Heartbeat => Ok([("charger-1", ChargerSpec.RecordHeartbeat({chargerId: "charger-1"}))])
      }
    let moduleUrl = ChargerSpec.moduleUrl
  },
)

@schema type record = {id: string}

let inputSchema = ChargerSpec.externalInputSchema->S.castToUnknown
let doors = Callback.mutationDoors(~plugin="Charging", ~slice="TakeFromCharger", inputSchema)
let door = case =>
  switch doors->Array.find(d => d.case == Some(case)) {
  | Some(d) => d
  | None => JsError.throwWithMessage(`no mutation for ${case}`)
  }

let published: ref<array<Reventless.Message.commandJson>> = ref([])
let publishJsons: ReventlessInfra.CommandTopic.publishJsons = async cmds =>
  published := published.contents->Array.concat(cmds)

let receive = input =>
  ChargerCallback.receive(publishJsons, input, ~capabilities=Reventless.Capabilities.none)

describe("the mutations of an inbound translation", () => {
  testSync("a record input is one mutation, named after the slice", () =>
    expect(
      Callback.mutationDoors(
        ~plugin="Charging",
        ~slice="MeterCharger",
        recordSchema->S.castToUnknown,
      )->Array.map(d => (d.fieldName, d.case)),
    )->toEqual([("Charging_MeterCharger", None)])
  )

  testSync("a variant input is one mutation per case, the slice in its name", () =>
    expect(doors->Array.map(d => (d.fieldName, d.case)))->toEqual([
      ("Charging_TakeFromCharger_StartSession", Some("StartSession")),
      ("Charging_TakeFromCharger_EndSession", Some("EndSession")),
      ("Charging_TakeFromCharger_Heartbeat", Some("Heartbeat")),
    ])
  )

  testSync("a case's mutation takes that case's fields, and not its tag", () =>
    expect(
      ReventlessCore.GraphQL_FragmentGenerator.deriveMutationFieldFromObject(
        ~fieldName="Charging_TakeFromCharger_EndSession",
        ~collectedTypes=[],
        ~seenTypes=Set.make(),
        door("EndSession").schema,
      ),
    )->toEqual(
      Some(
        "  Charging_TakeFromCharger_EndSession(sessionId: ID!, meterReading: Float!): CommandResult!",
      ),
    )
  )

  testSync(
    "the arguments get their case's tag back, and a case that holds nothing is its name",
    () =>
      expect((
        door("EndSession")->Callback.inputOf(
          JSON.parseOrThrow(`{"sessionId":"s-1","meterReading":12.5}`),
        ),
        door("Heartbeat")->Callback.inputOf(JSON.parseOrThrow(`{}`)),
      ))->toEqual((
        JSON.parseOrThrow(`{"TAG":"EndSession","sessionId":"s-1","meterReading":12.5}`),
        JSON.String("Heartbeat"),
      )),
  )
})

describe("a variant input through its doors", () => {
  beforeEach(() => published := [])

  testPromise("the webhook's body says which case it is", async () => {
    let result = await receive(
      JSON.parseOrThrow(`{"TAG":"EndSession","sessionId":"s-1","meterReading":12.5}`),
    )
    expect((
      result->Result.isOk,
      published.contents->Array.map(
        c => (c.id, c.commandJson->Reventless.Message.variantNameOfJson),
      ),
    ))->toEqual((true, [("s-1", "EndSession")]))
  })

  testPromise("a case's mutation reaches the same command", async () => {
    let _ = await receive(
      door("StartSession")->Callback.inputOf(
        JSON.parseOrThrow(`{"sessionId":"s-1","chargerId":"c-1","token":"T"}`),
      ),
    )
    let _ = await receive(door("Heartbeat")->Callback.inputOf(JSON.parseOrThrow(`{}`)))
    expect(
      published.contents->Array.map(c => c.commandJson->Reventless.Message.variantNameOfJson),
    )->toEqual(["StartSession", "RecordHeartbeat"])
  })

  testPromise("a body of no case is refused", async () => {
    let result = await receive(JSON.parseOrThrow(`{"TAG":"Reboot"}`))
    expect((result->Result.isError, published.contents))->toEqual((true, []))
  })

  testPromise("a sensitive field of one case is withheld from the audit row", async () => {
    let result = await receive(
      JSON.parseOrThrow(`{"TAG":"StartSession","sessionId":"s-1","chargerId":"c-1","token":"T"}`),
    )
    let row =
      ChargerCallback.auditLog->Dict.get(result->Callback.requestIdOf)->Option.map(r => r.input)
    expect(row->Option.map(text => text->String.includes(`"token":"[withheld]"`)))->toEqual(
      Some(true),
    )
  })
})

describe("each command is published as its own slice's", () => {
  let sliceOf = command =>
    switch command {
    | "StartSession" => Some("StartSession")
    | "EndSession" => Some("EndSession")
    | _ => None
    }

  testPromise("where a slice declares it; one none declares keeps its service", async () => {
    published := []
    let _ = await receive(
      JSON.parseOrThrow(`{"TAG":"EndSession","sessionId":"s-1","meterReading":1}`),
    )
    let _ = await receive(JSON.parseOrThrow(`"Heartbeat"`))
    expect(
      published.contents->Callback.retargeted(~sliceOf)->Array.map(c => c.meta.service),
    )->toEqual(["EndSession", "StartSession"])
  })
})
