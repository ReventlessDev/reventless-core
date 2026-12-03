# Plan: an invitation is sent from a deployed app, offered to those who may send it, and can be resent, withdrawn and listed

**Date:** 2026-12-03<br/>
**Status:** 🚧 [INV1](#inv1-an-invitation-on-the-deployed-example)'s local part and [INV2](#inv2-the-door-names-the-roles-it-may-grant) to [INV5](#inv5-the-open-invitations-view) built and walked locally 2026-12-03; one release and the deployed walk next ([§4](#4-order)).<br/>
**Repo:** `reventless-core`.<br/>
**Builds on:** [self-registration-is-a-chapter-not-a-trait.md](self-registration-is-a-chapter-not-a-trait.md),
whose 2026-12-03 step ships the `Invite` door, and its
[DW9](self-registration-is-a-chapter-not-a-trait.md#dw9-the-example-on-aws-and-the-walk) (the
example on AWS).

> **Questions and short answers**
>
> - *What does the invitation door lack today?* **Four things before a real app relies on it**
>   ([§2](#2-what-is-missing)): it has not been walked on a deployed stack, its form asks for the
>   roles as free text, every signed-in person is offered it, and an invitation once sent can be
>   neither resent, withdrawn nor seen in a list.
> - *Does the package's surface change?* **Yes, additively.** Two doors and one view are new
>   ([INV4](#inv4-a-door-to-resend-and-one-to-withdraw),
>   [INV5](#inv5-the-open-invitations-view)); the `Invite` door keeps its input, and the platform
>   says its choices and gates it by the inviters
>   ([INV2](#inv2-the-door-names-the-roles-it-may-grant),
>   [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite)).
> - *How do the app's roles reach the form?* **From the table the platform already carries**, not
>   from the door: the `selfRegistration` entry gains `invite`, with the roles one may invite to
>   and the groups that invite, and the door is gated by them ([INVQ5](#5-open-questions)).
> - *What comes first?* **The example invites, and is walked deployed** ([INV1](#inv1-an-invitation-on-the-deployed-example)):
>   its table declares merchandisers invited by an administrator, which changes no API and shows
>   what an invitation needs on AWS.
> - *Does the example use invitations today?* **Yes, since 2026-12-03, on this computer:** its
>   table invites merchandisers, and an invitation was walked locally; the deployed walk is next
>   ([INV1](#inv1-an-invitation-on-the-deployed-example)).

---

## 1. Why

The registration package's `Invite` door lets a signed-in person invite an address to the roles
the app's table declares by invitation, and the person invited finishes at `CompleteRegistration`
as a visitor does. It is tested against the example's tables and runs locally. An app that runs
for real people runs on AWS, sends its mail through SES, and gives each person only the forms they
may use. Its administrator also has to answer *who did we invite, and has she joined?*

## 2. What is missing

| Gap | Where it shows | Step |
|---|---|---|
| Never walked on a deployed stack; the README says the chapter is hosted locally only; the example lists the door but its table invites to no role | `reventless/registration/README.md` (the last lines of *Testing the slices against your table*) | [INV1](#inv1-an-invitation-on-the-deployed-example) |
| `roles` is `array<string>`: the form is a text list, and a role is typed by its case name | `Invite.res`, `externalInput` | [INV2](#inv2-the-door-names-the-roles-it-may-grant) |
| The door is `AllowAuthenticated`, so its form is offered to everyone signed in, who learns only on sending that they may not | `Invite.res` has no `@@reventless.authorize`; an inbound door publishes no `requiredAccess` (`Platform_ComponentDefinitionsApi.res`) | [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite) |
| `ReissueRegistrationChallenge` and `WithdrawRegistration` are ledger commands with no door | README, *Inviting someone* | [INV4](#inv4-a-door-to-resend-and-one-to-withdraw) |
| No view lists open invitations; `InviteAudit` records calls to the door, not who is still to join | the package's views: `RegistrationWindows`, `RegistrationOpenings` | [INV5](#inv5-the-open-invitations-view) |

## 3. Steps

### INV1: an invitation on the deployed example

The hybrid shop's `alpha` stack, as
[DW9](self-registration-is-a-chapter-not-a-trait.md#dw9-the-example-on-aws-and-the-walk) left it.

- **The example invites.** Its registration plugin lists the `Invite` door, but its own table
  (`examples/online-shop-hybrid/registration/src/Admission.res`) declares every role but `Shopper`
  provisioned, so every invitation is refused; only its conformance tests run under a table that
  invites (`tests/RegistrationByInvitation_Conformance_GWT.res`). The example's table now declares
  `(Merchandiser, Invitation({by: [Admin]}))`, and `Fulfilment` stays provisioned, so the example
  shows all three strategies, and the doors and the list of
  [INV2](#inv2-the-door-names-the-roles-it-may-grant) to
  [INV5](#inv5-the-open-invitations-view) have a role to show on.
- **The `merch` account stays** in both platforms' `accounts.example.yaml`: an administrator may
  still make an account for a role declared by invitation, and the example's stories and flows
  sign in as it. The step checks that neither the local account store nor `provision-accounts`
  refuses it, and the accounts file's comment says the role is invited.
- **What reads the table follows:** the example's suites under its own table
  (`Registration_Conformance_GWT.res`) list the invitation's scenarios where they listed them as a
  todo, and its flow tests and the shell's sign-in page are run again.
- **The walk:** an administrator invites a verified address as `Merchandiser`; the mail arrives by
  SES (one of [DW9](self-registration-is-a-chapter-not-a-trait.md#dw9-the-example-on-aws-and-the-walk)'s
  open items); the person finishes through the narrow API's completion door and signs in, in the
  `Merchandiser` group. An invitation by someone who may not grant the role is refused with its
  reason; inviting an address that holds an account records nothing.
- **What `Invite` runs on there:** a signed-in door stays on the platform API, so it needs no
  visitor API of its own; its applied functor is named in the generated plugin, as the fix of
  [DW9](self-registration-is-a-chapter-not-a-trait.md#dw9-the-example-on-aws-and-the-walk)'s
  fourth fault does for the visitors' doors. The walk confirms both.
- **A table with no self-service role** is checked at deploy for what an invitation needs, not for
  what a stranger's sign-up needs ([INVQ2](#5-open-questions)).
- **The README** says what is hosted where: the visitors' doors and the completion door on the
  narrow API, `Invite` on the platform API, on both platforms.

**Exit:** the example's tests green under its new table, locally an administrator inviting a
merchandiser and the person finishing; the walk above on the deployed stack, written under the
step as [DW9](self-registration-is-a-chapter-not-a-trait.md#dw9-the-example-on-aws-and-the-walk)'s
is; `AdmissionCheck` tested with an invitation-only table.

**As built, the local part (2026-12-03).**

- **The table** (`registration/src/Admission.res`) declares `(Merchandiser, Invitation({by:
  [Roles.Admin]}))`; `Shopper` stays self-service, `Fulfilment` and `Admin` provisioned. Its
  comment says an administrator may still make an account for an invited role by hand.
- **The accounts files** keep `merch` on both platforms, each with a line saying the role is
  invited and the account made by hand all the same. Nothing refuses it: neither the local account
  store, `prepare-accounts`, `provision-accounts` nor the role coverage reads the admission table.
- **The suites under the shop's own table** now run the invitation cases (217 tests in the
  registration plugin, no todo left); `RegistrationByInvitation_Conformance_GWT.res` stays, as
  the table that invites two roles. The local platform's flow tests pass (5).
- **Walked locally**, on the example's platform with an in-memory store: the platform starts under
  the table (its admission check passes); an administrator invites `nora@example.com` as
  `Merchandiser`, the log sender prints the mail with the code, the person completes with it and
  signs in in the `Merchandiser` group. Inviting as `Fulfilment` is refused (*you may not invite
  someone as Fulfilment*), as is `merch` inviting a merchandiser; inviting the address again once
  it holds an account produces no event and no mail.
- **Found:** an invitation sent with no sign-in at all, over the local GraphQL server, is refused
  with *you may not invite someone as Merchandiser*, not with the suite's *an invitation needs
  someone signed in to send it*: the caller there is a principal without roles, not none. The
  refusal is right, its reason less so; left for
  [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite), which settles who sees the door.
- **The deploy check** (`AppSync_VisitorGuards.invitationRefusal`, called from the AWS
  platform's plugin stack): a plugin that invites and lets no visitor sign up is asked only for the
  fingerprint key and the bounded sender, as [INVQ2](#5-open-questions) recommends; one with a
  self-service role is asked the visitors' guards as before, which include both. Tested in
  `AppSync_VisitorGuardsTest`; `AdmissionCheckTest` has a table that only invites, honored without
  a door for visitors.
- **The README** has *How people get an account*: the three ways, the table as the cap, and where
  each door runs (`SignUp` and `CompleteRegistration` on the narrow API, `Invite` on the plugin's
  own API, with its other commands), as the AWS platform routes them today; the walk confirms it.
- **Not run here:** the shell's sign-in page in a browser.

**Left for the walk on the deployed stack:** the `alpha` stack deployed with this table, a
verified SES sender, then the walk above.

### INV2: the door names the roles it may grant

A shell offers the roles as choices: the roles the app's table declares by invitation, which the
platform says beside what it says for signing up ([INVQ5](#5-open-questions)).

- **`Admission` gains two readers:** `invitable(table)` (the roles declared by invitation) and
  `inviters(table)` (every role named in some `Invitation({by})`, once), beside `selfService`.
- **The `selfRegistration` entry gains `invite`**, where a plugin marks the `Invite` door and its
  table declares a role by invitation: the door's mutation, `roles` (the groups of the invitable
  roles, as the deployment maps them: the choices) and `by` (the groups of the inviters: who is
  offered the form). Read off the plugin structure, on both platforms, as `start` and `complete`
  are; on AWS in the file the plugin stack writes.
- **The input stays `array<string>`** on the wire: an app's mutation, its tests and the ledger do
  not change; the translation still refuses a role the inviter may not grant, since a caller need
  not use the form.

**Exit:** the readers' tests; `Platform_SelfRegistrationTest` with an entry under the example's
two tables (choices and inviters for the invitation table, no `invite` for a table that invites
no one); the example's `config.json` written with it locally.

**As built (2026-12-03).** `Admission.invitable` and `Admission.inviters` in the spec, tested in
`AdmissionTest`. `Platform_SelfRegistration.inviteOf` reads the plugin marking `Invite` against
its own table and writes `invite: {mutation, roles, by}` into the entry, as groups; none where the
table invites no one. Both platforms pass it on unchanged, the local one into `config.json`, AWS
into the plugin stack's `self-registration.json`. The example's local `config.json` now carries
`"invite": {"mutation": "Registration_Invite", "roles": ["Merchandiser"], "by": ["Admin"]}`.

### INV3: the door is offered only to those who may invite

- **The door marked `Invite` is gated by the inviters**, derived from the plugin's own table:
  `AllowRoles(inviters(table))`, and `DenyAll` where the table invites no one. It takes the place
  of the rule its spec carries, at the same gate every door has: the local resolver's check
  before `translate`, the deployed API's group directive. A person who may invite no one is
  refused as for any door they may not use; one who may invite to some roles keeps the
  translation's reason for the others. A plugin with no table keeps its spec's rule.
- **The plugin structure's door says the same roles** (`requiredRoles`), so the deploy's role
  coverage check reads the gate as it is.
- A shell hides the form by the entry's `by` ([INV2](#inv2-the-door-names-the-roles-it-may-grant)).

**Exit:** a test that the door's rule follows the table (the inviters, `DenyAll` without an
invited role, the spec's rule without a table); locally, a person outside the inviting roles
refused at the door and an administrator's invitation sent, under the example's table.

**As built (2026-12-03).** `Plugin_Structure.admissionDoorRule` (and `admissionDoorRuleOf`, off a
published structure) gives the door marked `Invite` the rule its plugin's table derives;
`Dcb_Builder.doorPermissionIn` uses it for both the local resolver's gate and the deployed field's
group directive, and the structure's `requiredRoles` for the door include the inviters. Tested in
`PluginStructureAccessTest`. Walked locally on the example: an administrator's invitation is sent;
`merch` and a caller with no sign-in are refused at the door (`Forbidden`); the administrator
asking for `Fulfilment` keeps the translation's reason. That settles the finding under
[INV1](#inv1-an-invitation-on-the-deployed-example) about the caller with no sign-in. The
example's suites (217), its flows (5), the AWS adapter's tests and the local door's tests pass
unchanged.

### INV4: a door to resend and one to withdraw

Two signed-in doors over the ledger's existing commands, gated as
[INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite)'s is and named in the `invite`
entry beside it:

- **`ResendInvitation`** relays `ReissueRegistrationChallenge`; **`WithdrawInvitation`** relays
  `WithdrawRegistration`.
- **Their input is the invitation's id** (the address's fingerprint, which
  [INV5](#inv5-the-open-invitations-view)'s rows carry), so nobody types the address again and the
  address never travels as the key.
- **Only an invitation**, not a visitor's sign-up: the ledger acts only on a pending claim an
  inviter made, and records nothing for another.
- **Who may:** the door carries the caller's roles; the ledger lets them act when they may grant
  one of the invitation's roles ([INVQ3](#5-open-questions)).
- The ledger's cooldown stays as it is: a resend inside it records nothing, and the door says so.

**Exit:** conformance tests for both doors under the example's invitation table; the ledger's
scenarios for an inviter of another role refused; the README's *Inviting someone* without its
*no door yet* sentence.

**As built (2026-12-03).**

- **Two door parts**, `Admission.Resend` and `Admission.Withdraw`, which the doors' specs bind as
  `admissionDoor`. The platform gates them as it gates `Invite`
  ([INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite)), and the `invite` entry names
  their mutations (`resend`, `withdraw`).
- **The ledger's commands gain `mayGrant`**, the roles the inviter may grant, which
  `Invite_Translation.mayGrant` reads off the table (every invited role for an administrator).
  Given, the ledger acts only on a pending invitation granting one of them, and says why not:
  `NotAnInvitation`, `MayNotGrantItsRoles`, `AlreadyJoined`, and for a resend `ResendTooSoon`.
  Without it, a command answers as before.
- **The doors take `{invitation}`**, the id, and relay it as the key.
- **Tests:** `ResendInvitation_Conformance_GWT` and `WithdrawInvitation_Conformance_GWT`, and seven
  scenarios in the ledger's invitation suite; the example's suites run 255 tests (217 before).
- **Walked locally:** a resend inside the minute is refused with `ResendTooSoon`; after it the
  code is mailed again; `merch` is refused at the door; a withdrawal records it, a second one is
  `NotAnInvitation`, and the withdrawn code makes no account.
- **The README** lists the doors, says how the three are gated and what the shell is told, and
  where each door runs on both platforms (the last lines [INV1](#inv1-an-invitation-on-the-deployed-example)
  named).

### INV5: the open invitations view

A view `Invitations`, folded from the ledger's events, one row per address an inviter claimed:

- **Columns:** the address, the roles, who invited, when it was sent, when it expires, and its
  status: *Waiting*, *Expired*, *Joined*, *Withdrawn*.
- **The address is shown** as the `@pii` field it is on `RegistrationInvited`, under the subject
  `emailId`, so erasing the subject empties the row ([INVQ4](#5-open-questions)).
- **Access:** the inviting roles, as [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite);
  its list query is named in the `invite` entry ([INV2](#inv2-the-door-names-the-roles-it-may-grant)).
- **Row actions:** resend and withdraw ([INV4](#inv4-a-door-to-resend-and-one-to-withdraw)), each
  offered only in the states it acts on.
- A visitor's sign-up is not in it: it lists only what inviters did.

**Exit:** the view's scenarios (invited, resent, expired, joined, withdrawn, erased); the example's
schema; the walk of [INV1](#inv1-an-invitation-on-the-deployed-example) extended by the list and a
withdrawal, locally.

**As built (2026-12-03).**

- **The view** `Invitations` (a `StateViewSliceStream`, `Internal`, door part
  `Admission.Invitations`), one row per invitation keyed by its id, the address's fingerprint,
  which the resend and withdraw doors take. `expiresAt` is the time sent plus the invitation's
  code lifetime, a week. A row still *Waiting* past it is lapsed with no event to say so;
  *Expired* is recorded once a new claim replaces it.
- **The ledger's ending events say who invited.** `RegistrationExpired`, `RegistrationWithdrawn`
  and `RegistrationProofAccepted` gain `invitedBy?`, stamped from the invitation they end, beside
  the `RegistrationChallengeReissued` that had it. The view acts only on events that carry it, so a
  visitor's own claim leaves no row and an update never meets a missing row. Without the field the
  view would have had to update a row that might not exist, which the projection refuses.
- **Access:** the platform gates it by the inviters, as
  [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite)'s doors (the view's resolver
  rule on both platforms), and the `invite` entry names it as `list`. Locally a caller who may not
  read it gets an empty page, as every gated view answers there.
- **The address** is copied into the row from the `@pii` field of the event, as other views keep a
  person's details. An event whose subject was already erased gives an empty address. An erasure
  after the row was written reaches it when the view is rebuilt, not before. This is narrower than
  [INVQ4](#5-open-questions)'s recommendation, which assumed a row's field follows its subject.
- **Row actions** are the shell's: the view says the status, and the doors refuse what a status
  does not allow ([INV4](#inv4-a-door-to-resend-and-one-to-withdraw)).
- **Tests:** `Invitations_Conformance_GWT`, seven scenarios: invited, resent, expired, joined,
  withdrawn, erased, a visitor's claim. The ledger's scenarios now expect `invitedBy` on the three
  events. The example's suites run 269 tests.
- **Walked locally:** an administrator's invitation is a *Waiting* row with its expiry; `merch`
  and a caller not signed in read an empty list; after a withdrawal the row is *Withdrawn*, and
  after the invited person completes it is *Joined*; a visitor's sign-up adds no row.

## 4. Order

1. [INV1](#inv1-an-invitation-on-the-deployed-example)'s local part first: no API changes, and
   its answer to [INVQ2](#5-open-questions) shapes what an app on AWS must provide.
2. [INV2](#inv2-the-door-names-the-roles-it-may-grant) and
   [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite) together: one mechanism.
3. [INV4](#inv4-a-door-to-resend-and-one-to-withdraw), then
   [INV5](#inv5-the-open-invitations-view), whose row actions are its doors.
4. **One push, one release, one deploy**, then
   [INV1](#inv1-an-invitation-on-the-deployed-example)'s walk on the deployed stack, extended by
   the choices, the access, the list, a resend and a withdrawal.

*Changed 2026-12-03:* the steps were three releases, each walked; they are one, walked once with
everything in, since the later steps add to what the door publishes and add doors and a view the
same on both platforms, and a fault the walk finds on AWS is most likely in the platform, not in
them.

## 5. Open questions

1. **INVQ1. How does an applied translation say what it publishes?** *Fallen away 2026-12-03 with
   [INVQ5](#5-open-questions): nothing is published by the translation.* The spec's attributes are
   fixed in the package, and `Make(App)` only wraps `translate`. **Recommendation: a translation
   module may export an optional `published` record (`inputChoices` per field, `authorize`), which
   the generator reads where it reads the spec, the applied one winning.** It keeps the spec as
   written for every other door, and an app's own door may use it too. Deriving it in the platform
   from the table instead would give the platform knowledge of one package.
2. **INVQ2. What must a deployed table with no self-service role provide?** `AdmissionCheck`
   requires the person check, the bounded sender, the fingerprint key and the bill alarm for a
   self-service role. **Recommendation: for invitations only, the fingerprint key and the bounded
   sender**, since mail goes out and the address is fingerprinted, but no stranger starts a claim,
   so neither the person check nor the visitors' limit on starting applies. The completion door
   keeps its limit. [INV1](#inv1-an-invitation-on-the-deployed-example) confirms it.
3. **INVQ3. May any inviter resend or withdraw any invitation?** **Recommendation: an inviter who
   may grant one of its roles**, the same rule as sending it; an administrator always may. Only the
   one who sent it would strand an invitation when they leave.
4. **INVQ4. Should the list show the address?** It is personal data, kept today only on the
   ledger's events. **Recommendation: yes**, as a `@pii` field under the address's subject: the
   inviter typed it, the list is useless without it, and erasure already reaches it by the
   subject. A list by fingerprint only would leave the administrator guessing. *Built 2026-12-03
   as a copy in the row, as other views keep a person's details: an erasure reaches it when the
   view is rebuilt ([INV5](#inv5-the-open-invitations-view)).*

5. **INVQ5. How do the choices and the access reach the shell, now that no shell draws the
   `Invite` form at all?** *Decided 2026-12-03: as recommended; the steps above follow it.* Read on 2026-12-03, before
   [INV2](#inv2-the-door-names-the-roles-it-may-grant): an inbound door's definition carries no
   input schema and no `requiredAccess` (`Plugin_Structure.res`, the inbound def), and the
   ledger's `Invite` is `@noApi`, so nothing the platform publishes describes the form the steps
   meant to give choices to. What a shell needs for signing up it reads instead from the
   `selfRegistration` entry the platform writes into `config.json` off the marked doors
   (`Platform_SelfRegistration.res`). Two more things the steps assumed do not hold: the door's
   gate and its mutation's input are read from the static spec (`Spec.authorizationOf`,
   `Spec.externalInputSchema`), on AWS by the command Lambda too, so a value only the applied
   translation knows reaches neither; and a door [INV4](#inv4-a-door-to-resend-and-one-to-withdraw)
   adds would be as invisible as `Invite` is.
   **Recommendation: follow the visitors' doors.** The platform reads the plugin's admission table
   it already carries and writes, beside `start` and `complete`, an `invite` entry: the mutation,
   the groups of the roles one may invite to (the choices) and the groups that invite (who sees
   it), and, with [INV4](#inv4-a-door-to-resend-and-one-to-withdraw) and
   [INV5](#inv5-the-open-invitations-view), the resend and withdraw mutations and the list's
   query. The door marked `Invite` is gated at the transport by those groups, on both platforms,
   derived from the table rather than from its spec, so no translation module says anything new
   and [INVQ1](#5-open-questions) falls away. A published schema per inbound door, which every
   door would gain, is the larger change, and only this one needs it now.

## 6. Later

- A visitor's own *send me a new code* door, over the same ledger command, for a sign-up.
- A sender that stops on its own bounce rate (as
  [DW11](self-registration-is-a-chapter-not-a-trait.md#dw11-a-bounded-mail-sender) leaves open).
- The mail settings change while the app runs ([§6.1](#61-the-mail-settings-change-while-the-app-runs)).

### 6.1 The mail settings change while the app runs

*Added 2026-12-03, from preparing the deployed walk.*

**Today** the sender is read once, at deploy. `platform:messagingEmailSender` (or
`REVENTLESS_MESSAGING_EMAIL_SENDER`) becomes an SES identity for that one address
(`Capability_Messaging_Ses`). The platform stack exports it, and each plugin's Lambdas receive it
as `MESSAGING_EMAIL_SENDER`. Their permission to send names that identity
(`Util_SesPolicy_Runtime`). Changing the address, its display name, or `ses` against `log` means
editing the stack's config and deploying again. An operator cannot stop the mail during an
incident without a deploy.

**Why it is not a plain setting:** an address is not just a string. SES must hold a verified
identity for it, and the senders' permission names that identity. A new address at run time
needs a new identity, a confirmation clicked in its inbox, and a wider permission.

**Three ways:**

- **A deploy in one step.** The settings stay deploy-time; an admin action writes the config and
  starts the deploy. Least new machinery, but every change waits for a deploy and needs the
  rights to make one.
- **Settings in Parameter Store, any address.** The sender, its display name, sending on or off
  and the daily mail cap move to an SSM parameter. The mailer reads it through a short cache, and
  an admin-only mutation on the platform API writes it. A new address is taken in two phases: the
  door creates its identity (SESv2 `CreateEmailIdentity`) and answers *waiting for confirmation*;
  the mailer keeps the old sender until `GetEmailIdentity` says the new one is verified. The
  platform's role then may create identities and send as any identity in the account.
- **A domain verified at deploy, settings within it at run time.** The deploy verifies a domain
  as the identity, with its DKIM records in DNS. Any address at the domain then sends without a
  confirmation of its own, and the senders' permission names that one domain. What changes while
  the app runs is only settings: the address at the domain, the display name, on or off, the
  daily cap. They sit in Parameter Store behind an admin door, as above, with no verification
  step and no wider permission. A domain with DKIM also passes the receiving side's DMARC check,
  where a free-mail sender sent through SES often lands in spam or is refused.

**Recommendation: the domain verified at deploy, and the settings within it at run time.** The
domain is infrastructure: it needs DNS records and changes rarely, so it belongs in the deploy.
What an operator wants to change while the app runs needs no verification, so it becomes a
setting. The switch to stop the mail is worth it on its own: an incident, or a bounce rate
climbing (the sender above that stops by itself would use the same switch), no longer waits for a
deploy. The single-address identity stays for a stack without a domain, set at deploy as today.
Addresses verified at run time are left out until an operator who cannot set DNS records needs
them.

**Scope:** separate from this plan's steps. The deployed walk of
[INV1](#inv1-an-invitation-on-the-deployed-example) uses the stack's config as it is.

**Open, for when it is planned:** where the admin door lives (the platform API, beside the
registration policy), what it answers while the domain is still pending, and whether the local
platform keeps the same settings in its own store so both behave alike.
