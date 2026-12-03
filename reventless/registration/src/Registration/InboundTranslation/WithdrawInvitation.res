// WithdrawInvitation InboundTranslationSlice.
//
// The door an inviter withdraws an invitation through, while nobody has proved
// the address: its code stops working and the address is free again. Named by
// the invitation's id, as for a resend; the ledger acts only on an invitation
// that grants one of the roles this inviter may grant, and the caller is told
// why not.

@@reventless.spec

/** `invitation` is the invitation's id, as the invitations' list gives it. */
@schema
type externalInput = {invitation: string}

@schema
type command =
  | WithdrawRegistration({
      emailId: ContactAddressId.t,
      withdrawnAt: Reventless.DateTime.t,
      mayGrant?: array<Reventless.Role.name>,
    })

let targetName = "Registrations"
// The other party, who invites: a signed-in person, through the app's own screens. An app names its own in
// plugin.json's `slicesFrom` entry (`externalSystems`), which takes this one's place.
let externalSystem = Some("Person inviting")
let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []

/** This door withdraws an invitation; the platform gates it as it gates the door that invites. */
let admissionDoor = Reventless.Admission.Withdraw
