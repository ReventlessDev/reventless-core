# Plan: the registration package carries its scenarios

> **Status:** 🔨 In progress. Planned 2026-11-28; [RGP1](#rgp1-registration-joins-the-packed-install-check) and [RGP2](#rgp2-the-readme-says-what-each-command-records) built the same day. From
> [the registration package analysis](../analysis/the-registration-package-and-its-adopters.md)
> (*the analysis*): its proposals
> [RGA1](../analysis/the-registration-package-and-its-adopters.md#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package),
> [RGA2](../analysis/the-registration-package-and-its-adopters.md#62-rga2-registration-joins-the-packed-install-check)
> and the README half of
> [RGA5](../analysis/the-registration-package-and-its-adopters.md#65-rga5-an-example-run-in-plain-words).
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

- **The package**, [reventless/registration](../../reventless/registration). It ships no tests.
  Its `files` list is `src/**`, `i18n/*.json`, `rescript.json` and the README.
- **The example host**,
  [examples/online-shop-hybrid/registration](../../examples/online-shop-hybrid/registration). It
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
  [`AddressGeocoding_Conformance`](../../traits/address-geocoding/src/AddressGeocoding_Conformance.res):
  a functor `Make(B: Binding)` in the package's `src/`, with `reventless-gwt` as a dependency and
  a `suiteName` that `certify-trait` reads. Its host includes it with one line.
- **The packed-install check**, [check-trait-pack.mjs](../../scripts/check-trait-pack.mjs)
  (`check:traits`), lists the packages under `traits/` with their specimen hosts. Registration is
  not one of them.
- **The two constraints** of [§1](#1-in-plain-words)'s questions:
  - `generate-plugin` refuses a `slicesFrom` package that provides anything but slices
    ([the registration plan's R1](self-registration-is-a-chapter-not-a-trait.md#r1-a-plugin-lists-slices-an-installed-package-provides));
  - `check:lifecycle` harvests the sidecars the PPX writes beside each scenario file (gitignored
    `*.gwt.json`).

## 3. Decisions

| Id | Decision |
|---|---|
| RGPD1 | **`Registrations` stays one slice.** The analysis's [RGQ1](../analysis/the-registration-package-and-its-adopters.md#7-open-questions): eight commands decide on one stage machine; the README table gives the readability a split would. |
| RGPD2 | **A scenario belongs to the suite when it holds for any table that declares one self-service role and, for the invitation cases, one role by invitation.** The suite takes those roles from the application's `Declaration` and skips the invitation cases when the table has none (the analysis's [RGQ2](../analysis/the-registration-package-and-its-adopters.md#7-open-questions)). |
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
[§3 of the analysis](../analysis/the-registration-package-and-its-adopters.md#3-the-ledger-command-by-command),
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

### RGP4: each scenario sorted

Sort the 100 scenarios by [RGPD2](#3-decisions) into *suite* and *host*, in a table added to this
plan, with the reason for every *host* entry.

**Exit:** the table, with suite and host adding up to 100.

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

### RGP6: the harvest reads a listed package's scenarios (only if RGP3 says so)

`check-lifecycle` (in `reventless-spec`) also harvests the sidecars of every package a plugin
lists in `slicesFrom`. The package ships its sidecars in `files`, written by its own build.

**Exit:** the host's `LifecycleModel.res` is byte-identical to before [RGP5](#rgp5-the-suite-is-written-and-the-host-includes-it). A fixture plugin that
lists the package and has no scenarios of its own gets the registration commands in its lifecycle
model.

### RGP7: the suite under a second table

`RegistrationsByInvitation_GWT` exists to run the slice under a table with a role by invitation.
Replace what of it the suite covers by including the suite a second time, under that table.

**Exit:** the suite passes under both tables. The invitation cases are skipped under the shop's
table, which declares no role by invitation, and run under the second.

### RGP8: an adopter is told how to run it

- The package's README: "add `tests/Registration_Conformance_GWT.res` with
  `include ReventlessRegistration.Registrations_Conformance.Make(Admission)`" (one line per suite,
  or one module that includes them all).
- The [plugin component page](../../packages/doc/docs-app/components/plugin.md), where
  `slicesFrom` is documented, says a listed package may ship a suite, and links the README.

**Exit:** a fresh plugin following only the README runs the suite green.

### RGP9: done

Move this plan to `done/`, with an *As built* section. Mark proposals
[RGA1](../analysis/the-registration-package-and-its-adopters.md#61-rga1-the-scenarios-that-hold-for-any-table-ship-with-the-package)
and [RGA2](../analysis/the-registration-package-and-its-adopters.md#62-rga2-registration-joins-the-packed-install-check)
of the analysis as built, and record the version that first ships the suite.

## 5. Open questions

Numbered RGPQ1 to RGPQ2.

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
  [RGA3](../analysis/the-registration-package-and-its-adopters.md#63-rga3-the-package-describes-its-adoption)
  and
  [RGA4](../analysis/the-registration-package-and-its-adopters.md#64-rga4-a-surface-check-before-publishing),
  a later plan.
- The example run as data, the second half of
  [RGA5](../analysis/the-registration-package-and-its-adopters.md#65-rga5-an-example-run-in-plain-words),
  which goes with [RGA3](../analysis/the-registration-package-and-its-adopters.md#63-rga3-the-package-describes-its-adoption).
- Moving any adopting application to the new version.
