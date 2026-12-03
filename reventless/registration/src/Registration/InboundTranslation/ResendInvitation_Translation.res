@@reventless.translation

let noInvitation = "say which invitation"

/** The door over the app's table: the inviter's roles become what the ledger lets
    them act on, so it can refuse an invitation to a role they may not grant. */
module Make = (App: Reventless.Admission.Declaration) => {
  module Spec = Spec
  let moduleUrl = moduleUrl

  let translate = async (
    input: externalInput,
    ~capabilities as _: Reventless.Capabilities.t,
    ~caller: option<Reventless.Identity.t>,
  ) =>
    switch (caller, input.invitation->String.trim) {
    | (None, _) => Error(Invite_Translation.noInviter)
    | (Some(_), "") => Error(noInvitation)
    | (Some(inviter), invitation) =>
      let id = ContactAddressId.makeFromString(invitation)
      let now = Date.make()->Date.toISOString->Reventless.DateTime.unsafe
      let mayGrant = Invite_Translation.mayGrant(App.table, inviter)
      Ok([(invitation, ReissueRegistrationChallenge({emailId: id, requestedAt: now, mayGrant}))])
    }
}
