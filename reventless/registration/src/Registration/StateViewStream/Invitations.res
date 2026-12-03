// Invitations StateViewSliceStream.
//
// What inviters did, one row per address someone was invited at: who to, as
// what, by whom, when it went out and until when its code holds, and where it
// stands. A visitor's own sign-up is not in it.
//
// The platform gates it as it gates the doors an inviter uses: the roles the
// app's table lets invite. Internal: the shell draws it beside the invitation
// form from what the platform tells it, and no menu offers it.
//
// A row still `Waiting` past `expiresAt` is lapsed, with no event to say so;
// `Expired` is recorded once a new claim replaces it.

@@reventless.spec
@@reventless.visibility(Internal)

@schema
type status =
  | Waiting
  | Expired
  | Joined
  | Withdrawn

@schema
type state = {
  /** The invitation's id: the address's fingerprint, which the resend and
      withdraw doors take. */
  @id invitation: string,
  /** The address invited; empty once its subject is erased. */
  email: string,
  roles: array<string>,
  invitedBy: string,
  /** When its code last went out: the invitation, or its last resend. */
  sentAt: Reventless.DateTime.t,
  /** Until when that code holds. */
  expiresAt: Reventless.DateTime.t,
  @lifecycle status: status,
}

@schema
type consumedEvent =
  | RegistrationInvited({
      emailId: ContactAddressId.t,
      @pii({subject: "emailId"}) email: Reventless.Email.t,
      roles: array<string>,
      invitedBy: string,
      invitedAt: Reventless.DateTime.t,
      language?: string,
    })
  | RegistrationChallengeReissued({
      emailId: ContactAddressId.t,
      @pii({subject: "emailId"}) email: Reventless.Email.t,
      reissuedAt: Reventless.DateTime.t,
      invitedBy?: string,
      language?: string,
    })
  | RegistrationExpired({emailId: ContactAddressId.t, invitedBy?: string})
  | RegistrationWithdrawn({
      emailId: ContactAddressId.t,
      withdrawnAt: Reventless.DateTime.t,
      invitedBy?: string,
    })
  | RegistrationProofAccepted({
      emailId: ContactAddressId.t,
      @pii({subject: "emailId"}) email: Reventless.Email.t,
      roles: array<string>,
      proofHash: string,
      invitedBy?: string,
    })

/** This view lists the invitations; the platform gates it by the inviters and tells the shell
    where to read it. */
let admissionDoor = Reventless.Admission.Invitations
