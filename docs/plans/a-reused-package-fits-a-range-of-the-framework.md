# Plan: a reused package fits a range of the framework

**Date:** 2026-12-01<br/>
**Status:** 📋 Planned 2026-12-01, steps [PFR1 to PFR6](#steps), open questions
[PFRQ1 to PFRQ3](#open-questions).<br/>
**Repos:** `reventless-core` only.<br/>
**Concerns:** the packages an app takes parts from: `@reventlessdev/reventless-registration` and the
traits under `traits/` (`trait-address-geocoding`, `trait-attachments`, `trait-notification`).

> **Questions and short answers**
>
> - *What is wrong today?* **A reused package names one exact version of the framework.** Its
>   manifest lists `reventless-spec`, `reventless-gwt` and `reventless-infra` as `workspace:*`,
>   which publishing turns into exact versions, so each version of the package fits one version of
>   the framework and no other ([§1](#1-what-ties-a-package-to-one-framework-version)).
> - *What does that stop?* **Moving the framework and a reused package apart.** An app cannot take
>   a newer framework while keeping its version of the package, nor the other way round: either
>   brings a second copy of the framework into one build
>   ([§1](#1-what-ties-a-package-to-one-framework-version)).
> - *What changes?* **The framework becomes a peer, with a range.** A reused package lists the
>   framework under `peerDependencies` as the oldest version it fits upwards, and under
>   `devDependencies` as the workspace's own, for its build here
>   ([§2](#2-the-framework-as-a-peer-with-a-range), [PFR1](#pfr1-the-framework-as-a-peer)).
> - *How is the range kept true?* **Checked at both ends.** Core's checks build the package and run
>   its conformance suites against the oldest framework version its range names and against the
>   newest ([PFR3](#pfr3-the-range-is-checked-at-both-ends)); a change that needs something newer
>   raises the lower end in the same commit ([PFR4](#pfr4-the-lower-end-moves-with-what-the-package-uses)).
> - *What does an app get?* **A choice.** It can move the framework and keep a package version that
>   still fits, or hold the framework and take a package version that fits it; its install says
>   when a version does not fit ([§3](#3-what-an-app-can-do-then)).
>
> **Ids:** **PFR** (*package fits a range*) numbers the steps, PFR1 to PFR6; **PFRQ** the open
> questions, PFRQ1 to PFRQ3.

---

## 1. What ties a package to one framework version

`reventless/registration/package.json` at `1.0.0-alpha.51`:

```json
"dependencies": {
  "@reventlessdev/reventless-gwt": "workspace:*",
  "@reventlessdev/reventless-infra": "workspace:*",
  "@reventlessdev/reventless-ppx": "workspace:^",
  "@reventlessdev/reventless-spec": "workspace:*",
  "sury": "11.1.0",
  "sury-ppx": "11.1.0"
}
```

Published, `workspace:*` becomes the exact version the workspace held: `1.0.0-alpha.51` names
`reventless-spec 3.0.0-alpha.221`, `reventless-gwt 1.0.0-alpha.308` and
`reventless-infra 3.0.0-alpha.252`, and `1.0.0-alpha.50` named the versions before those. The traits
under `traits/` list the framework the same way.

The package is ReScript source compiled by the app that installs it, against the app's framework.
As a dependency, the framework is installed again for the package when the app's version differs,
and the package then compiles against a second spec beside the app's. Seen when an app moved its
pins from `1.0.0-alpha.50` to `1.0.0-alpha.51` of the registration package: the framework had to
move in the same step, and the package could not be held back while the framework moved, nor
moved first.

## 2. The framework as a peer, with a range

```json
"peerDependencies": {
  "@reventlessdev/reventless-spec": "workspace:^",
  "@reventlessdev/reventless-gwt": "workspace:^",
  "@reventlessdev/reventless-infra": "workspace:^",
  "@reventlessdev/reventless-ppx": "workspace:^",
  "rescript": "^12.3.1"
},
"devDependencies": {
  "@reventlessdev/reventless-spec": "workspace:*",
  "@reventlessdev/reventless-gwt": "workspace:*",
  "@reventlessdev/reventless-infra": "workspace:*",
  "@reventlessdev/reventless-ppx": "workspace:*",
  "rescript": "12.3.1"
}
```

- **A peer is the app's**: the package compiles against the framework the app installed, and no
  second copy is installed for it.
- **The range's lower end is the oldest version the package fits.** Publishing writes
  `workspace:^` as `^` and the version the workspace held, which is the newest: a lower end set by
  hand instead, where the package fits older versions, is [PFR4](#pfr4-the-lower-end-moves-with-what-the-package-uses).
- **Its upper end is the caret's.** During the prereleases a caret admits every later prerelease
  of the same version (`^3.0.0-alpha.221` admits `3.0.0-alpha.240`), so a later framework change
  that the package does not fit is in range: [PFR3](#pfr3-the-range-is-checked-at-both-ends)
  catches it before a release.
- **For its own build here** the package keeps the workspace's framework as a dev dependency.

## 3. What an app can do then

- **Move the framework, keep the package**: the package's version still fits when the new
  framework is in its range; the install says nothing.
- **Hold the framework, take the package**: a newer package version fits when the app's framework
  is at or above its lower end.
- **A version that does not fit** is said by the install as an unmet peer, naming the range and the
  version the app has, before any build.

A tool that moves an app's pins can then offer the framework and each reused package as steps of
their own, and say from the ranges which step needs which.

## Steps

### PFR1. The framework as a peer

The registration package and the three traits list the framework as in
[§2](#2-the-framework-as-a-peer-with-a-range). `sury` and `sury-ppx` stay as they are
([PFRQ1](#open-questions)).

### PFR2. What publishing writes

A dry run of the release (`lerna publish --dry-run`, or `pnpm pack` in the package) shows the peers
written as `^` ranges and no framework package left under `dependencies`. Checked once, and kept
by a test that reads a packed manifest.

### PFR3. The range is checked at both ends

A check builds each reused package and runs its conformance suites (`conformance/`, applied to the
test host's admission table) twice: against the lowest framework versions its range names, and
against the workspace's. A failure at the lower end means the range claims too much; at the
upper end, that a framework change broke the package before it is released.

### PFR4. The lower end moves with what the package uses

The lower end is written in the manifest when it is older than the workspace's version, and
raised in the same commit that makes the package use something newer. The check of
[PFR3](#pfr3-the-range-is-checked-at-both-ends) is what tells a raise is due.

### PFR5. The package's README says the range

Each package's README says which framework versions it fits, and that an app moves the framework
and the package separately within it.

### PFR6. An app on the package installs as before

An example app that lists the registration package (the hybrid shop's registration plugin)
installs and builds with the peers, and its pins can move the framework within the range without
moving the package.

## Open questions

**PFRQ1.** Should `sury` and `sury-ppx` be peers too?

**Recommendation:** yes, in the same change: the app compiles the package with its own sury, and two
sury versions in one build fail as two specs do. Revisit if sury's versions ever stop moving with
the framework's.

**PFRQ2.** What lower end does the first release with peers write?

**Recommendation:** the version the workspace holds then, as `workspace:^` writes it. Lowering it is
worth doing only once the check of [PFR3](#pfr3-the-range-is-checked-at-both-ends) runs, so that a
lower end is one the package was seen to fit.

**PFRQ3.** Should a reused package name an upper end, below the next framework version that
changes what it uses?

**Recommendation:** no, not during the prereleases: the check of
[PFR3](#pfr3-the-range-is-checked-at-both-ends) runs on every framework change here, and a package
that no longer fits is released with a raised lower end in the same change. Revisit with the first
stable release, where a major version is the upper end by the caret's rule.
