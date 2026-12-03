// Invite InboundTranslationSlice.
//
// The door an invitation starts at. A signed-in inviter names an address and the
// roles to grant it; the door relays `Invite` to the ledger only when the app's
// table lets this inviter grant every one of them, and stamps the moment the
// request arrived. The person invited finishes at `CompleteRegistration`.
//
// Unlike the visitors' doors it answers with a reason: its caller is signed in,
// and is owed why an invitation was not sent.

@@reventless.spec

/** `roles` are the roles the invitation grants, by name. `language` is the one
    the person invited reads, which their mail is written in where the deployment
    offers it. */
@schema
type externalInput = {
  @sensitive email: string,
  roles: array<string>,
  language?: string,
}

@schema
type command =
  | Invite({
      emailId: ContactAddressId.t,
      @pii({subject: "emailId"}) email: Reventless.Email.t,
      roles: array<Reventless.Role.name>,
      invitedBy: string,
      requestedAt: Reventless.DateTime.t,
      language?: string,
    })

let targetName = "Registrations"
// The other party, who invites: a signed-in person, through the app's own screens. An app names its own in
// plugin.json's `slicesFrom` entry (`externalSystems`), which takes this one's place.
let externalSystem = Some("Person inviting")
let capabilityNeeds: array<Reventless.CapabilityNeed.t> = []

/** This door starts an invitation; the platform's admission check looks for it. */
let admissionDoor = Reventless.Admission.Invite
