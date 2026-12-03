// What inviters did: one row per address someone was invited at, with where it stands. A
// visitor's own claim leaves no row.

module Make = (App: Reventless.Admission.Declaration) => {
  module View = Invitations
  open View
  include ReventlessGwt.Projection_GWT.Make(View, Invitations_Projection)
  open Registration_Conformance_Examples

  let roles = ["Merchandiser"]
  let invitedBy = "u_admin"
  let invitedAt = "2026-10-24T09:00:00.000Z"->Reventless.DateTime.unsafe
  let aWeekOn = "2026-10-31T09:00:00.000Z"->Reventless.DateTime.unsafe
  let resentAt = "2026-10-26T09:00:00.000Z"->Reventless.DateTime.unsafe
  let aWeekAfterTheResend = "2026-11-02T09:00:00.000Z"->Reventless.DateTime.unsafe

  let invited = (~email=personal) => RegistrationInvited({
    emailId: alice,
    email,
    roles,
    invitedBy,
    invitedAt,
  })
  let row = (~status=Waiting, ~email=aliceAddress) => {
    invitation: aliceId,
    email,
    roles,
    invitedBy,
    sentAt: invitedAt,
    expiresAt: aWeekOn,
    status,
  }

  describe("Invitations StateViewSliceStream", () => {
    // scenario-id: b40b0308-d468-491a-a409-dd2607647c5e
    test("an invitation is a waiting row, its code holding a week", () =>
      givenEvents([])->whenEvent(invited())->thenStateWithId(aliceId, row())
    )

    // scenario-id: 817e68f9-ae2d-4ffa-a189-c6bd9274be5d
    test("a resend moves when it went out and until when it holds", () =>
      givenEvents([invited()])
      ->whenEvent(
        RegistrationChallengeReissued({
          emailId: alice,
          email: personal,
          reissuedAt: resentAt,
          invitedBy,
        }),
      )
      ->thenStateWithId(aliceId, {...row(), sentAt: resentAt, expiresAt: aWeekAfterTheResend})
    )

    // scenario-id: 16c1802f-20fe-4024-8300-c8dc91563bbb
    test("an invitation replaced once lapsed is expired", () =>
      givenEvents([invited()])
      ->whenEvent(RegistrationExpired({emailId: alice, invitedBy}))
      ->thenStateWithId(aliceId, row(~status=Expired))
    )

    // scenario-id: 9e37b77f-f7de-45a7-acb9-e9d2109c65cd
    test("an invitation whose proof was accepted has joined", () =>
      givenEvents([invited()])
      ->whenEvent(
        RegistrationProofAccepted({
          emailId: alice,
          email: personal,
          roles,
          proofHash: secretHash,
          invitedBy,
        }),
      )
      ->thenStateWithId(aliceId, row(~status=Joined))
    )

    // scenario-id: 4c8506e3-3be2-4102-96c6-d47ed9af2a93
    test("a withdrawn invitation says so", () =>
      givenEvents([invited()])
      ->whenEvent(RegistrationWithdrawn({emailId: alice, withdrawnAt: resentAt, invitedBy}))
      ->thenStateWithId(aliceId, row(~status=Withdrawn))
    )

    // The address is personal data under its subject: once erased, the row keeps the rest.
    // scenario-id: 4a2205f9-b5c1-4d35-9611-6aa610ef0d69
    test("an invitation whose address was erased shows no address", () =>
      givenEvents([])
      ->whenEvent(invited(~email=Reventless.Pii.Erased))
      ->thenStateWithId(aliceId, row(~email=""))
    )

    // scenario-id: 6fc34679-5920-42fc-bb96-646946e159f6
    test("a visitor's own claim leaves no row", () =>
      givenEvents([])
      ->whenEvents([
        RegistrationProofAccepted({
          emailId: alice,
          email: personal,
          roles: ["Shopper"],
          proofHash: secretHash,
        }),
        RegistrationWithdrawn({emailId: alice, withdrawnAt: resentAt}),
      ])
      ->thenNoState
    )
  })
}
