// The ledger's rules that hold for any admission table. An app runs them against its own:
// `module Ledger = Registrations_Conformance_GWT.Make(Admission)`.
//
// What it must never do is answer an anonymous caller differently for a closed policy, a taken
// address and a fresh one — every arm here is an event or nothing, never an error — and what it
// must never record is a secret: only its hash.

module Make = (App: Reventless.Admission.Declaration) => {
  module Ledger = Registrations
  module AppLedger = Registrations_Decision.Make(App)
  open Ledger
  include ReventlessGwt.Decision_GWT.Make(Ledger, AppLedger)
  open Registration_Conformance_Examples

  let needing = needs =>
    (name, body) =>
      switch unmet(needs) {
      | None => test(name, body)
      | Some(why) => todo(`${name} (${why})`)
      }

  let selfServiceRoles = selfService(App.table)
  let otherRoles = notSelfService(App.table)
  let aSelfServiceRole = has(selfServiceRoles, ~kind="self-service")
  let anOtherRole = has(otherRoles, ~kind="non-self-service")

  let emailId = alice
  let email = aliceMail
  let role = first(selfServiceRoles)
  let roleName = nameOf(role)
  let other = first(otherRoles)
  let roles = [roleName]
  let requestedAt = "2026-10-24T09:00:00.000Z"
  let issuedAt = "2026-10-24T09:00:05.000Z"
  let soonAfter = "2026-10-24T09:10:00.000Z"
  let halfAMinuteOn = "2026-10-24T09:00:35.000Z"
  let nextDay = "2026-10-25T09:00:06.000Z"
  let nextDayLater = "2026-10-25T09:30:00.000Z"
  let twoHoursOn = "2026-10-25T11:00:07.000Z"
  let windowEnd = "2026-10-24T08:00:00.000Z"

  // Nothing recorded about a self-service role is open, so the ledger's history starts at the
  // request; `opened` is the explicit form, for the window tests.
  let opened: array<consumedEvent> = [RegistrationOpened({role: role})]
  let requested: array<consumedEvent> = [
    RegistrationRequested({emailId, email: personal, roles, requestedAt}),
  ]
  let challenged: array<consumedEvent> =
    requested->Array.concat([
      RegistrationChallengeIssued({emailId, proofHash: secretHash, issuedAt}),
    ])
  let verified: array<consumedEvent> =
    challenged->Array.concat([
      RegistrationProofAccepted({emailId, email: personal, roles, proofHash: secretHash}),
    ])
  let completed: array<consumedEvent> =
    verified->Array.concat([RegistrationCompleted({emailId: emailId})])
  let wrong: consumedEvent = RegistrationProofRefused({emailId, reason: "ProofMismatch"})
  let reissued: array<consumedEvent> =
    challenged->Array.concat([
      RegistrationChallengeReissued({emailId, email: personal, reissuedAt: soonAfter}),
    ])

  let register = (~role=role, ~at=requestedAt, ~initially=?) => Register({
    emailId,
    email,
    role,
    requestedAt: at,
    ?initially,
  })
  let submit = (~hash=secretHash, ~at=soonAfter) => SubmitRegistrationProof({
    emailId,
    proofHash: hash,
    presentedAt: at,
  })

