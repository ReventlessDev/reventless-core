// The same rules under a table that invites every staff role, fulfilment too, where the shop
// invites only merchandisers: the cases with two invited roles run here.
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
module ResendDoor = ResendInvitation_Conformance_GWT.Make(Inviting)
module WithdrawDoor = WithdrawInvitation_Conformance_GWT.Make(Inviting)
module InvitationsList = Invitations_Conformance_GWT.Make(Inviting)
