// The door an invitation starts at, for any admission table. Who may invite as what is the
// table's; the time on the command is read at the edge, so it is not compared whole.

module Make = (App: Reventless.Admission.Declaration) => {
  module AppInvite = Invite_Translation.Make(App)
  open Invite
  include ReventlessGwt.InboundTranslation_GWT.FromSlice(Invite, AppInvite)
  open Registration_Conformance_Examples

  module Outcome = ReventlessGwt.Outcome

  let needing = needs =>
    (name, body) =>
      switch unmet(needs) {
      | None => test(name, body)
      | Some(why) => ReventlessGwt.JestBind.todo(`${name} (${why})`)
      }

  let invitedRoles = byInvitation(App.table)
  let invitedRole = first(invitedRoles)
  let roleName = nameOf(invitedRole)

  /** A signed-in caller in the groups of `roles`. */
  let signedIn = (~userId="u_inviter", roles: array<Reventless.Role.name>) => Some({
    ...Reventless.Identity.anonymous,
    userId,
    username: userId,
    groups: roles->Array.map(Reventless.Role.groupOf),
  })

  /** Someone the table lets invite to `role`. */
  let inviterFor = role =>
    switch App.table->Reventless.Admission.strategyOf(role) {
    | Invitation({by}) => signedIn(by)
    | SelfService | Provisioned => signedIn([])
    }

  let thenInvites = async (pending, expected) =>
    switch (await pending).outcome {
    | Translated([(id, Invite({emailId, roles, invitedBy, _}))]) =>
      let actual = `${id}|${emailId->ContactAddressId.toString}|${roles
        ->Array.map(nameOf)
        ->Array.join(",")}|${invitedBy}`
      actual == expected
        ? Outcome.pass
        : Outcome.fail(TranslateError({expected, actual: Some(actual)}))
    | _ => Outcome.fail(TranslateError({expected, actual: None}))
    }

  let thenLanguage = async (pending, expected) =>
    switch (await pending).outcome {
    | Translated([(_, Invite({?language}))]) if language == expected => Outcome.pass
    | Translated([(_, Invite({?language}))]) =>
      Outcome.fail(
        TranslateError({
          expected: expected->Option.getOr("(none)"),
          actual: Some(language->Option.getOr("(none)")),
        }),
      )
    | _ => Outcome.fail(TranslateError({expected: "an Invite", actual: None}))
    }

  describe("Invite InboundTranslationSlice", () => {
    // Refused before the table is read: an invitation says who sent it.
    test("an invitation nobody signed in sent is refused", () =>
      whenInput({email: aliceAddress, roles: [roleName]})->thenNotUnderstood(
        Invite_Translation.noInviter,
      )
    )

    test("something that is not an address is not understood", () =>
      whenInput(
        {email: "alice", roles: [roleName]},
        ~caller=?inviterFor(invitedRole),
      )->thenNotUnderstood("not an email address")
    )

    test("an invitation to no role is refused", () =>
      whenInput(
        {email: aliceAddress, roles: [" "]},
        ~caller=?inviterFor(invitedRole),
      )->thenNotUnderstood(Invite_Translation.noRole)
    )

    // The table is the cap: no inviter grants a role it does not declare by invitation.
    test("a role the table does not declare by invitation is refused, naming it", () => {
      let stranger = App.table->unknownRole
      whenInput(
        {email: aliceAddress, roles: [nameOf(stranger)]},
        ~caller=?signedIn(App.table->Array.map(e => e.role)),
      )->thenNotUnderstood(Invite_Translation.mayNotGrant(stranger))
    })

    let test = needing([has(invitedRoles, ~kind="by-invitation")])

    test("an inviter the table names invites an address, as one spelling", () =>
      whenInput(
        {email: "  Alice@Example.com ", roles: [roleName]},
        ~caller=?inviterFor(invitedRole),
      )->thenInvites(`${aliceId}|${aliceId}|${roleName}|u_inviter`)
    )

    test("a signed-in caller the table does not name may not invite", () =>
      whenInput({email: aliceAddress, roles: [roleName]}, ~caller=?signedIn([]))->thenNotUnderstood(
        Invite_Translation.mayNotGrant(invitedRole),
      )
    )

    test("the language the person invited reads travels with the invitation", () =>
      whenInput(
        {email: aliceAddress, roles: [roleName], language: " de-AT "},
        ~caller=?inviterFor(invitedRole),
      )->thenLanguage(Some("de-AT"))
    )

    test("starting an invitation reaches no capability", () =>
      whenInput(
        {email: aliceAddress, roles: [roleName]},
        ~caller=?inviterFor(invitedRole),
      )->thenNothingSent
    )
  })
}
