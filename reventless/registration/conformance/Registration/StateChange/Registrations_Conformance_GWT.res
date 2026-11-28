// The ledger's rules that hold for any admission table. An app runs them against its own:
// `include ReventlessRegistration.Registrations_Conformance_GWT.Make(Admission)`.

module Make = (App: Reventless.Admission.Declaration) => {
  module Ledger = Registrations
  module AppLedger = Registrations_Decision.Make(App)
  open Ledger
  include ReventlessGwt.Decision_GWT.Make(Ledger, AppLedger)

  let emailId = ContactAddressId.makeFromString("fp:contactAddress:alice@example.com")
  let personal = Reventless.Pii.Value(Reventless.Email.unsafe("alice@example.com"))
  let roles = App.table->Reventless.Admission.selfService->Array.map(r => (r :> string))
  let secretHash = "hash-of-the-secret"
  let requestedAt = "2026-10-24T09:00:00.000Z"
  let issuedAt = "2026-10-24T09:00:05.000Z"
  let soonAfter = "2026-10-24T09:10:00.000Z"

  let challenged: array<consumedEvent> = [
    RegistrationRequested({emailId, email: personal, roles, requestedAt}),
    RegistrationChallengeIssued({emailId, proofHash: secretHash, issuedAt}),
  ]

  describe("Registrations StateChangeSlice", () => {
    // scenario-id: 055e3684-db0f-40f0-9e4a-fdba6cddb70c
    test("a wrong proof is counted, not settled", () =>
      givenEvents(challenged)
      ->whenCmd(
        SubmitRegistrationProof({emailId, proofHash: "hash-of-a-guess", presentedAt: soonAfter}),
      )
      ->thenEvent(RegistrationProofRefused({emailId, reason: "ProofMismatch"}))
    )
  })
}
