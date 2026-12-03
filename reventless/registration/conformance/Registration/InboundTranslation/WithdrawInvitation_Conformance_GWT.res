// The door an inviter withdraws an invitation through, for any admission table. It names the invitation by its
// id and carries the roles the caller may grant, which the ledger acts on; the time on the
// command is read at the edge, so it is not compared whole.

module Make = (App: Reventless.Admission.Declaration) => {
  module AppDoor = WithdrawInvitation_Translation.Make(App)
  open WithdrawInvitation
  include ReventlessGwt.InboundTranslation_GWT.FromSlice(WithdrawInvitation, AppDoor)
  open Registration_Conformance_Examples

  module Outcome = ReventlessGwt.Outcome

  let needing = needs =>
    (name, body) =>
      switch unmet(needs) {
      | None => test(name, body)
      | Some(why) => ReventlessGwt.JestBind.todo(`${name} (${why})`)
      }

  let invitedRoles = byInvitation(App.table)

  /** A signed-in caller in `groups`. */
  let signedIn = (~userId="u_inviter", groups: array<string>) => Some({
    ...Reventless.Identity.anonymous,
    userId,
    username: userId,
    groups,
  })

  /** Someone the table lets invite to the first role it declares by invitation. */
  let inviter = () =>
    switch App.table->Reventless.Admission.strategyOf(first(invitedRoles)) {
    | Invitation({by}) => signedIn(by->Array.map(Reventless.Role.groupOf))
    | SelfService | Provisioned => signedIn([])
    }

  /** The relayed command as `id|emailId|roles the caller may grant`. */
  let thenRelays = async (pending, expected) =>
    switch (await pending).outcome {
    | Translated([(id, WithdrawRegistration({emailId, ?mayGrant, _}))]) =>
      let actual = `${id}|${emailId->ContactAddressId.toString}|${mayGrant
        ->Option.getOr([])
        ->Array.map(nameOf)
        ->Array.join(",")}`
      actual == expected
        ? Outcome.pass
        : Outcome.fail(TranslateError({expected, actual: Some(actual)}))
    | _ => Outcome.fail(TranslateError({expected, actual: None}))
    }

  describe("WithdrawInvitation InboundTranslationSlice", () => {
    test("a withdrawal nobody signed in sent is refused", () =>
      whenInput({invitation: aliceId})->thenNotUnderstood(Invite_Translation.noInviter)
    )

    test("a withdrawal naming no invitation is refused", () =>
      whenInput({invitation: " "}, ~caller=?inviter())->thenNotUnderstood(
        WithdrawInvitation_Translation.noInvitation,
      )
    )

    let test = needing([has(invitedRoles, ~kind="by-invitation")])

    // What the inviter may grant travels with it: the ledger acts only on an invitation to one
    // of those roles.
    test("an inviter's withdrawal names the invitation and the roles they may grant", () => {
      let grant =
        invitedRoles
        ->Array.filter(
          r => Invite_Translation.mayInvite(App.table, inviter()->Option.getOrThrow, r),
        )
        ->Array.map(nameOf)
        ->Array.join(",")
      whenInput({invitation: ` ${aliceId} `}, ~caller=?inviter())->thenRelays(
        `${aliceId}|${aliceId}|${grant}`,
      )
    })

    test("an administrator may grant every role the table declares by invitation", () =>
      whenInput(
        {invitation: aliceId},
        ~caller=?signedIn([Reventless.Role.adminGroup()]),
      )->thenRelays(`${aliceId}|${aliceId}|${invitedRoles->Array.map(nameOf)->Array.join(",")}`)
    )

    test("someone who may invite to no role may grant nothing", () =>
      whenInput({invitation: aliceId}, ~caller=?signedIn([]))->thenRelays(`${aliceId}|${aliceId}|`)
    )

    test("a withdrawal reaches no capability", () =>
      whenInput({invitation: aliceId}, ~caller=?inviter())->thenNothingSent
    )
  })
}
