@@reventless.projection

/** When a code sent at `at` stops holding: an invitation's week. */
let expiryOf = (at: Reventless.DateTime.t): Reventless.DateTime.t =>
  Date.fromTime(
    (at :> string)->Date.fromString->Date.getTime +.
      Int.toFloat(RegistrationChallenge.invitationTtl) *. 1000.,
  )
  ->Date.toISOString
  ->Reventless.DateTime.unsafe

let addressOf = (email: Reventless.Pii.t<Reventless.Email.t>) =>
  switch email {
  | Value(address) => address->Reventless.Email.toString
  | _ => ""
  }

// An invitation opens the row; the rest change it only where they say who
// invited, so a visitor's own claim leaves no row.
let onRow = (invitation: string, change: state => state) => [Update(invitation, change)]

let project = ({event}) =>
  switch event {
  | RegistrationInvited({emailId, email, roles, invitedBy, invitedAt}) =>
    let invitation = emailId->ContactAddressId.toString
    [
      Set(
        invitation,
        {
          invitation,
          email: addressOf(email),
          roles,
          invitedBy,
          sentAt: invitedAt,
          expiresAt: expiryOf(invitedAt),
          status: Waiting,
        },
      ),
    ]
  | RegistrationChallengeReissued({emailId, reissuedAt, invitedBy: ?Some(_)}) =>
    onRow(emailId->ContactAddressId.toString, row => {
      ...row,
      sentAt: reissuedAt,
      expiresAt: expiryOf(reissuedAt),
      status: Waiting,
    })
  | RegistrationExpired({emailId, invitedBy: ?Some(_)}) =>
    onRow(emailId->ContactAddressId.toString, row => {...row, status: Expired})
  | RegistrationWithdrawn({emailId, invitedBy: ?Some(_)}) =>
    onRow(emailId->ContactAddressId.toString, row => {...row, status: Withdrawn})
  | RegistrationProofAccepted({emailId, invitedBy: ?Some(_)}) =>
    onRow(emailId->ContactAddressId.toString, row => {...row, status: Joined})
  // A visitor's own claim: nobody invited.
  | RegistrationChallengeReissued(_)
  | RegistrationExpired(_)
  | RegistrationWithdrawn(_)
  | RegistrationProofAccepted(_) => []
  }
