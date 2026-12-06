// Everything a charger sends, through one signed door: its body says which
// message it is, and each message becomes the command of its own decision.
@@reventless.spec

@schema
type externalInput =
  | Joined({chargerId: ChargerId.t, name: string, maxPowerKw: float})
  | Reading({
      readingId: string,
      chargerId: string,
      sessionId: string,
      energyWh: float,
      powerW: float,
      at: string,
    })

@schema
type command =
  | RegisterCharger({chargerId: ChargerId.t, name: string, maxPowerKw: float})
  | RecordReading({
      readingId: string,
      chargerId: string,
      sessionId: string,
      energyWh: float,
      powerW: float,
      at: string,
    })

// The first of the decisions its commands go to; each command is published as
// the slice's that declares it.
let targetName = "RegisterCharger"
let externalSystem = Some("Chargers")
let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []

let endpoint = Some({
  Reventless.InboundTranslationSlice.path: "charger",
  auth: SignedBody({
    header: "X-Signature-256",
    prefix: "sha256=",
    timestampHeader: "X-Signature-Timestamp",
    secret: "chargers",
  }),
})
