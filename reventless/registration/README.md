# @reventlessdev/reventless-registration

Self-registration as a library of slices. A person with no account proves control of
an address and ends up with one, in the groups of the roles the app admits them to.
Verify, then create: nothing makes an account until the proof settles, and "this
address is taken" is a DCB claim tag on the address, decided identically on every
platform.

A plugin is per app, so this package is not a plugin. An app's plugin lists it in
`src/plugin.json` and supplies its admission table:

```json
{
  "name": "Registration",
  "slicesFrom": [{"package": "@reventlessdev/reventless-registration", "with": "Admission"}]
}
```

```rescript
// src/Admission.res, over the plugin's own Roles.t
let table = Reventless.Admission.declare([(Roles.Shopper, SelfService), (Admin, Provisioned)])
```

The plugin also lists this package in its `dependencies` and in its `rescript.json`
dependencies. The generator composes the slices as the plugin's own, under the
`Registration` chapter.

| Slice | Kind | What it does |
|---|---|---|
| `RegistrationPolicy` | StateChange, administrators only | Opens and closes a self-service role, optionally until a time |
| `Registrations` | StateChange, relayed commands only | The ledger, partitioned by address. Besides a sign-up's arms, it takes an invitation, a reissued code and a withdrawal; no door here reaches the last two |
| `RegistrationWindows` | StateViewStream, anonymous | Which self-service roles are open now |
| `SignUp` | Inbound, anonymous | Starts a registration for a role |
| `Invite` | Inbound, signed in | Starts an invitation for the roles the table lets the inviter grant ([Inviting someone](#inviting-someone)) |
| `ResendInvitation` | Inbound, signed in | Sends an invitation's code again, by the invitation's id |
| `WithdrawInvitation` | Inbound, signed in | Takes an invitation back while nobody has proved the address |
| `CompleteRegistration` | Inbound, anonymous | Takes the proof and the password; the password goes to the stash, never to the log |
| `SendRegistrationChallenge` | Outbound, `Messaging` | Sends the code, or tells a registered address someone tried |
| `CreateRegisteredPrincipal` | Outbound, `Stash` + `IdentityProvider` | Makes the account once the proof is accepted |

A closed role, a role no visitor may have, a taken address and a fresh one all answer
an anonymous caller alike; only what arrives at the address differs.

## Which framework it fits

The framework is a peer of this package, not a dependency: `reventless-gwt`,
`reventless-infra`, `reventless-ppx`, `reventless-spec`, `sury` and `sury-ppx` are
named under `peerDependencies`, each as a range from the oldest version the package
fits upwards. Your app installs them, and compiles the package with them, so one
framework is in the build. `npm view @reventlessdev/reventless-registration
peerDependencies` shows the range of a version.

Within the range you move the framework and this package separately. A newer framework
keeps the version of the package you have, as long as the range admits it; a newer
version of the package fits a framework at or above its lower end. A version outside
the range is named by your install as an unmet peer, before anything builds.

## The ledger

`Registrations` keeps one claim per address, keyed by `emailId`, the address's keyed
fingerprint. The claim is at one of four stages:

- **Unclaimed**: nobody holds the address.
- **Pending**: a visitor or an inviter claimed it. A code may be out, and wrong attempts
  are counted.
- **Verified**: the proof settled, and the account is being made.
- **Completed**: the account exists.

What each command records, and when. Every case the table leaves out records nothing
and answers `Ok`, so a door relayed for an anonymous caller cannot be used to learn
whether an address is registered.

| Command | Reached by | Records | When |
|---|---|---|---|
| `Register` | `SignUp` | `RegistrationRequested` | Unclaimed, and the policy admits the role |
| | | `RegistrationExpired`, `RegistrationRequested` | Pending, but the claim has lapsed |
| | | `RegistrationAttemptedOnTakenAddress` | Completed, at most once an hour |
| `Invite` | `Invite` | `RegistrationInvited` | Unclaimed |
| | | `RegistrationExpired`, `RegistrationInvited` | Pending, but the claim has lapsed |
| | | error `NotByInvitation` or `NoRoleToGrant` | a role not declared by invitation, or no role |
| `IssueRegistrationChallenge` | `SendRegistrationChallenge` | `RegistrationChallengeIssued` | Pending, with no code out |
| `ReissueRegistrationChallenge` | a "send me a new code" door | `RegistrationChallengeReissued` | Pending, a code out, past the resend cooldown |
| `SubmitRegistrationProof` | `CompleteRegistration` | `RegistrationProofAccepted` | Pending, the proof matches, in time, attempts left |
| | | `RegistrationProofRefused` | Pending with a code out, and any of those fails |
| `RecordRegistrationCompleted` | `CreateRegisteredPrincipal` | `RegistrationCompleted` | Verified |
| `WithdrawRegistration` | an administrator's door | `RegistrationWithdrawn` | Pending |
| `ReleaseRegistration` | the erasure workflow | `RegistrationReleased` | Completed |

## An example run

A visitor signs up as a shopper, mistypes the code once, then gets it right. Each step
names the scenario of `conformance/…/Registrations_Conformance_GWT.res` that pins it.

1. The visitor gives their address on the sign-up form. `SignUp` relays `Register`, and
   the ledger records `RegistrationRequested`: the address is claimed. *"a self-service
   role claims the address before anything is recorded"*
2. `SendRegistrationChallenge` sends a code to the address and relays
   `IssueRegistrationChallenge` with the code's hash, never the code. The ledger records
   `RegistrationChallengeIssued`. *"a pending registration opens a challenge against a
   hash"*
3. The visitor types a wrong code. `CompleteRegistration` relays the hash of what they
   typed, and the ledger records `RegistrationProofRefused` with `ProofMismatch`. One of
   five attempts is spent. *"a wrong proof is counted, not settled"*
4. The visitor types the right code, within the day the code holds. The ledger records
   `RegistrationProofAccepted`: the address is verified. *"the right proof settles the
   registration"*
5. `CreateRegisteredPrincipal` makes the account in the shopper role's group and relays
   `RecordRegistrationCompleted`. The ledger records `RegistrationCompleted`. *"an account
   made for a settled proof completes the registration"*

The mails are written in the recipient's language where the deployment has the words:
their keys are `registration.*`, and `i18n/en.json` holds their English. A deployment
lists `node_modules/@reventlessdev/reventless-registration/i18n` among its catalogue
sources, before its own, and translates the keys there. Without a translation the
mails go out in that English. A sign-up may say which language the visitor reads
(`language`, a tag such as `de`); the codes for that registration are written in it
where the deployment offers it, unless the address already holds an account, whose
own language wins. The ledger records the language and the key of the mail each code
went out in.

## Inviting someone

`Invite` is the door for a person someone else lets in. A signed-in inviter names an
address and the roles to grant it, and the person invited finishes at
`CompleteRegistration`, as a visitor does. An invitation's code holds a week; a sign-up's
holds a day.

The table says who may invite as what:

```rescript
// src/Admission.res
let table = Reventless.Admission.declare([
  (Roles.Shopper, SelfService),
  (Merchandiser, Invitation({by: [Admin]})),
  (Admin, Provisioned),
])
```

The door relays `Invite` to the ledger only when every role named is declared by
invitation and the inviter is in the group of one of the roles that may invite to it.
Otherwise it answers with the reason, naming the role: unlike a visitor, an inviter is
signed in and is owed it. The ledger checks the table again (`NotByInvitation`,
`NoRoleToGrant`), records nothing for an address that already holds an account, and does
not take over a claim that still holds.

The platform gates the three doors an inviter uses by the table, not by their specs: only
a person in a group that may invite reaches them, and anyone else is refused as for any
door they may not use. A table that declares no role by invitation leaves the doors in
place, shut. The platform also tells the shell, in the `selfRegistration` entry of its
configuration, under `invite`: the door's mutation, the groups one may invite to (the
choices), the groups that invite (who is offered the form), and the resend and withdraw
mutations.

`ResendInvitation` and `WithdrawInvitation` name an invitation by its id, the address's
fingerprint, so nobody types the address again. They carry the roles the caller may grant
(every role by invitation for an administrator), and the ledger acts only on an invitation
granting one of them: `NotAnInvitation` where nothing or a visitor claimed the address,
`MayNotGrantItsRoles`, `AlreadyJoined` once the address is proved, and, for a resend,
`ResendTooSoon` within a minute of the last code.

## Testing the slices against your table

The package ships its scenarios as suites under `conformance/`, one per component, each a
functor over your admission table. Add one test file to the plugin that lists the package:

```rescript
// tests/Registration_Conformance_GWT.res
module Ledger = Registrations_Conformance_GWT.Make(Admission)
module ByInvitation = RegistrationsByInvitation_Conformance_GWT.Make(Admission)
module Policy = RegistrationPolicy_Conformance_GWT.Make(Admission)
module Windows = RegistrationWindows_Conformance_GWT.Make(Admission)
module SignUpDoor = SignUp_Conformance_GWT.Make(Admission)
module CompletionDoor = CompleteRegistration_Conformance_GWT.Make(Admission)
module InvitationDoor = Invite_Conformance_GWT.Make(Admission)
module ResendDoor = ResendInvitation_Conformance_GWT.Make(Admission)
module WithdrawDoor = WithdrawInvitation_Conformance_GWT.Make(Admission)
module InvitationsList = Invitations_Conformance_GWT.Make(Admission)
module Mail = SendRegistrationChallenge_Conformance_GWT.Make(Admission)
module Account = CreateRegisteredPrincipal_Conformance_GWT.Make(Admission)
```

The plugin compiles with `-open ReventlessRegistration` and depends on
`@reventlessdev/reventless-gwt`. A scenario that needs a kind of role your table does not
declare (one by invitation, or one a visitor may not have) is listed as a todo that says so.
`check-lifecycle` reads these suites for every plugin that lists the package, so the ledger's
commands take part in your plugin's lifecycle model. The example host in this repository,
`examples/online-shop-hybrid/registration`, runs them under its own table and under one that
admits staff by invitation.

Where the doors run: on the local platform, all of them on its one GraphQL server. On AWS
the visitors' doors (`SignUp`, `CompleteRegistration`) are on the plugin's narrow API, which
needs no sign-in and is deployed only with its guards; the doors an inviter uses stay on the
plugin's own API, with its other commands.
