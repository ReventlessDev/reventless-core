// ResendInvitation InboundTranslationSlice.
//
// The door an inviter sends an invitation's code again through: a code lost, or
// its attempts spent. It names the invitation by its id, the address's
// fingerprint the invitations' list carries, so nobody types the address again
// and the address never travels as the key. The ledger acts only on an
// invitation that grants one of the roles this inviter may grant, and not twice
// within the resend cooldown; the caller is told why not.

@@reventless.spec

/** `invitation` is the invitation's id, as the invitations' list gives it. */
@schema
type externalInput = {invitation: string}

@schema
type command =
  | ReissueRegistrationChallenge({
      emailId: ContactAddressId.t,
      requestedAt: Reventless.DateTime.t,
      mayGrant?: array<Reventless.Role.name>,
    })

let targetName = "Registrations"
// The other party, who invites: a signed-in person, through the app's own screens. An app names its own in
// plugin.json's `slicesFrom` entry (`externalSystems`), which takes this one's place.
let externalSystem = Some("Person inviting")
let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []

/** This door resends an invitation; the platform gates it as it gates the door that invites. */
let admissionDoor = Reventless.Admission.Resend
