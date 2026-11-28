# Plan: the registration package carries its scenarios

> **Status:** ✅ Done 2026-11-28. [RGP1](#rgp1-registration-joins-the-packed-install-check) to [RGP9](#rgp9-done) built the same day; [RGPQ3](#5-open-questions) decided by the author (A). The suite first ships in the release after `1.0.0-alpha.49`. From
> [the registration package analysis](../../analysis/the-registration-package-and-its-adopters.md)
> (*the analysis*): its proposals
> [RGA1](../../analysis/the-registration-package-and-its-adopters.md#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package),
> [RGA2](../../analysis/the-registration-package-and-its-adopters.md#62-rga2-registration-joins-the-packed-install-check)
> and the README half of
> [RGA5](../../analysis/the-registration-package-and-its-adopters.md#65-rga5-an-example-run-in-plain-words).
>
> **Questions and short answers:**
>
> 1. *What does this plan change?* **Where the package's rules are proven.** The scenarios that
>    hold for any admission table move from the example host into the package, as a conformance
>    suite an adopting application runs against its own table. The package is checked from its
>    tarball, and its README says what each command records ([§4](#4-steps)).
> 2. *Is the `Registrations` slice split?* **No.** The analysis recommends against it for now
>    ([RGPD1](#3-decisions)).
> 3. *What could go wrong?* **Two things, both tried first in a short spike
>    ([RGP3](#4-steps)):**
>    - the plugin generator refuses a package that provides anything but slices, so a suite in
>      `src/` could break every adopter;
>    - the lifecycle model is harvested from the `.gwt.json` sidecars the PPX writes beside a
>      scenario file, so a suite pulled in with one `include` could take every lifecycle edge
>      away from the host.
> 4. *What does an adopting application do?* **Add one test file**, after it moves to the version
>    that ships the suite ([RGP8](#4-steps)).
>
> **Repos:** `reventless-core` only.
>
> **Ids:** **RGP** (*registration package plan*) numbers the steps, RGP1 to RGP9; **RGPD** the
> decisions; **RGPQ** the open questions.

---

## 1. In plain words

The registration package's rules are written as 100 scenarios: "a wrong code is refused", "a
closed role sends nothing", "an invited address can't be taken by a visitor". They all live in one
example application, against that application's table of roles. An application that adopts the
package gets the slices but not one of these scenarios. So nothing checks that the package
behaves under *its* roles, and nothing checks it again after an upgrade.

This plan moves the scenarios that don't depend on a particular table into the package, as a
suite an application runs with one line. It also proves the package installs from the tarball an
adopter receives, and writes down in the README what each command records.

## 2. What there is today

- **The package**, [reventless/registration](../../../reventless/registration). It ships no tests.
  Its `files` list is `src/**`, `i18n/*.json`, `rescript.json` and the README.
- **The example host**,
  [examples/online-shop-hybrid/registration](../../../examples/online-shop-hybrid/registration). It
  depends on the package through the workspace and holds every scenario. Counted from the PPX's
  sidecars:

  | File | Scenarios |
  |---|---|
  | `StateChange/Registrations_GWT` | 41 |
  | `StateChange/RegistrationsByInvitation_GWT` | 9 (the same slice under a table with a role by invitation) |
  | `StateChange/RegistrationPolicy_GWT` | 10 |
  | `InboundTranslation/SignUp_GWT` | 11 |
  | `InboundTranslation/CompleteRegistration_GWT` | 4 |
  | `OutboundTranslation/SendRegistrationChallenge_GWT` | 16 |
  | `OutboundTranslation/CreateRegisteredPrincipal_GWT` | 6 |
  | `StateViewStream/RegistrationWindows_GWT` | 3 |
  | **Total** | **100** |

- **The model to follow.** Address geocoding ships
  [`AddressGeocoding_Conformance`](../../../traits/address-geocoding/src/AddressGeocoding_Conformance.res):
  a functor `Make(B: Binding)` in the package's `src/`, with `reventless-gwt` as a dependency and
  a `suiteName` that `certify-trait` reads. Its host includes it with one line.
- **The packed-install check**, [check-trait-pack.mjs](../../../scripts/check-trait-pack.mjs)
  (`check:traits`), lists the packages under `traits/` with their specimen hosts. Registration is
  not one of them.
- **The two constraints** of [§1](#1-in-plain-words)'s questions:
  - `generate-plugin` refuses a `slicesFrom` package that provides anything but slices
    ([the registration plan's R1](../self-registration-is-a-chapter-not-a-trait.md#r1-a-plugin-lists-slices-an-installed-package-provides));
  - `check:lifecycle` harvests the sidecars the PPX writes beside each scenario file (gitignored
    `*.gwt.json`).

## 3. Decisions

| Id | Decision |
|---|---|
| RGPD1 | **`Registrations` stays one slice.** The analysis's [RGQ1](../../analysis/the-registration-package-and-its-adopters.md#7-open-questions): eight commands decide on one stage machine; the README table gives the readability a split would. |
| RGPD2 | **A scenario belongs to the suite when it holds for any table that declares one self-service role and, for the invitation cases, one role by invitation.** The suite takes those roles from the application's `Declaration` and skips the invitation cases when the table has none (the analysis's [RGQ2](../../analysis/the-registration-package-and-its-adopters.md#7-open-questions)). |
| RGPD3 | **The suite is a functor over `Reventless.Admission.Declaration`**, one per component, with a `suiteName` per component, as address geocoding's is. Fixtures that need a role read it from the table, never by the example's names. |
| RGPD4 | **The host keeps what is the example's own**: scenarios that name the shop's roles on purpose, or check the shop's mail wording. |
| RGPD5 | **No scenario is lost.** Every step that moves scenarios shows the host's total before and after: suite plus remaining equals 100. |
| RGPD6 | **One commit per step**, each passing on its own. The plan moves to `done/` in the last one. |

## 4. Steps

Numbered RGP1 to RGP9.

### RGP1: registration joins the packed-install check

Add `reventless/registration` to `check-trait-pack.mjs` with the example host as its specimen and
no graft. The check packs the package, installs the tarball beside a copy of the host, and builds
and tests the host from it.

**Exit:** `pnpm run check:traits` passes. Removing `i18n/*.json` from `files` makes it fail.

**As built 2026-11-28.** The entry is `slices: {tests: "tests"}`, a kind of its own beside the
grafts. It skips the trait manifest, which needs a scaffold emitter. After building the host from
the tarball, it:

- checks that every file the package tracks in git, apart from `CHANGELOG.md`, reached the tarball;
- reruns `generate` and requires `Plugin.res` to come out byte-identical, which proves the
  generator finds the slices in the installed package;
- rebuilds, and runs the host's scenarios: 9 suites, 101 tests (the 100 scenarios and the
  boundary test).

The exit as first written did not hold. With `i18n/*.json` removed from `files`, the build and
the scenarios still passed: the catalogue is read by a deployment, not by the build or a
scenario. The tracked-files check is what catches it now: `the tarball lacks tracked files:
i18n/en.json`. The script also takes the entries to check as arguments
(`node scripts/check-trait-pack.mjs reventless/registration`). The full check passes for all
four entries.

### RGP2: the README says what each command records

The package's README gains the stage list and the command-by-command table from
[§3 of the analysis](../../analysis/the-registration-package-and-its-adopters.md#3-the-ledger-command-by-command),
plus one example run in plain words: a visitor gives their address, gets a code, types it wrong
once, then right, and has an account.

**Exit:** every arm of `Registrations_Decision.decide` has its row, read against the source. The
example run matches a scenario of the host step by step.

**As built 2026-11-28.** The README gains *The ledger* (the four stages and the table) and *An
example run*, read against `decide` and the e-mail policy: five attempts, a code that holds a day,
a one-minute resend cooldown. No single scenario runs "wrong once, then right", since each scenario
is one command. So each of the run's five steps names the scenario that pins it instead.

### RGP3: a spike, one scenario through the whole path

Move **one** scenario of `Registrations_GWT` (a wrong code is refused) into a
`Registrations_Conformance.Make(App)` in the package, and include it from the host. Then answer
three questions in this plan:

1. Where can the suite live so that `generate-plugin` still accepts the package? Try `src/`
   first; if it is refused, a second source folder `conformance/`
   ([RGPQ1](#5-open-questions)).
2. Does the PPX write a sidecar for a scenario inside the functor, and where?
3. Does `check:lifecycle` still produce the same `LifecycleModel.res` for the host?

**Exit:** the three answers written under this step. If question 3's answer is no, [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so) is
needed; otherwise it is dropped. The spike's code is either kept as the start of [RGP5](#rgp5-the-suite-is-written-and-the-host-includes-it) or reverted.

**Answered 2026-11-28, from the code; no spike code was needed:**

1. **In `src/`, outside a component-kind folder.** `Discovery.walkDir` classifies a file only
   under `StateChange/`, `InboundTranslation/` and the other kind folders. A file in
   `src/Conformance/` is never seen as a component, so `Packaged.scan` does not refuse the package.
2. **No sidecar is written for a scenario inside the functor.** `SidecarEmit.describe_of_item`
   reads only top-level `describe(…)` calls, in a file whose stem ends `_GWT`. A suite inside
   `module Make = (App) => {…}` names nothing the PPX reads. `ScenarioRecorder` (in
   `reventless-gwt`) records such a suite, but only while its tests run under
   `REVENTLESS_EMIT_SIDECAR`.
3. **The harvest would lose them.** `check-lifecycle` reads compile-time sidecars by design, and
   CI runs it with `--reuse-sidecars` straight after the build, before any test has run. Moving
   `Registrations`' decision scenarios into a suite would take their edges out of the host's
   `LifecycleModel.res`.

So [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so) as written
is not enough: no sidecar exists in the package for it to read. How the suite's scenarios reach
the harvest is [RGPQ3](#5-open-questions), for the author to decide before
[RGP4](#rgp4-each-scenario-sorted).

### RGP4: each scenario sorted

Sort the 100 scenarios by [RGPD2](#3-decisions) into *suite* and *host*, in a table added to this
plan, with the reason for every *host* entry.

**Exit:** the table, with suite and host adding up to 100.

**As built 2026-11-28.** Every one of the 100 holds for any table, given a role of the kind it
names, so all moved and the host keeps none of them. [RGPD2](#3-decisions) is refined in one way:
a scenario needs a kind of role, and a table without that kind lists it as a `todo` naming why,
rather than running it.

| Needs | Scenarios |
|---|---|
| a self-service role | the ledger's sign-up cases (39), the policy (9) |
| a declared role that is not self-service | "a role no visitor may have records nothing", "a role that is not self-service is refused on a deployment that starts open", "a role not declared self-service cannot be opened" |
| a role by invitation | the 9 invitation cases (two also need a self-service role) |
| exactly one self-service role | "a sign-up naming no role asks for the one self-service role" |
| no table at all | the view (3), both doors' other cases (14), the account creator (6), the mail sender (16) |

Two scenarios changed what they name, not what they check:

- "a role the app does not declare by invitation is refused to an inviter" invites the self-service
  role, which no table declares by invitation, where it named the shop's provisioned one;
- the sign-up door's cases name their role, so they hold for a table with several self-service
  roles. Only the one scenario that is about leaving it out does not.

The host keeps `DcbBoundary_GWT` and `Flow`, which the generator writes.

### RGP5: the suite is written and the host includes it

For each component, write `<Component>_Conformance.Make(App)` in the package where [RGP3](#rgp3-a-spike-one-scenario-through-the-whole-path) decided,
from the scenarios [RGP4](#rgp4-each-scenario-sorted) sorted into the suite. In the host, each `_GWT` file keeps its *host*
scenarios and includes the suite. Fixtures read roles from `App.table`. The package's
`package.json` gains `reventless-gwt` and lists the suite's sources in `files`.

**Exit:**
- the host's total is still 100;
- `LifecycleModel.res`, the DCB scope golden and the GraphQL goldens are unchanged, or [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so) is
  what brings them back;
- the package compiles with no application module in reach;
- `check:traits` passes.

**As built 2026-11-28.** Eight suites under `reventless/registration/conformance/Registration/`,
one per component, mirroring the host's folders, and `Registration_Conformance_Examples` for the
values they share. Each is `Make(App)`. A scenario needing a kind of role rebinds `test` to
`needing([…])` inside its `describe`, which the PPX reads through. The host's eight scenario
files and `Registration_Examples` are gone. `tests/Registration_Conformance_GWT.res` applies the
eight suites to the shop's `Admission`, one `module … = …Make(Admission)` line each.

- The package's sidecars hold all 100 scenarios: 41, 9, 10, 3, 11, 4, 6 and 16.
- `check:lifecycle`, `check:dcb-scope` and `test:projects` pass, and `LifecycleModel.res`
  and the golden do not move.
- `check:traits` runs them from the tarball: 192 pass, 9 todo.
- **Found on the way:** `ScenarioRecorder` writes a *recorded* sidecar beside the host's
  including file during a plain test run, which repeated the ledger's 41 scenarios.
  `CheckLifecycleModel.withoutRecordedTwice` drops a recorded corpus when the PPX wrote one for
  the same component, with three tests in `CheckLifecycleModelTest`.

### RGP6: the harvest reads a listed package's scenarios (only if RGP3 says so)

`check-lifecycle` (in `reventless-spec`) also harvests the sidecars of every package a plugin
lists in `slicesFrom`. The package ships its sidecars in `files`, written by its own build.

**Exit:** the host's `LifecycleModel.res` is byte-identical to before [RGP5](#rgp5-the-suite-is-written-and-the-host-includes-it). A fixture plugin that
lists the package and has no scenarios of its own gets the registration commands in its lifecycle
model.

**As built 2026-11-28, with the PPX half of [RGPQ3](#5-open-questions)'s option A and the first
scenario of [RGP5](#rgp5-the-suite-is-written-and-the-host-includes-it):**

- **Where the suite lives.** Not `src/Conformance/`, as [RGP3](#rgp3-a-spike-one-scenario-through-the-whole-path) first answered: the harvest names a
  corpus's component after its file (the stem less `_GWT`) and its kind after a folder on the path.
  So the suite mirrors the host's layout in a second source folder of the package, `conformance/`,
  which the generator never scans: `conformance/Registration/StateChange/Registrations_Conformance_GWT.res`.
  The harvest reads a `_Conformance` stem as the component it conforms (`Registrations`).
- **The PPX** (`SidecarEmit.describes_of_structure`) also reads the `describe`s directly inside a
  top-level `module Make`. Nothing else changes: a `describe` in any other module is still not a
  scenario. Pinned in `test_sidecar`; all 512 PPX tests pass.
- **No sidecar is shipped.** An adopter compiles the package from its sources, so its own build
  under `REVENTLESS_EMIT_SIDECAR` writes the suite's sidecar into its `node_modules`. `files` gains
  `conformance/**/*.res` and `conformance/**/*.res.mjs` instead, and the package depends on
  `reventless-gwt`.
- **The harvest** (`CheckLifecycleModel.packagedSuiteDirs`) adds the `conformance/` folder of each
  package a plugin lists under `slicesFrom` to the folders it reads sidecars from, and to the GWT
  sources it touches before a harvest build.
- **The first scenario moved**: *"a wrong proof is counted, not settled"*, keeping its scenario id.
  The host includes the suite from `tests/Registration_Conformance_GWT.res`, one line. The host's
  total is still 100 (`Registrations_GWT` 40, the suite 1). `check:lifecycle` reports the moved
  scenario from the package's sidecar, and `LifecycleModel.res` and the golden do not move.
  `check:traits` passes with the suite in the tarball.
- **The fixture plugin of the exit** turned out to be the host itself once [RGP5](#rgp5-the-suite-is-written-and-the-host-includes-it) was
  built: it keeps no registration scenario of its own, and its `LifecycleModel.res` is unchanged,
  so every edge in it now comes from the package's sidecars.

### RGP7: the suite under a second table

`RegistrationsByInvitation_GWT` exists to run the slice under a table with a role by invitation.
Replace what of it the suite covers by including the suite a second time, under that table.

**Exit:** the suite passes under both tables. The invitation cases are skipped under the shop's
table, which declares no role by invitation, and run under the second.

**As built 2026-11-28.** `tests/RegistrationByInvitation_Conformance_GWT.res` applies all eight
suites to a table that admits staff by invitation (`Merchandiser` and `Fulfilment`). There all
100 run, and the 9 invitation cases that are todos under the shop's table pass.

### RGP8: an adopter is told how to run it

- The package's README: "add `tests/Registration_Conformance_GWT.res` with
  `include ReventlessRegistration.Registrations_Conformance.Make(Admission)`" (one line per suite,
  or one module that includes them all).
- The [plugin component page](../../../packages/doc/docs-app/components/plugin.md), where
  `slicesFrom` is documented, says a listed package may ship a suite, and links the README.

**Exit:** a fresh plugin following only the README runs the suite green.

**As built 2026-11-28.** The README's *Testing the slices against your table* gives the one test
file, which is the host's `tests/Registration_Conformance_GWT.res` as written, so the host is the
plugin that follows only the README. The plugin component page gains *The package's scenarios*
under *Slices from a package*, and CLAUDE.md's line on the package says where its scenarios are.

### RGP9: done

Move this plan to `done/`, with an *As built* section. Mark proposals
[RGA1](../../analysis/the-registration-package-and-its-adopters.md#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package)
and [RGA2](../../analysis/the-registration-package-and-its-adopters.md#62-rga2-registration-joins-the-packed-install-check)
of the analysis as built, and record the version that first ships the suite.

### As built

- The registration package checks from its tarball, says in its README what each command records,
  and ships its 100 scenarios as eight suites under `conformance/`, each a functor over an app's
  admission table.
- The PPX writes a scenario sidecar for the `describe`s inside a top-level `Make`, and
  `check-lifecycle` reads the `conformance/` of every package a plugin lists, so the suites count
  in each adopting plugin's lifecycle model. It also drops a recorded sidecar that repeats a
  component the PPX wrote.
- The example host keeps no scenario of its own for the package. It applies the suites under the
  shop's table and under one that admits staff by invitation.
- A scenario needing a kind of role the table lacks is a `todo` that says so. That refinement of
  [RGPD2](#3-decisions) is described under [RGP4](#rgp4-each-scenario-sorted).

## 5. Open questions

Numbered RGPQ1 to RGPQ3.

**RGPQ1.** Where does the suite live in the package?

**Recommendation:** in `src/`, beside the slices, if `generate-plugin` accepts it there. That
keeps one source folder and the same layout as address geocoding. Otherwise in `conformance/`, a
second source folder of the package's `rescript.json`, which the generator never scans. Teach the
generator to skip `*_Conformance.res` only if both fail, since that widens what the generator
must know about a package. [RGP3](#4-steps) answers it.

**RGPQ2.** If the harvest can't see the suite's scenarios, is
[RGP6](#4-steps) the right fix, or should the host keep its scenarios as literal files?

**Recommendation:** [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so). Keeping literal copies in the host means each rule is written twice, and
the copy is what drifts. [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so) also gives every adopting application the package's lifecycle
edges, which today it lacks. Revisit if [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so) turns out to need a change to the sidecar format,
which would touch every plugin's harvest.

**RGPQ3.** A suite inside a functor writes no compile-time sidecar
([RGP3](#rgp3-a-spike-one-scenario-through-the-whole-path)). How do its scenarios reach the
lifecycle harvest?

- **A. The PPX reads a packaged suite.** The sidecar emitter also reads the `describe`s inside a
  top-level `module Make = (…) => {…}` of a `_GWT` file. The suite is
  `src/Conformance/Registrations_Conformance_GWT.res`, and its sidecar is written when the package
  builds. The package ships it (`src/**/*.gwt.json` in `files`, with the publish build under
  `REVENTLESS_EMIT_SIDECAR`). [RGP6](#rgp6-the-harvest-reads-a-listed-packages-scenarios-only-if-rgp3-says-so)
  then reads a listed package's sidecars. The harvest stays compile-time, and every adopter gets
  the ledger's lifecycle edges. Cost: a PPX change (republished binaries), the harvest change, and
  the publish build's flag.
- **B. The harvest also reads recorded sidecars.** CI runs the tests under
  `REVENTLESS_EMIT_SIDECAR` before `check:lifecycle`, and `ScenarioRecorder`'s sidecars count.
  No PPX change. But it gives up the harvest's stated rule (a compile-time artifact, not a test
  run), and an adopter gets edges only after running its tests under the flag.
- **C. Decision scenarios stay literal in the host.** Only the translations' and the view's
  scenarios move into the suite. Nothing changes in the harvest, but an adopter's suite would not
  cover the ledger, the part with the most rules.

**Decided 2026-11-28 by the author: A.**

**Recommendation:** A. It keeps the harvest's rule, it is the only option under which an adopting
application's lifecycle model gains the package's edges, and it is what an adopter's map needs to
pair the ledger's commands with their events. Revisit if reading inside a functor would make the
PPX's sidecar emitter guess (a suite whose steps are not constructors of the package's own
spec), since then a recorded sidecar is the honest source.

## 6. Verification

- `pnpm run build`, zero warnings.
- `pnpm test`, and `pnpm run test:projects` (no project finds 0 suites).
- `pnpm run check:traits`, `check:lifecycle`, `check:dcb-scope`, `check:graphql`,
  `check:fresh-outputs`.
- The host's scenario total, 100, before and after each step that moves scenarios.

## 7. Out of scope

- Splitting `Registrations` ([RGPD1](#3-decisions)).
- The package describing its adoption in `package.json`, and a surface check before publishing:
  the analysis's
  [RGA3](../../analysis/the-registration-package-and-its-adopters.md#63-rga3-the-package-describes-its-adoption)
  and
  [RGA4](../../analysis/the-registration-package-and-its-adopters.md#64-rga4-a-surface-check-before-publishing),
  a later plan.
- The example run as data, the second half of
  [RGA5](../../analysis/the-registration-package-and-its-adopters.md#65-rga5-an-example-run-in-plain-words),
  which goes with [RGA3](../../analysis/the-registration-package-and-its-adopters.md#63-rga3-the-package-describes-its-adoption).
- Moving any adopting application to the new version.
