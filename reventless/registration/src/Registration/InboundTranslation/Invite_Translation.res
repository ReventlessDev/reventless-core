@@reventless.translation

let noInviter = "an invitation needs someone signed in to send it"
let noRole = "say which roles to invite to"

/** What an inviter is told for a role they may not grant, naming it. */
let mayNotGrant = (role: Reventless.Role.name) =>
  `you may not invite someone as ${(role :> string)}`

/** Whether the table lets `inviter` grant `role`: the role is declared by invitation, and
    the inviter is in the group of one of the roles that may invite to it. */
let mayInvite = (table, inviter: Reventless.Identity.t, role) =>
  switch table->Reventless.Admission.strategyOf(role) {
  | Invitation({by}) =>
    by->Array.some(r => inviter->Reventless.Identity.hasGroup(Reventless.Role.groupOf(r)))
  | SelfService | Provisioned => false
  }

/** The roles `inviter` may invite to under the table: every role declared by
    invitation for an administrator, else those one of their roles may invite
    to. What a resend or a withdrawal they send may act on. */
let mayGrant = (table, inviter: Reventless.Identity.t): array<Reventless.Role.name> =>
  inviter->Reventless.Identity.hasGroup(Reventless.Role.adminGroup())
    ? Reventless.Admission.invitable(table)
    : Reventless.Admission.invitable(table)->Array.filter(r => mayInvite(table, inviter, r))

/** The door over the app's table, which says who may invite as what. */
module Make = (App: Reventless.Admission.Declaration) => {
  module Spec = Spec
  let moduleUrl = moduleUrl

  let translate = async (
    input: externalInput,
    ~capabilities: Reventless.Capabilities.t,
    ~caller: option<Reventless.Identity.t>,
  ) => {
    let roles =
      input.roles
      ->Array.map(String.trim)
      ->Array.filter(r => r != "")
      ->Array.map(Reventless.Role.make)
    switch (caller, Reventless.Email.fromString(input.email->String.trim)) {
    | (None, _) => Error(noInviter)
    | (Some(_), Error(_)) => Error("not an email address")
    | (Some(_), Ok(_)) if roles == [] => Error(noRole)
    | (Some(inviter), Ok(typed)) =>
      switch roles->Array.find(r => !mayInvite(App.table, inviter, r)) {
      | Some(role) => Error(mayNotGrant(role))
      | None =>
        let email = typed->ContactAddressId.normalize
        switch ContactAddressId.fingerprint(capabilities.secrets, email) {
        | Error(why) => Error(why)
        | Ok(id) =>
          // The envelope id is the fingerprint, as on a sign-up: the address must not be
          // stored beside the event.
          Ok([
            (
              id->ContactAddressId.toString,
              Invite({
                emailId: id,
                email,
                roles,
                invitedBy: inviter.userId,
                requestedAt: Date.make()->Date.toISOString->Reventless.DateTime.unsafe,
                language: ?SignUp_Translation.languageOf(input.language),
              }),
            ),
          ])
        }
      }
    }
  }
}
