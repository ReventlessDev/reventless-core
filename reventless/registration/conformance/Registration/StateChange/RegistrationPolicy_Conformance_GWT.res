// Whether visitors may sign up for a role right now, for any admission table. A role declared
// self-service is open until an administrator closes it; a role not declared self-service has no
// policy to open, whatever an administrator says. Opening an open role or closing a closed one
// records nothing.

module Make = (App: Reventless.Admission.Declaration) => {
  module Policy = RegistrationPolicy
  module AppPolicy = RegistrationPolicy_Decision.Make(App)
  open Policy
  include ReventlessGwt.Decision_GWT.Make(Policy, AppPolicy)
  open Registration_Conformance_Examples

  let needing = needs =>
    (name, body) =>
      switch unmet(needs) {
      | None => test(name, body)
      | Some(why) => todo(`${name} (${why})`)
      }

  let selfServiceRoles = selfService(App.table)
  let otherRoles = notSelfService(App.table)
  let role = first(selfServiceRoles)
  let other = first(otherRoles)
  let until = "2026-10-31T00:00:00.000Z"

  describe("RegistrationPolicy StateChangeSlice", () => {
    let test = needing([has(selfServiceRoles, ~kind="self-service")])

    // Nothing recorded is the deployment's starting state, which this slice does not know, so
    // opening from it records.
    // scenario-id: 1df7c562-74b8-4405-b080-e0a2b673552b
    test("opening a role nothing is recorded about records it", () =>
      givenEvents([])
      ->whenCmd(OpenRegistration({role: role}))
      ->thenEvent(RegistrationOpened({role: role}))
    )

    // And so does closing from it: a deployment that starts open is closed this way.
    // scenario-id: 58eabbd4-126a-471b-bc4e-d51dd2ae6dc2
    test("closing a role nothing is recorded about records it", () =>
      givenEvents([])
      ->whenCmd(CloseRegistration({role: role}))
      ->thenEvent(RegistrationClosed({role: role}))
    )

    // scenario-id: af58e483-9fc1-41a1-8534-9d3df3b4d230
    test("an open window carries its end", () =>
      givenEvents([])
      ->whenCmd(OpenRegistration({role, until}))
      ->thenEvent(RegistrationOpened({role, until}))
    )

    // scenario-id: 794cc4eb-60f9-4bba-a7e2-6bd2675b9cbd
    test("opening an open role again records nothing", () =>
      givenEvents([RegistrationOpened({role: role})])
      ->whenCmd(OpenRegistration({role: role}))
      ->thenNoEvent
    )

    // Moving the end of a window is a change, so it is recorded.
    // scenario-id: 93cb2b9a-f220-4433-bfcc-34076b6c62a0
    test("giving an open role an end records it", () =>
      givenEvents([RegistrationOpened({role: role})])
      ->whenCmd(OpenRegistration({role, until}))
      ->thenEvent(RegistrationOpened({role, until}))
    )

    // scenario-id: b0700a95-4bcd-4018-8e5d-902dc784bc33
    test("closing an open role records it", () =>
      givenEvents([])
      ->whenCmd(CloseRegistration({role: role}))
      ->thenEvent(RegistrationClosed({role: role}))
    )

    // scenario-id: 6d20339a-e89b-445b-9df2-5b0464f2d1e7
    test("closing a closed role records nothing", () =>
      givenEvents([RegistrationClosed({role: role})])
      ->whenCmd(CloseRegistration({role: role}))
      ->thenNoEvent
    )

    // scenario-id: 3f0b6e2a-6c1d-4f7e-9a2b-5d8c1e4f7a90
    test("a closed role is opened again", () =>
      givenEvents([RegistrationClosed({role: role})])
      ->whenCmd(OpenRegistration({role: role}))
      ->thenEvent(RegistrationOpened({role: role}))
    )

    // scenario-id: 87ea8d6f-fa39-43f9-8eb2-60fc1de38fa3
    test("only an administrator closes registration", () =>
      givenEvents([])
      ->asCaller(Caller.inRoles([]))
      ->whenCmd(CloseRegistration({role: role}))
      ->thenForbidden
    )

    let test = needing([has(otherRoles, ~kind="non-self-service")])

    // The declaration is the hard cap: no command opens a role it does not declare
    // self-service.
    // scenario-id: 8d2c4b7e-1a3f-4e5d-b6c7-9f0a1b2c3d4e
    test("a role not declared self-service cannot be opened", () =>
      givenEvents([])
      ->whenCmd(OpenRegistration({role: other}))
      ->thenError(NotSelfService({role: other}))
    )
  })
}
