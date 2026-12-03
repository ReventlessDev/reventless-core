// The registration package's own rules, run against the shop's admission table: shoppers sign
// up, merchandisers are invited by an administrator, so the cases of both run.
module Ledger = Registrations_Conformance_GWT.Make(Admission)
module ByInvitation = RegistrationsByInvitation_Conformance_GWT.Make(Admission)
module Policy = RegistrationPolicy_Conformance_GWT.Make(Admission)
module Windows = RegistrationWindows_Conformance_GWT.Make(Admission)
module SignUpDoor = SignUp_Conformance_GWT.Make(Admission)
module CompletionDoor = CompleteRegistration_Conformance_GWT.Make(Admission)
module Mail = SendRegistrationChallenge_Conformance_GWT.Make(Admission)
module Account = CreateRegisteredPrincipal_Conformance_GWT.Make(Admission)
module InvitationDoor = Invite_Conformance_GWT.Make(Admission)
module ResendDoor = ResendInvitation_Conformance_GWT.Make(Admission)
module WithdrawDoor = WithdrawInvitation_Conformance_GWT.Make(Admission)
module InvitationsList = Invitations_Conformance_GWT.Make(Admission)
