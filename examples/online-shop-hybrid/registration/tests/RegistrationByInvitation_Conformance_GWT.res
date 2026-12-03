// The same rules under a table that admits staff by invitation, which the shop does not: the
// invitation cases run here.
module Inviting = {
  let table = Reventless.Admission.declare([
    (Roles.Shopper, SelfService),
    (Merchandiser, Invitation({by: [Roles.Admin]})),
    (Fulfilment, Invitation({by: [Roles.Admin]})),
    (Admin, Provisioned),
  ])
}

module Ledger = Registrations_Conformance_GWT.Make(Inviting)
module ByInvitation = RegistrationsByInvitation_Conformance_GWT.Make(Inviting)
module Policy = RegistrationPolicy_Conformance_GWT.Make(Inviting)
module Windows = RegistrationWindows_Conformance_GWT.Make(Inviting)
module SignUpDoor = SignUp_Conformance_GWT.Make(Inviting)
module CompletionDoor = CompleteRegistration_Conformance_GWT.Make(Inviting)
module Mail = SendRegistrationChallenge_Conformance_GWT.Make(Inviting)
module Account = CreateRegisteredPrincipal_Conformance_GWT.Make(Inviting)
module InvitationDoor = Invite_Conformance_GWT.Make(Inviting)