  describe("Registrations StateChangeSlice", () => {
    let test = needing([aSelfServiceRole])

    // 🚨 The policy is read in the same decision as the address, as its own clause, so a
    // policy closed while a registration is being decided fails the append rather than
    // slipping past it.
    // scenario-id: 49225316-1861-49eb-a48c-474b197b557c
    test("a registration is conditioned on the policy as well as the address", () =>
      givenEvents([])
      ->whenCmd(register())
      ->thenAppendsConditionedOn([
        {
          // The address's own history. The policy's two types ride along because a
          // single-slice view cannot prove they never carry the address; they match nothing
          // here.
          eventTypes: [
            "RegistrationOpened",
            "RegistrationClosed",
            "RegistrationRequested",
            "RegistrationExpired",
            "RegistrationInvited",
            "RegistrationChallengeReissued",
            "RegistrationWithdrawn",
            "RegistrationAttemptedOnTakenAddress",
            "RegistrationChallengeIssued",
            "RegistrationProofAccepted",
            "RegistrationProofRefused",
            "RegistrationCompleted",
            "RegistrationReleased",
          ],
          tags: [{key: "contactAddress", value: emailId->ContactAddressId.toString}],
        },
        {
          eventTypes: ["RegistrationOpened", "RegistrationClosed"],
          tags: [{key: "role", value: roleName}],
        },
      ])
    )

    // scenario-id: 2b7f9c1d-4e6a-4b8c-9d0e-1f2a3b4c5d6e
    test("a role nobody knows records nothing", () =>
      givenEvents([])->whenCmd(register(~role=unknownRole(App.table)))->thenNoEvent
    )

    // scenario-id: 358a6a64-4227-4c3c-b2e9-72e666c27184
    test("a self-service role claims the address before anything is recorded", () =>
      givenEvents([])
      ->whenCmd(register())
      ->thenEvent(RegistrationRequested({emailId, email: personal, roles, requestedAt}))
    )

    // scenario-id: 6c1e8a2b-9d3f-4a5e-8b7c-0d1e2f3a4b5c
    test("a closed self-service role records nothing", () =>
      givenEvents([RegistrationClosed({role: role})])->whenCmd(register())->thenNoEvent
    )

    // A window someone forgot to close ends by itself, with no event to close it: the role is
    // then what the deployment starts as.
    // scenario-id: ee7d41c0-5f7d-4ae2-a9e2-5af69a071833
    test("past an open window's end, a deployment that starts closed refuses", () =>
      givenEvents([RegistrationOpened({role, until: windowEnd})])
      ->whenCmd(register(~initially=Reventless.Admission.InitiallyClosed))
      ->thenNoEvent
    )

    // scenario-id: f41365c2-218a-4992-89d5-fb999cad6e40
    test("past an open window's end, a deployment that starts open claims the address", () =>
      givenEvents([RegistrationOpened({role, until: windowEnd})])
      ->whenCmd(register(~initially=Reventless.Admission.InitiallyOpen))
      ->thenEvent(RegistrationRequested({emailId, email: personal, roles, requestedAt}))
    )

    // Nothing recorded is the starting state: a public deployment takes no stranger until an
    // administrator opens the role.
    // scenario-id: a2cc958f-c011-45f9-94fa-ae41129c9536
    test("with nothing recorded, a deployment that starts closed refuses", () =>
      givenEvents([])
      ->whenCmd(register(~initially=Reventless.Admission.InitiallyClosed))
      ->thenNoEvent
    )

    // A request stamped with no starting state was made when every role started open.
    // scenario-id: f9d5918e-e77a-4b1a-9da6-21f2ac15de46
    test("with nothing recorded, a request with no starting state claims the address", () =>
      givenEvents([])
      ->whenCmd(register())
      ->thenEvent(RegistrationRequested({emailId, email: personal, roles, requestedAt}))
    )

    // scenario-id: 8206c898-8733-4858-996c-2e253f63ea3a
    test("within an open window's end, it claims the address", () =>
      givenEvents([RegistrationOpened({role, until: nextDay})])
      ->whenCmd(register())
      ->thenEvent(RegistrationRequested({emailId, email: personal, roles, requestedAt}))
    )

    // scenario-id: dd3c4e5d-f19a-48b9-8011-b9cd63849b75
    test("closing the policy stops registrations it had admitted", () =>
      givenEvents(opened->Array.concat([RegistrationClosed({role: role})]))
      ->whenCmd(register())
      ->thenNoEvent
    )

    // scenario-id: 7c2c6eea-6ae0-4de0-930f-cea318e1e553
    test("a second request while one is pending records nothing", () =>
      givenEvents(challenged)->whenCmd(register(~at=soonAfter))->thenNoEvent
    )

    // 🚨 The security test: the caller is answered as for a fresh address, and the address is
    // told someone tried.
    // scenario-id: 27985e0e-cd57-42f8-9781-760d0ebc2a3a
    test("a registered address records the attempt, not a registration", () =>
      givenEvents(completed)
      ->whenCmd(register(~at=nextDay))
      ->thenEvent(
        RegistrationAttemptedOnTakenAddress({emailId, email: personal, attemptedAt: nextDay}),
      )
    )

    // The notice is the one thing the door makes the deployment send to someone who did not
    // ask; a second attempt within the hour sends nothing more.
    // scenario-id: 8ac35a9c-5d8b-441a-95bc-64768139ef97
    test("a second attempt on a registered address within the hour sends no second notice", () =>
      givenEvents(
        completed->Array.concat([
          RegistrationAttemptedOnTakenAddress({emailId, email: personal, attemptedAt: nextDay}),
        ]),
      )
      ->whenCmd(register(~at=nextDayLater))
      ->thenNoEvent
    )

    // scenario-id: b0425f3e-52a6-40e5-89a4-8b70f8de2fb2
    test("after the hour, a registered address is told again", () =>
      givenEvents(
        completed->Array.concat([
          RegistrationAttemptedOnTakenAddress({emailId, email: personal, attemptedAt: nextDay}),
        ]),
      )
      ->whenCmd(register(~at=twoHoursOn))
      ->thenEvent(
        RegistrationAttemptedOnTakenAddress({emailId, email: personal, attemptedAt: twoHoursOn}),
      )
    )

    // scenario-id: 5c409dc3-76f6-4311-9943-d655fc11f38e
    test("an abandoned registration releases the address", () =>
      givenEvents(challenged)
      ->whenCmd(register(~at=nextDay))
      ->thenEvents([
        RegistrationExpired({emailId: emailId}),
        RegistrationRequested({emailId, email: personal, roles, requestedAt: nextDay}),
      ])
    )

    // scenario-id: 77738b1e-b5a2-41ab-888f-7cc6b0d44cdd
    test("a pending registration opens a challenge against a hash", () =>
      givenEvents(requested)
      ->whenCmd(IssueRegistrationChallenge({emailId, proofHash: secretHash, issuedAt}))
      ->thenEvent(RegistrationChallengeIssued({emailId, proofHash: secretHash, issuedAt}))
    )

    // The language a visitor asked in is kept with the claim, so every code it is sent is
    // written in it; and what is recorded of the code's mail is its key and language.
    test("a registration keeps the language it was asked in", () =>
      givenEvents([])
      ->whenCmd(Register({emailId, email, role, requestedAt, language: "de"}))
      ->thenEvent(
        RegistrationRequested({emailId, email: personal, roles, requestedAt, language: "de"}),
      )
    )

    test("a challenge records the language and key of the mail that carried it", () =>
      givenEvents(requested)
      ->whenCmd(
        IssueRegistrationChallenge({
          emailId,
          proofHash: secretHash,
          issuedAt,
          language: "de",
          messageKey: "registration.challenge.body",
        }),
      )
      ->thenEvent(
        RegistrationChallengeIssued({
          emailId,
          proofHash: secretHash,
          issuedAt,
          language: "de",
          messageKey: "registration.challenge.body",
        }),
      )
    )

    test("a reissued code is asked for in the claim's language", () =>
      givenEvents([
        RegistrationRequested({emailId, email: personal, roles, requestedAt, language: "de"}),
        RegistrationChallengeIssued({emailId, proofHash: secretHash, issuedAt}),
      ])
      ->whenCmd(ReissueRegistrationChallenge({emailId, requestedAt: soonAfter}))
      ->thenEvent(
        RegistrationChallengeReissued({
          emailId,
          email: personal,
          reissuedAt: soonAfter,
          language: "de",
        }),
      )
    )

    // scenario-id: 85ae672c-cfa3-4b26-817f-adc83b7437bd
    test("a redelivered challenge request opens nothing", () =>
      givenEvents(challenged)
      ->whenCmd(IssueRegistrationChallenge({emailId, proofHash: "another", issuedAt: soonAfter}))
      ->thenNoEvent
    )

    // scenario-id: 311f471f-6f65-4d6a-9e8b-690f3918cc0c
    test("the right proof settles the registration", () =>
      givenEvents(challenged)
      ->whenCmd(submit())
      ->thenEvent(
        RegistrationProofAccepted({emailId, email: personal, roles, proofHash: secretHash}),
      )
    )

    // scenario-id: 055e3684-db0f-40f0-9e4a-fdba6cddb70c
    test("a wrong proof is counted, not settled", () =>
      givenEvents(challenged)
      ->whenCmd(submit(~hash="hash-of-a-guess"))
      ->thenEvent(RegistrationProofRefused({emailId, reason: "ProofMismatch"}))
    )

    // scenario-id: 01c83ed2-4ac7-4561-b3a6-33007e75b4f3
    test("a proof after the challenge lapsed is refused", () =>
      givenEvents(challenged)
      ->whenCmd(submit(~at=nextDay))
      ->thenEvent(RegistrationProofRefused({emailId, reason: "ChallengeExpired"}))
    )

    // scenario-id: fb9e68aa-2b1f-4e26-914a-6e691214b863
    test("the right proof after the attempts are spent is refused", () =>
      givenEvents(challenged->Array.concat([wrong, wrong, wrong, wrong, wrong]))
      ->whenCmd(submit())
      ->thenEvent(RegistrationProofRefused({emailId, reason: "AttemptsExhausted"}))
    )

    // scenario-id: b551a64a-847e-4ec1-aac5-6c4db2c4c904
    test("a settled proof settles once", () =>
      givenEvents(completed)->whenCmd(submit())->thenNoEvent
    )

    // Nothing to count it against, and nothing to tell the caller.
    // scenario-id: 1c30ca00-a65b-48be-a93f-0bed5996894c
    test("a proof with no challenge outstanding records nothing", () =>
      givenEvents([])->whenCmd(submit())->thenNoEvent
    )

    // scenario-id: 0ace1364-f882-406d-adce-e0be15803354
    test("an account made for a settled proof completes the registration", () =>
      givenEvents(verified)
      ->whenCmd(RecordRegistrationCompleted({emailId: emailId}))
      ->thenEvent(RegistrationCompleted({emailId: emailId}))
    )

    // scenario-id: 5e8b1e7b-98e0-4e85-b7bb-c7e76a12f3b6
    test("completion without a settled proof records nothing", () =>
      givenEvents(challenged)
      ->whenCmd(RecordRegistrationCompleted({emailId: emailId}))
      ->thenNoEvent
    )

    // A code lost, or its attempts spent: the claim keeps the address and waits for a fresh
    // code.
    // scenario-id: 91ec32ef-5065-4dec-8854-7aa7a3a7948e
    test("a code that went out is reissued", () =>
      givenEvents(challenged)
      ->whenCmd(ReissueRegistrationChallenge({emailId, requestedAt: soonAfter}))
      ->thenEvent(RegistrationChallengeReissued({emailId, email: personal, reissuedAt: soonAfter}))
    )

    // scenario-id: 4cd5e9f7-0e91-484b-8aff-69327eb7bf24
    test("a code is not reissued within the resend cooldown", () =>
      givenEvents(challenged)
      ->whenCmd(ReissueRegistrationChallenge({emailId, requestedAt: halfAMinuteOn}))
      ->thenNoEvent
    )

    // A second code while the first is still on its way would leave the ledger holding
    // whichever arrived first.
    // scenario-id: 4ba66cf6-d624-4edf-b2f1-9541d41daca6
    test("a code still on its way is not reissued", () =>
      givenEvents(requested)
      ->whenCmd(ReissueRegistrationChallenge({emailId, requestedAt: soonAfter}))
      ->thenNoEvent
    )

    // scenario-id: 282891a5-c29f-44ff-a9d6-6aaeeaeee26e
    test("a reissued code settles where the spent one could not", () =>
      givenEvents(
        challenged
        ->Array.concat([wrong, wrong, wrong, wrong, wrong])
        ->Array.concat([
          RegistrationChallengeReissued({emailId, email: personal, reissuedAt: soonAfter}),
          RegistrationChallengeIssued({
            emailId,
            proofHash: "hash-of-the-new-secret",
            issuedAt: soonAfter,
          }),
        ]),
      )
      ->whenCmd(submit(~hash="hash-of-the-new-secret"))
      ->thenEvent(
        RegistrationProofAccepted({
          emailId,
          email: personal,
          roles,
          proofHash: "hash-of-the-new-secret",
        }),
      )
    )

    // scenario-id: e0bca4c5-edce-4d95-8ce1-2b500fd0317e
    test("the voided code no longer settles anything", () =>
      givenEvents(reissued)->whenCmd(submit(~at=soonAfter))->thenNoEvent
    )

    // scenario-id: be2adab7-c940-46e8-b957-02f55bcb7916
    test("withdrawing a pending registration releases the address", () =>
      givenEvents(challenged)
      ->whenCmd(WithdrawRegistration({emailId, withdrawnAt: soonAfter}))
      ->thenEvent(RegistrationWithdrawn({emailId, withdrawnAt: soonAfter}))
    )

    // Once a proof settled, an account is on its way; withdrawing would not stop it.
    // scenario-id: a06fb615-ee9a-493c-afde-adab251a847e
    test("a settled registration is not withdrawn", () =>
      givenEvents(verified)
      ->whenCmd(WithdrawRegistration({emailId, withdrawnAt: soonAfter}))
      ->thenNoEvent
    )

    // 🚨 An erased account gives its address back, or its person could never register again.
    // scenario-id: de1ea12d-dcc4-4539-a6c8-ce90ff8adaa2
    test("releasing an erased account frees the address", () =>
      givenEvents(completed)
      ->whenCmd(ReleaseRegistration({emailId, releasedAt: nextDay}))
      ->thenEvent(RegistrationReleased({emailId, releasedAt: nextDay}))
    )

    // scenario-id: f74642f6-039b-4f1a-95e3-fa207a2ff5a6
    test("a released address registers again", () =>
      givenEvents(completed->Array.concat([RegistrationReleased({emailId, releasedAt: nextDay})]))
      ->whenCmd(register(~at=nextDayLater))
      ->thenEvent(
        RegistrationRequested({emailId, email: personal, roles, requestedAt: nextDayLater}),
      )
    )

    // A claim nobody proved is withdrawn, not released.
    // scenario-id: f1b6c0a2-d964-4da3-8255-6a767198530e
    test("a pending registration is not released", () =>
      givenEvents(challenged)
      ->whenCmd(ReleaseRegistration({emailId, releasedAt: soonAfter}))
      ->thenNoEvent
    )

    // A self-service role is signed up for, never invited to, whatever else the table says.
    // scenario-id: 56e1d5a8-23a2-446f-b3bc-29da9af6ac77
    test("a role the app does not declare by invitation is refused to an inviter", () =>
      givenEvents([])
      ->whenCmd(Invite({emailId, email, roles: [role], invitedBy: "u_admin", requestedAt}))
      ->thenError(NotByInvitation({role: roleName}))
    )

    let test = needing([anOtherRole])

    // 🚨 A role not declared self-service is closed, whatever anyone records, and it sends
    // nothing — not even a notice.
    // scenario-id: a093e1a8-62f1-4f28-b7e0-28920fda60bb
    test("a role no visitor may have records nothing", () =>
      givenEvents([])->whenCmd(register(~role=other))->thenNoEvent
    )

    // The starting state opens only roles the app declares self-service.
    // scenario-id: 37aef343-e58c-49c9-be31-42ae7e5155c1
    test("a role that is not self-service is refused on a deployment that starts open", () =>
      givenEvents([])
      ->whenCmd(register(~role=other, ~initially=Reventless.Admission.InitiallyOpen))
      ->thenNoEvent
    )
  })
}
