# The registration package and its adopters: the ledger, its scenarios, and what a new version asks of an app

> **Status:** Analysis. Written 2026-11-28, read against the code on `alpha` the same day.
> **Built the same day** by [the-registration-package-carries-its-scenarios.md](../plans/done/the-registration-package-carries-its-scenarios.md):
> [RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package) (all 100 scenarios ship
> as suites in the package's `conformance/`, and count in every adopting plugin's lifecycle model),
> [RGA2](#62-rga2-registration-joins-the-packed-install-check), and the README half of
> [RGA5](#65-rga5-an-example-run-in-plain-words). It started from a review of the `Registrations` slice as an adopting application uses
> it. The slice read as eight commands and eleven events with no visible link between most of
> them, and the application had no scenario to show the link.
>
> **Questions and short answers:**
>
> 1. *Is there no relation between the slice's commands and its events?* **There is a full one;
>    the review couldn't see it.** In `decide`, every command records known events under known
>    stages ([§3](#3-the-ledger-command-by-command)). The scenarios that pin each pairing live in
>    the example host, not in the package, so an adopting application has none of them
>    ([§4](#4-where-the-scenarios-live)).
> 2. *Should the `Registrations` slice be split, to make it easier to read?* **Not now.** All eight
>    commands decide on one stage of one address, and three slices would each repeat that stage.
>    Write the pairing down instead (the table in [§3](#3-the-ledger-command-by-command)), ship the
>    scenarios ([RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package)), and
>    revisit if the ledger grows ([RGQ1](#7-open-questions), with the costs in
>    [§5](#5-what-splitting-the-slice-would-cost)).
> 3. *How is the package developed, refactored and maintained on its own?* **Against the example
>    host, which builds from the source.** The host's scenarios, lifecycle model, DCB scope golden
>    and GraphQL goldens move with every change, in the same commit. Missing: a check that the
>    package installs from its tarball, and a record of what each change asks of an adopter
>    ([§4](#4-where-the-scenarios-live), [RGA2](#62-rga2-registration-joins-the-packed-install-check),
>    [RGA4](#64-rga4-a-surface-check-before-publishing)).
> 4. *What does a new version ask of an adopting application, and how does the application know it
>    still works?* **A pin, a regeneration and refreshed goldens; the tests are the weak part.** The
>    package's scenarios never run against the application's own table
>    ([RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package)). Its changelog
>    doesn't say which versions changed anything
>    ([RGA4](#64-rga4-a-surface-check-before-publishing)). See
>    [§6](#6-proposals) and the upgrade steps in [§4.3](#43-an-adopting-application-moving-to-a-new-version).
> 5. *What should the package say about itself, for a first adoption?* **What it answers, what it
>    asks, what to list and what it runs on**, in its `package.json`
>    ([RGA3](#63-rga3-the-package-describes-its-adoption)), plus an example run in plain words
>    ([RGA5](#65-rga5-an-example-run-in-plain-words)).
> 6. *Does an adopted package get a plugin of its own?* **Yes, by default**, as the example does
>    ([RGQ3](#7-open-questions)).
>
> **Relates to:**
> [self-registration-is-a-chapter-not-a-trait.md](../plans/self-registration-is-a-chapter-not-a-trait.md)
> (*the registration plan*), whose step
> [R4](../plans/self-registration-is-a-chapter-not-a-trait.md#r4-the-chapter-is-published-as-a-library-of-slices)
> published the package and kept its scenarios in the host;
> [trait-contact-verification.md](../plans/trait-contact-verification.md), whose challenge rules the
> package carries a copy of.
>
> **Ids:** **RGA** (*registration package, action*) numbers the proposals, RGA1 to RGA5; **RGQ**
> numbers the open questions, RGQ1 to RGQ3.

---

## 1. In plain words

`@reventlessdev/reventless-registration` lets a person sign up for an application. They give an
email address, get a code, type it back, and only then get an account. An application uses it by
listing the package in one of its plugins and supplying its roles and its admission table: which
roles a person may take by signing up, which by invitation.

The package works. The trouble is on the edges. Everything that shows *how* it works (which
command records which event, what happens to a code typed wrong three times) is written as
scenarios, and those scenarios live in one example application. An application that adopts the
package gets the slices and none of the explanation. When it moves to a newer version, nothing
runs the package's rules against its own table, and nothing tells it which of the versions in
between changed anything.

This analysis looks at the package's main slice, says what it would cost to split it, and proposes
how the package can carry its scenarios and its description with it.

## 2. The package

[reventless/registration](../../reventless/registration) has one chapter, *Registration*:

| Folder | Components |
|---|---|
| `StateChange/` | [`Registrations`](../../reventless/registration/src/Registration/StateChange/Registrations.res) (the ledger), `RegistrationPolicy` |
| `InboundTranslation/` | `SignUp`, `CompleteRegistration`, the two doors a visitor reaches |
| `OutboundTranslation/` | `SendRegistrationChallenge`, `CreateRegisteredPrincipal` |
| `StateViewStream/` | `RegistrationWindows` |

Three bodies are functors over `Reventless.Admission.Declaration`, the application's table:
[`Registrations_Decision`](../../reventless/registration/src/Registration/StateChange/Registrations_Decision.res),
`RegistrationPolicy_Decision` and `SignUp_Translation`. Until an application applies them, there
is no decision to run.

The package ships no tests. Its scenarios are in the example host,
[examples/online-shop-hybrid/registration](../../examples/online-shop-hybrid/registration). That
host is a plugin holding only `Roles.res`, `Admission.res`, the `slicesFrom` list, and the
generated `Plugin.res` and `LifecycleModel.res`. It depends on the package through the workspace,
so it always builds against the current source.

## 3. The ledger, command by command

`Registrations` keeps one claim per address, keyed by `emailId` (the address's keyed fingerprint).
Its state is a **stage**:

- **Unclaimed**: nobody holds the address.
- **Pending**: a claim was made, by a visitor or by an inviter. It may have a code out, and it
  counts wrong attempts.
- **Verified**: the proof settled; the account is being made.
- **Completed**: the account exists.

Beside the stage, the ledger reads the policy's `RegistrationOpened` and `RegistrationClosed` for
the role asked for.

| Command | Reached by | Records | Under |
|---|---|---|---|
| `Register` | the sign-up door | `RegistrationRequested` | Unclaimed, and the policy admits the role |
| | | `RegistrationExpired` + `RegistrationRequested` | Pending, but the claim has lapsed |
| | | `RegistrationAttemptedOnTakenAddress` | Completed, at most once an hour |
| | | nothing | closed policy, Verified, a Pending claim still holding |
| `Invite` | an invitation door the application provides | `RegistrationInvited` | Unclaimed |
| | | `RegistrationExpired` + `RegistrationInvited` | Pending, lapsed |
| | | error `NotByInvitation` / `NoRoleToGrant` | a role not declared by invitation / no role |
| `IssueRegistrationChallenge` | the challenge sender | `RegistrationChallengeIssued` | Pending with no open code |
| `ReissueRegistrationChallenge` | a door for "send me a new code" | `RegistrationChallengeReissued` | Pending, a code out, past the resend cooldown |
| `SubmitRegistrationProof` | the completion door | `RegistrationProofAccepted` | Pending, the proof matches, in time, attempts left |
| | | `RegistrationProofRefused` | Pending, any of those fails |
| `RecordRegistrationCompleted` | the account creator | `RegistrationCompleted` | Verified |
| `WithdrawRegistration` | an administrator | `RegistrationWithdrawn` | Pending |
| `ReleaseRegistration` | the erasure workflow | `RegistrationReleased` | Completed |

Every other case records nothing and answers `Ok`, so a door relayed for an anonymous caller can't
be used to learn whether an address is registered.

Two things in the table make the slice harder to read than it needs to be:

- **`RegistrationExpired` is recorded by two commands**, `Register` and `Invite`, always as the
  first of a pair. It is the only event that two commands share.
- **No event or command name says which stage it belongs to**, apart from *Challenge*. A reader has
  to rebuild the stages from `evolve`.

Neither is a defect, and both are cheaper to fix by writing the table down (in the package's
README, from [RGA5](#65-rga5-an-example-run-in-plain-words)) than by restructuring the slice.

## 4. Where the scenarios live

### 4.1 What the example host proves

The host's `tests/Registration/StateChange/` holds `Registrations_GWT` (41 scenarios) and
`RegistrationsByInvitation_GWT` (9, the same slice under a table with a role by invitation).
**Every command has at least one scenario**, so every row of [§3](#3-the-ledger-command-by-command)
is pinned. The host's goldens move with any change to the package:

- `LifecycleModel.res`, checked by `check:lifecycle`;
- `examples/online-shop-hybrid/schema/dcb-scope.json`, checked by `check:dcb-scope`;
- the GraphQL goldens, checked by `check:graphql`;
- the generated `tests/DcbBoundary_GWT.res`.

A refactor that moves a partition, a door or a lifecycle edge fails one of them until it is
refreshed in the same commit. For working on the package on its own, the host is the right place,
and it already works.

### 4.2 What an adopting application gets

The slices, and none of the scenarios. Its own scenarios cover the package only where they
happen to cross it. An application that wants the package's rules tested copies the scenario files,
and the copies then stay at the version they were copied from. Its `LifecycleModel.res` names no
registration command, because the lifecycle model is harvested from the application's own
scenarios.

### 4.3 An adopting application moving to a new version

What it takes today:

1. Bump the pin of `@reventlessdev/reventless-registration` and install.
2. Regenerate each plugin that lists the package (`generate-plugin`). The root build does not run
   each plugin's `prebuild`, so this is a separate step.
3. Refresh the goldens: `check:lifecycle:update`, `check:dcb-scope:update`, the GraphQL goldens.
   Their diff is the review of what the new version does to the application.
4. Run the application's scenarios and its generated `DcbBoundary_GWT`.
5. Walk sign-up and completion on the local platform.

Two things are missing:

- **The package's rules against this application's table.** Nothing runs them
  ([RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package)).
- **Which versions mattered.** The package's version moves with every release of the framework.
  Between `1.0.0-alpha.38` and `1.0.0-alpha.49`, five commits changed the package:
  - a self-service role starting open or closed, per platform;
  - the shell being told how a role starts;
  - a daily cap on registration mail;
  - a check that a sign-up comes from a person;
  - visitor requests counted in a view for operators.

  The other six versions say "Version bump only". None of the five says whether an adopter must do
  anything ([RGA4](#64-rga4-a-surface-check-before-publishing)).

## 5. What splitting the slice would cost

One way to make the ledger easier to read is three slices by stage: *Claim* (`Register`,
`Invite`), *Challenge* (issue, reissue, submit proof) and *Settle* (record completed, withdraw,
release). All three would read the same events by `emailId`, so "one address, one registration"
still holds.

| What changes | For whom | What it costs |
|---|---|---|
| Event names and payloads | stored events | nothing, **if kept as they are**: which slice records an event is not stored with it |
| Slice names, command names | the GraphQL mutations | all `@noApi` and reached only through the package's own doors, so no client calls them; every adopter's GraphQL golden moves |
| Partition per slice | the DCB scope golden | moves, in the example and in every adopter |
| `LifecycleModel` | every adopter | `check:lifecycle:update` |
| `evolve` | the package | written once in a shared module, read by three slices; or repeated |
| `RegistrationExpired` | the package | stays recorded by one slice only: *Claim* |
| `Declaration` | every adopter | unchanged |

The gain: each slice is smaller, and each command sits beside the events that belong to its stage.
The loss: the stage is one machine, and three slices each read all of it. A change to the stage
(a fifth stage, a new way to lapse) then touches three deciders instead of one.

## 6. Proposals

Numbered RGA1 to RGA5.

### 6.1 RGA1: the scenarios that hold for any table ship with the package

Split the host's scenarios in two:

- Those that hold for **any** table (a wrong code is refused, a lapsed claim can be taken over,
  a closed role sends nothing) move into the package as a conformance suite. It is written as a
  functor over the `Declaration`, as `traits/` already write theirs.
- Those that need the example's own table stay in the host.

An adopting application then runs the suite against its own table with a single test file:
`include ReventlessRegistration.Conformance.Make(Admission)`. This makes the upgrade's tests real
([§4.3](#43-an-adopting-application-moving-to-a-new-version)) and ends the copies. The package's
`files` list gains the suite's sources, and its `devDependencies` the GWT harness.

### 6.2 RGA2: registration joins the packed-install check

`check:traits` ([check-trait-pack.mjs](../../scripts/check-trait-pack.mjs)) packs each package
under `traits/` and builds its specimen host from the tarball, not the workspace link. Add
`reventless/registration` with the example host as its specimen. That proves the `files` list
holds everything an adopter compiles (`i18n/*.json`, the `.model.json` files, the suite of
[RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package)), which today only an
adopter would find out.

### 6.3 RGA3: the package describes its adoption

`package.json` gains a `reventless` section saying:

- **`answers`**: the need, in plain words ("a person signs up themselves with their email address");
- **`slicesFrom`**: what an adopting plugin lists, with its `with` (`"Admission"`);
- **`declaration`**: what the application must supply (`Reventless.Admission.Declaration`);
- **`needs`**: the platform capabilities it runs on (messaging, an identity provider), the way
  address geocoding exports `capabilityNeeds`;
- **`specimenHost`**: the example host's path, read by `check:traits` instead of the list in
  the script.

`generate-plugin` can check a plugin's `slicesFrom` entry against it: a missing `with` would be
reported by the package's own words rather than the generator's.

### 6.4 RGA4: a surface check before publishing

A script, `check:package-surface`, compares the package's `*.model.json` files and the example
host's structure between the last published version and the source. It reports what was added,
removed or renamed, in three groups:

- **needs nothing**;
- **needs a regenerate** (a slice renamed, a partition moved);
- **needs the adopter** (a new `Declaration` field, a door renamed, an event's payload changed).

A change to an event's payload is flagged, since it touches events already stored. CI runs it,
and the commit that changes the package carries its result in the message body, so the changelog
says what an adopter must do.

The `*.model.json` files are build output, written beside each spec by a build under
`REVENTLESS_EMIT_SIDECAR`, and the tarball does not carry them. The published side is therefore
compared by building the published version's sources, which the tarball does carry, with that
flag.

### 6.5 RGA5: an example run in plain words

The package's README gains the table of [§3](#3-the-ledger-command-by-command) and one example
run, told with named roles: *a visitor* gives their address, gets a code, types it wrong once,
then right, and has an account. Keep it as data beside the package as well (`example-run.json`,
with the roles named in a cast), so a document generator or any other reader can retell it with
an application's own roles.

## 7. Open questions

Numbered RGQ1 to RGQ3.

**RGQ1.** Should `Registrations` be split by stage ([§5](#5-what-splitting-the-slice-would-cost))?

**Recommendation:** not now. The eight commands decide on one stage machine, and the split
multiplies it by three for a gain in reading that the table of
[§3](#3-the-ledger-command-by-command) and the shipped scenarios of
[RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package) give more cheaply.
Revisit if a ninth command arrives, or if one stage's commands start needing reads the others
don't. Either would make the slice two boundaries in one file.

**RGQ2.** Which scenarios count as "for any table"?

**Recommendation:** those whose table can be any table that declares one self-service role and one
by invitation. The suite then takes the roles from the application's `Declaration`, picking one of
each kind, and skips the invitation scenarios when the table has none. Revisit if more than a
handful of scenarios need a specific table, which would mean the rules depend on the table more
than the package says.

**RGQ3.** Does an adopting application list the package in a plugin of its own, or in a plugin
that already has its own slices?

**Recommendation:** a plugin of its own, as the example host does. The package's slices then stay
one unit an application doesn't edit, its scenarios and goldens sit beside nothing else, and an
upgrade touches one plugin. The admission table moves with it, since the plugin holding the
table is the one that lists the package. Revisit if an application needs its own slices to decide
together with the ledger in one consistency boundary, which only a shared plugin allows. Say so in
the [plugin component page](../../packages/doc/docs-app/components/plugin.md) where `slicesFrom`
is documented.

## 8. Order of work

1. [RGA2](#62-rga2-registration-joins-the-packed-install-check): small, and it protects everything
   after it.
2. [RGA1](#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package), deciding
   [RGQ2](#7-open-questions) on the way.
3. [RGA5](#65-rga5-an-example-run-in-plain-words): the README's table now, the data file with
   [RGA3](#63-rga3-the-package-describes-its-adoption).
4. [RGA3](#63-rga3-the-package-describes-its-adoption), then
   [RGA4](#64-rga4-a-surface-check-before-publishing) before the next change to the package's
   surface.
5. [RGQ1](#7-open-questions) and [RGQ3](#7-open-questions) stay open until something changes
   the answer.
