// The registration package's own rules, run against the shop's admission table. The shop
// declares no role by invitation, so the invitation cases are listed, not run.
module Ledger = Registrations_Conformance_GWT.Make(Admission)
module ByInvitation = RegistrationsByInvitation_Conformance_GWT.Make(Admission)
module Policy = RegistrationPolicy_Conformance_GWT.Make(Admission)
module Windows = RegistrationWindows_Conformance_GWT.Make(Admission)
module SignUpDoor = SignUp_Conformance_GWT.Make(Admission)
module CompletionDoor = CompleteRegistration_Conformance_GWT.Make(Admission)
module Mail = SendRegistrationChallenge_Conformance_GWT.Make(Admission)
module Account = CreateRegisteredPrincipal_Conformance_GWT.Make(Admission)
module InvitationDoor = Invite_Conformance_GWT.Make(Admission)
