# Plan: an invitation is sent from a deployed app, offered to those who may send it, and can be resent, withdrawn and listed

**Date:** 2026-12-03<br/>
**Status:** 🚧 [INV1](#inv1-an-invitation-on-the-deployed-example)'s local part built 2026-12-03; its walk on the deployed stack is next.<br/>
**Repos:** `reventless-core`; one check in `reventless-ui` ([INV2](#inv2-the-door-names-the-roles-it-may-grant)).<br/>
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
>   [INV5](#inv5-the-open-invitations-view)); the `Invite` door keeps its input, and what it
>   publishes gains its choices and its access ([INV2](#inv2-the-door-names-the-roles-it-may-grant),
>   [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite)).
> - *How does a packaged door learn the app's roles?* **From the functor it is already applied
>   through.** `Make(App)` has the table; today it only wraps `translate`. A translation module may
>   also say what it publishes: its input's choices and its access
>   ([INVQ1](#5-open-questions)).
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

The form asks for the roles as a list of choices: the roles the app's table declares by
invitation, each in the app's word for it.

- **`Admission` gains two readers:** `invitable(table)` (the roles declared by invitation) and
  `inviters(table)` (every role named in some `Invitation({by})`), beside `selfService`.
- **The applied door publishes the choices.** `Invite_Translation.Make(App)` says that its input's
  `roles` items are one of `invitable(App.table)`; the published input schema carries
  `{type: array, items: {enum: [...]}}`, the shape the UI kit already draws as a box per member.
  How a translation module says it is [INVQ1](#5-open-questions).
- **The input stays `array<string>`** on the wire: an app's mutation, its tests and the ledger do
  not change; the translation still refuses a role it may not grant, since a caller need not use
  the form.
- **The UI kit is checked, not changed**, unless the check fails: that the box for each role reads
  the app's word for the role, as the sign-in page and the account menu do.

**Exit:** a test of the published schema under the example's two tables (choices for the
invitation table, none for the other); the example's GraphQL schema regenerated; the UI kit's
form shown the schema in its story.

### INV3: the door is offered only to those who may invite

- **The applied door publishes its access:** `AllowRoles(inviters(App.table))`, and `DenyAll`
  where the table declares no role by invitation. The platform enforces it before `translate`,
  as for any door, so a person who may invite no one is refused without a reason, as for any
  door they may not use; one who may invite to some roles keeps the translation's reason for the
  others.
- **An inbound door publishes `requiredAccess`** in its definition, as commands, read models and
  views do, so the UI kit hides the form from everyone else under its `Hide` policy.
- Same mechanism as [INV2](#inv2-the-door-names-the-roles-it-may-grant) ([INVQ1](#5-open-questions)).

**Exit:** a test that a caller outside the inviting roles is refused at the door and that the
door's definition carries the inviting roles' groups; the example's two tables again.

### INV4: a door to resend and one to withdraw

Two signed-in doors over the ledger's existing commands, offered as
[INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite)'s is:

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

### INV5: the open invitations view

A view `Invitations`, folded from the ledger's events, one row per address an inviter claimed:

- **Columns:** the address, the roles, who invited, when it was sent, when it expires, and its
  status: *Waiting*, *Expired*, *Joined*, *Withdrawn*.
- **The address is shown** as the `@pii` field it is on `RegistrationInvited`, under the subject
  `emailId`, so erasing the subject empties the row ([INVQ4](#5-open-questions)).
- **Access:** the inviting roles, as [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite).
- **Row actions:** resend and withdraw ([INV4](#inv4-a-door-to-resend-and-one-to-withdraw)), each
  offered only in the states it acts on, as the UI kit's row actions honour a row's state.
- A visitor's sign-up is not in it: it lists only what inviters did.

**Exit:** the view's scenarios (invited, resent, expired, joined, withdrawn, erased); the example's
schema; the walk of [INV1](#inv1-an-invitation-on-the-deployed-example) extended by the list and a
withdrawal, locally.

## 4. Order

1. [INV1](#inv1-an-invitation-on-the-deployed-example) first: no API changes, and its answer to
   [INVQ2](#5-open-questions) shapes what an app on AWS must provide.
2. [INV2](#inv2-the-door-names-the-roles-it-may-grant) and
   [INV3](#inv3-the-door-is-offered-only-to-those-who-may-invite) together: one mechanism, one
   release.
3. [INV4](#inv4-a-door-to-resend-and-one-to-withdraw), then
   [INV5](#inv5-the-open-invitations-view), whose row actions are its doors; one release.

## 5. Open questions

1. **INVQ1. How does an applied translation say what it publishes?** The spec's attributes are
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
   subject. A list by fingerprint only would leave the administrator guessing.

## 6. Later

- A visitor's own *send me a new code* door, over the same ledger command, for a sign-up.
- A sender that stops on its own bounce rate (as
  [DW11](self-registration-is-a-chapter-not-a-trait.md#dw11-a-bounded-mail-sender) leaves open).
