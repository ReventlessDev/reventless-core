# Plan: self-registration is a chapter, not a trait

**Date:** 2026-09-10, revised 2026-09-11
**Status:** ✅ **Built on the local platform.** 2026-10-24: one role — `Closed` / `Open` with
an optional end, the address claim, verify-then-create, the oracle-safe answers, and the throttle's
two layers — in a new plugin the local root hosts and the AWS root does not (*As built*, below).
**2026-10-25: admission is per role** — self-service, by invitation, or provisioned — declared
in code, with whether a self-service role is open kept live per role
([Admission per role](#admission-per-role--planned-2026-10-24), steps
[A1](#a1-the-strategy-and-the-declared-table) to [A7](#a7-the-example), built in commit
`9c37bf50f`; [what landed](#as-built-2026-10-25)). **Still open:** the AWS door (deferred by the
identity plan's
[Step 3b](identity-is-a-capability-not-a-cognito-handle.md#step-3b--the-aws-door-decided-2026-09-11-deferred)),
which must enforce the same limit before any public sign-up, and with it the admission check and the
shell's configuration on AWS. **Planned 2026-10-25:** those, a deployed stash, a starting state per
platform (open locally, closed on AWS) and a switch for the administrator in the shell
([Switching it on and off, and the AWS door](#switching-it-on-and-off-and-the-aws-door--planned-2026-10-25),
steps [DW1](#dw1-a-starting-state-per-platform) to [DW12](#dw12-an-alarm-on-the-bill), with the
guards a public URL needs before any role opens on it). **2026-10-25: the chapter is reusable by other apps**, as the
package `@reventlessdev/reventless-registration` an app's plugin lists
([Making the chapter reusable](#making-the-chapter-reusable--planned-2026-10-25), steps
[R1](#r1-a-plugin-lists-slices-an-installed-package-provides) to [R4](#r4-the-chapter-is-published-as-a-library-of-slices),
all built). **2026-12-03: the package ships an invitation door**, `Invite`, now that
[a door is handed its caller](done/a-door-is-handed-its-caller.md) (done 2026-10-25): a signed-in
inviter grants the roles the table declares by invitation to them. Filed 2026-09-10; revised
2026-09-11 when the AWS door was deferred and the first requirement arrived.
**Repos:** `reventless-core` only.
**Blocks on:** [identity-is-a-capability-not-a-cognito-handle.md](./identity-is-a-capability-not-a-cognito-handle.md)
(hard — nothing here works without `createPrincipal`) ·
[trait-contact-verification.md](./trait-contact-verification.md) Phase A (soft — this is the trait's
second purpose, and building it before the trait has one working host repeats the mistake that plan's
Phase A exists to avoid).

**Goal.** A person with no account proves control of an address and ends up with a principal, on both
platforms, with the admission rules as event-sourced domain state rather than a deploy-time constant.

**Non-goal.** A user manager. Roles, organizations and permission models are a different and much
larger thing; this deliberately builds the smallest slice-set that a later one can grow around.

---

## Why it is not a trait

Every trait grafts onto a host. **Self-registration has no host** — it creates the subject the rest of
the system is about. A bundle whose centre of gravity is outside the event log is not a graft, and its
policy is precisely the part that would not survive a host swap. So this is a chapter: `Register`,
`SubmitProof`, the claim tags, and a `RegistrationPolicy` component.

That the trait stays untouched by everything in this plan is the evidence the boundary was drawn
correctly — it was drawn before the admission question was asked, and it held.

## Verify-then-create, and the deciding argument is uniqueness

Two orderings are possible and the wrong one is a permanent tax.

**A. Create-then-confirm** — registration creates the principal unconfirmed, the proof confirms it.
This is what Cognito's own `SignUp` assumes.

**B. Verify-then-create** — registration records a *pending registration* in the trait's own state,
tagged on the address; the proof creates the principal. **Take B.**

Under A, "this email is taken" is enforced by the provider — `UsernameExistsException` on Cognito,
something else elsewhere, and nothing at all on a YAML file. The rule deciding who owns an address
would live in the one place the design is trying to make swappable. Under B it is a **DCB claim tag**:
one reader, one mechanism, identical on both platforms, testable in-memory, provider-independent.

B also removes an entire state. There is no orphan unconfirmed principal to reap, so the capability
needs `createPrincipal` and not `confirmPrincipal`, and its surface stays small — which is what makes it
swappable.

Two consequences to accept rather than work around:

- **The credential is captured later.** The proof link lands on a set-a-password step, and that step
  calls `createPrincipal`. One more round trip than typing a password on the signup form, and the flow
  most consumer products have converged on. It also means a password is never held for an address
  nobody has proven they control.
- **The claim must expire.** A pending registration holds the address, so an abandoned one must release
  it — a `RegistrationExpired` event releasing the claim tag.

**Then turn the provider's own verification off.** If the domain owns the competency the provider must
not also own it: two verifiers means two sources of truth about one fact, and the provider's is
invisible to every read model, absent locally, and different on the next provider.

**And keep the provider's own sign-up entrance shut.** On Cognito that is `platform:signUpMode`, and on
every pool this chapter serves it stays `adminOnly`. Opening it does not help this flow —
`createPrincipal` is an administrator's call, which an admin-only pool accepts — and it reopens ordering
A beside it: Cognito's public `SignUp` needs only the app client id, which ships in the page, so anyone
could create a principal with no claim tag and no proof. **The pool setting is not a way to open
registration, even briefly.** The policy below is.

## Admission is three orthogonal knobs, not an enum

Every mode anyone asks for decomposes into three independent questions: **who may issue a challenge**,
**what must be true of the subject**, and **what a settled proof does**.

| Named mode | Who may issue | Predicate on the subject | What a settled proof does |
|---|---|---|---|
| **Closed** | nobody | — | — |
| **Open** | anonymous | none | create the principal, default groups |
| **Domain-restricted** | anonymous | address matches an allowlist | create the principal, default groups |
| **Join-by-code** | anonymous | a valid, unexpired shared code | create the principal, *the code's* groups |
| **Invitation-only** | an authenticated inviter holding a role | none | create the principal, *the invitation's* groups |
| **Open + approval** | anonymous | none | record a request; a human decision creates the principal |
| **Waitlist** | anonymous | none | as approval, released in batches |

**Invitation-only is not a different mechanism.** Same challenge ledger, same expiry, same claim tag,
same proof door — `ContactVerification` with `purpose: Invitation`. The only differences are who issued
the challenge and whether a payload rode along. One machine, two entrances.

An enum is the right surface for an admin and the wrong one for the model. **Invitation-only *plus* an
allowlist** — colleagues self-serve, outsiders need an invite — is an ordinary B2B requirement, and it
is two knobs rather than a seventh mode. A six-arm variant has to be reopened for it; a decomposition
does not. So: an admin picks a named mode, the state stores the three knobs, and unusual combinations
are expressible without a migration.

## Where each knob lives — and only one layer is config

The instinct is Pulumi config beside the messaging keys. That instinct is wrong, and the repo's own
reasoning says why: messaging keys are configuration because *"a staging stack should not mail
customers, and nothing about the shop it deploys says so"* and because a verified sender is a
per-account fact. Config is for **what a repository cannot know and an environment fixes**. Admission is
neither — it is a product decision, changed by an admin without a deploy, and eventually different per
organization inside one deployment. A config key cannot express that at all.

| Layer | Carries | Changed by | Why there |
|---|---|---|---|
| **Compile time** — is the chapter grafted | whether the anonymous door exists at all | a deploy | An unauthenticated mutation that always refuses is still an attack surface. A deployment that will never self-register does not graft the chapter, and no runtime state can turn it on. This is the **hard cap**, it is free, and the mechanism already exists |
| **Runtime domain state** — a `RegistrationPolicy` component | the three knobs, with commands, events and a read model | an admin, through an ordinary authorized command | It is policy, it is audited like every other decision, and it is consulted in `decide` inside the consistency boundary |
| **Deploy config** | the safe default at first boot | a deployer | An event-sourced setting has no value before anyone sets one, and that default must be `Closed` — never `Open` |

**A ceiling is deliberately left out.** "This deployment may never exceed invitation-only, whatever the
state says" is justified by blast radius — without it, a compromised admin account is open
registration. That matters for a regulated estate and is noise for a shop, and the hard cap covers the
common case. One config key is cheap to add when a deployment asks. Recorded so it is a decision rather
than an omission.

### Opening a `Closed` deployment for a while

A deployer who ships `Closed` and wants to exercise registration on their own deployment flips the
**policy**, not the deployment: one authorized command opens it, another closes it. No redeploy, no
source edit, and both land in the log with who did it and when. It needs no admin UI — the command is
the whole mechanism, and any authorized client can send it.

**Proposed: give `Open` an optional end.** A test window someone forgets to close is open registration.
An `openUntil` on the issue knob, checked lazily in `decide` against the time the command carries — read
at the edge, as the verification trait's `presentedAt` already is — closes the window with no scheduler
and no closing event. Past its end, `Open` refuses exactly as `Closed` does. It bounds an existing mode
rather than adding one, so the decomposition is not reopened.

## Key the policy by scope from the first commit

**The cheapest item here and the most expensive to retrofit.** Today there is one admission policy per
deployment. The moment a per-organization policy is wanted — one org allowing any `@acme.com` address,
another invitation-only, both in one deployment — a singleton `RegistrationPolicy` means migrating a
component that already has live events.

Ship it **keyed by a scope**, with this tier using one well-known scope value. A later per-organization
layer supplies different keys and nothing moves. The cost today is a single field on the component's
identity and the tag it is written under.

The same instruction applies to the **claim tag**: make its key a policy hole the host fills rather than
a spelling the chapter invents, so a later user-management layer claiming addresses under its own key
does not find uniqueness split between two mechanisms that each believe they own it.

## Enforced in `decide`, and the refusals are a security decision

The mode is consulted in the registration slice's `decide`, in the same transaction and against the
same DCB boundary as the claim tag. A policy change arriving concurrently cannot slip through, because
the append condition detects the conflict. Anything checked outside that boundary can be raced. The
client also filters — a login page must not offer a registration form under `Closed` — but that is UX
only; the gate is server-side.

**And the refusal vocabulary is a security decision, not a UX one.** "Registration is not open here" is
safe to tell an anonymous caller. "That address is already registered" is not — it turns the door into
an account-existence oracle. Under **every** mode, a closed answer and a taken answer must be
indistinguishable to an anonymous caller. The honest response to a duplicate registration is the same
"check your inbox" the successful case gives, with a *different message actually sent* — to the existing
account, saying someone tried to register with their address. `Platform_Stack.res` already sets
`preventUserExistenceErrors: ENABLED` on both pool paths; a domain-owned flow has to **reproduce** that
property rather than inherit it.

## Two paths that skip the challenge, and one knob that is not a mode

**Federated sign-in.** The upstream provider has already proved control of the address, so no challenge
should be issued. In trait terms this is not a special case — it is the **stand-down**, the same arm as
geocoding's map picker: a verdict arrived through another door, so spend no capability call. It carries
one policy question of its own, and not a small one: **whose assertions count as proof.** Trusting a
consumer account's verified email is reasonable; trusting a self-hosted IdP an organization administers
is a judgement about that organization. That is a fourth knob and it belongs beside the other three —
the capability federates, the domain decides what federation proves.

**Magic-link sign-in.** Once the trait exists this is nearly free: a login is a repeat verification with
a `SignIn` purpose, settling into a session rather than a principal. Worth knowing *before* the ordering
above is implemented, because it argues against hard-coding password capture into the proof step — the
proof step should settle a challenge and let the chapter decide what that entitles.

**Terms and consent is not an eighth mode.** Whether registration captures acceptance of terms, a
privacy-policy version or a marketing opt-in is orthogonal to admission, is a GDPR artifact rather than
an access control, and belongs on the registration command as required fields the chapter declares.

## Both platforms

| | AWS | Local |
|---|---|---|
| Send the token | ✅ SES, plus a `log` transport chosen by config | ✅ the log transport writes the message out |
| Create a principal | ⚠️ needs the capability's Cognito provider | ⚠️ needs the capability's local provider |
| Throttle the anonymous door | ⚠️ WAF / AppSync throttling — see below | ❌ nothing exists |
| The anonymous door itself | ❌ **deferred 2026-09-11** — AppSync has no anonymous auth mode, and `AllowAnonymous` refuses the deploy. When built: a separate narrow door, not a third auth type on the platform API | ✅ `AllowAnonymous` is honored — the resolvers call `Authorization.isAllowed` |

**So this is built and proven locally first.** The door's shape is decided in the identity plan's
Step 3b: a door of its own, so the platform API keeps two auth types and the risk sits in one place. The
option that needs no door — the browser calling the provider's own sign-up — is rejected rather than
deferred, because it is ordering A.

**The local story is unusually good and worth protecting.** With the log transport a developer
registers, reads the token out of the platform log, and completes the flow — no mailbox, no external
service, no AWS. That falls out of the capability model already being in place for `Messaging`, and it
is the reason to keep the flow honest locally rather than AWS-first.

## The gap that must close before this ships anywhere public

**Unauthenticated request throttling has no home in the model.** Attempt counts per challenge are
ordinary event-sourced state and belong in `decide`. "At most three registrations per IP per hour" is a
transport concern: WAF or AppSync throttling on AWS, nothing at all locally.

For a private deployment that is a README caveat. **For any publicly reachable deployment running
`Open` it is a deploy requirement of this plan**, not follow-up work: an anonymous door that sends real
mail to an attacker-chosen address is an abuse target, and the cost rises from sender reputation to
money per request the moment an SMS channel exists. Whichever deployment first opens this door
publicly must land the throttle in the same increment.

**Built 2026-10-24, in the two layers this section separates.** The transport half is
`AnonymousRequestLimit`: deployment configuration, `requests/seconds`, ten an hour by default, applied
to every door whose rule is `AllowAnonymous` per source address, and answered with a `Throttled`
rejection (a platform code, cause `INFRASTRUCTURE`). The local platform enforces it on its GraphQL
doors; the AWS door will read the same setting, and must, before any public `Open`. The domain half is
a cooldown in the ledger: a registered address is told someone tried at most once an hour, counted
from the recorded notice, so it survives a replay. Verified live: with the limit at two, the third
anonymous sign-up from one address answered `Throttled`, and a signed-in command was not counted.

**A test window counts.** An `Open` with an end bounds the exposure; it does not remove it. `Closed`
refuses in `decide` before anything is sent, so the mail-abuse cost this throttle exists for is incurred
only while the policy is open — which is exactly when a deployer testing on a public URL has opened it.

## Two blockers before this can be stepped in full

1. **The mode set is decomposed from requirements nobody here has stated.** The seven named modes are
   the common ones in the market, not ones this repo has been asked for, and the three-knob claim is
   argued from them rather than measured. The *decomposition* is the durable part; which modes are
   worth building is not decided. **Get one real requirement before building past `Closed` / `Open`.**
   *One has since been stated (2026-09-11):* a deployer opening their own `Closed` deployment briefly
   to exercise the flow. It needs nothing past `Closed` / `Open` — it argues for a bound on `Open`, not
   for another mode.
2. **The UI half is uninvestigated** — what a registration form is, what an unauthenticated route does,
   and what the shell does with a half-completed session. None of it is designed, and it is the half a
   user actually touches.

## As built 2026-10-24

**Where it lives.** `examples/online-shop-hybrid/registration`, a plugin of its own, private, hosted by
the local root only. *Since 2026-10-25 the slices live in the package
`reventless/registration`, which that plugin lists — see
[R4](#r4-the-chapter-is-published-as-a-library-of-slices).* Its doors admit anonymous callers, and the hybrid example deploys to AWS on every
push, where such a field is refused; a plugin the AWS root does not host keeps that deploy green.

**What it is.** One chapter, `Registration/`:

| Component | Kind | What it does |
|---|---|---|
| `RegistrationPolicy` | StateChange, `AllowRoles([Admin])` | `OpenRegistration({scopeId, until?})` / `CloseRegistration`. Nothing recorded is closed. Keyed by scope from the first event, with one scope, `default`, today |
| `Registrations` | StateChange, every command `@noApi` | The ledger, partitioned by `ContactAddressId` — the claim tag `contactAddress`. Reads the policy by scope as its own clause, so a policy change racing a registration fails the append |
| `SignUp` | Inbound, `AllowAnonymous` | Stamps the arrival time at the edge, so a caller cannot choose the instant an open window is measured against |
| `SendRegistrationChallenge` | Outbound, `Messaging` | Sends the secret and records its hash; to an address already registered, sends a notice instead |
| `CompleteRegistration` | Inbound, `AllowAnonymous`, `Stash` | Takes the proof and the password, both `@sensitive`. Hashes the proof, puts the password in the stash under that hash, relays only the hash |
| `CreateRegisteredPrincipal` | Outbound, `Stash` + `IdentityProvider` | On an accepted proof, takes the password and creates the account in the `Shopper` group |

**The password never reaches the log.** An inbound translation is now async and handed the platform's
capabilities, and keeps `@sensitive` fields out of its audit row; that still does not let the door see
whether a proof was valid, which only a `decide` can. The stash closes that: a value held for minutes outside the
log and handed over once, in memory on the local platform and not yet provisioned on AWS. A refused
proof leaves the password to expire. A provider outage puts it back for the retry.

**Every arm of the ledger answers `Ok`.** A closed policy and a pending registration record nothing; a
registered address records the attempt, and the outbound slice tells the address someone tried. The
caller is answered the same in all four cases — verified live, below.

**Expiry is lazy.** A registration nobody finished stops holding the address after the challenge's
24-hour window; the next `Register` records `RegistrationExpired` and a fresh `RegistrationRequested`.
No scheduler.

**The challenge rules are a copy.** A plugin may not import another's source, so `ContactVerification`
and its guards are copied from the ordering plugin, with a note saying so. Registration exercises the
arm the first consumer cannot — `hostContact = None` — which is what the trait's extraction —
[Phase C](trait-contact-verification.md#phase-c--extract-writing-the-procedure-down-as-you-go) of the
verification plan — needs both copies for.

**Verified on a running local platform**, from a scratch directory so the real accounts file was not
touched:

- A sign-up while closed and one while open both answer `CommandAccepted`; only the open one sends
  anything.
- An anonymous caller opening registration is refused (`Forbidden`, cause `ACCESS`).
- The logged message carries the 32-character code; a wrong proof is recorded as `ProofMismatch`; the
  right one settles, and the account appears in the accounts file in `Shopper` with a minted `u_` id.
- Signing in with the chosen password succeeds and the token carries that id; a wrong password is 401.
- A second sign-up for the same address answers exactly as the first, and the address receives
  "Someone tried to register with your address".
- The completion door's audit rows hold `"proof":"[withheld]","password":"[withheld]"`; the password
  appears nowhere in the platform's log.

**Not here, and why.** The AWS door and the throttle, as above. A password the provider refuses after
the proof settled leaves the registration verified with no account, since the proof cannot be spent
twice; the door checks the length the pool requires so the common case cannot reach that. The
"someone tried" notice is held to one an hour per address since the throttle landed — see
[the throttle section](#the-gap-that-must-close-before-this-ships-anywhere-public).

## Admission per role — planned 2026-10-24

### In plain words

What is built answers one question for everybody: registration is open or closed, and an account
always lands in the `Shopper` group. A deployment wants a different answer per role. Shoppers sign
themselves up; staff are made by hand; and a deployment may want a role joined only when someone
already inside invites. So each role gets an **admission strategy**, declared in code, and whether a
self-service role is open *right now* stays live domain state, per role. This repository builds
self-service and provisioned in full. Invitation it declares and checks: a plugin that provides an
invite door marks it, and a deployment that declares a role by invitation without such a door is
refused rather than left with a declaration nothing honors.

This is the decomposition [Admission is three orthogonal knobs](#admission-is-three-orthogonal-knobs-not-an-enum)
argued for, meeting its first real requirement: *who may start* varies by role (anyone, or a
signed-in inviter), and *what a settled proof grants* is the role's group.

| Strategy | Who starts it | The account lands in | Door |
|---|---|---|---|
| `SelfService` | anyone, not signed in | the role's group | `SignUp(email, role)` |
| `Invitation({by})` | a signed-in caller holding one of the roles in `by` | the invited role's group | the package's `Invite` door (since 2026-12-03); it completes through the same completion door |
| `Provisioned` | an administrator, outside this chapter | — | none: the accounts file locally, `provision-accounts` on AWS |

### Decisions

- **Declared in code, not in a UI hints file.** A switch in the presentation file was considered and
  rejected: it would put a security setting in a file documented as presentation only, and it
  cannot say different things for different roles. The declaration is the hard cap: a role that is
  not `SelfService` has no door for visitors at all, and one that is not `Invitation` has no invite.
- **Open and closed is per role, and live.** The policy's scope becomes the role, replacing the one
  `default` scope. A role declared `SelfService` is open until an administrator closes it — the
  declaration is the deployer's opt-in, so requiring a second command to make it do anything would
  be a trap. Closing and reopening needs no redeploy, on either platform.
- **One completion door.** A sign-up's code and an invitation's code look the same at the door: an
  address, a code, a password. The ledger knows which roles each registration grants.
- **One table serves every reader.** `Invitation` is in the type so that one table serves the
  deploy check, an authoring tool and the door; what this repository guarantees is that the
  declaration is never silently unmet. The package's `Invite` door honors it since 2026-12-03.
- **The shell is told, not configured.** The platform writes the doors and the self-service roles
  into the shell's `config.json` from the plugin structure, so nobody names a mutation by hand, and
  visitors read which self-service roles are open through a public query.

### Steps

Numbered A1 to A7.

#### A1: the strategy and the declared table

`Reventless.Admission` in spec: `type strategy = SelfService | Invitation({by: array<string>}) |
Provisioned`, and a table keyed by **group** name — accounts are created in groups, and a plugin's
roles map to groups at the platform root. The app declares it as `src/Admission.res` beside
`Roles.res`; an authoring tool may write it, as it may write `Roles.res`.

**Exit:** the type, its decoder, and a test that an unknown group or strategy refuses rather than
defaults.

#### A2: the policy per role

`OpenRegistration` / `CloseRegistration` take a role instead of a scope. A role declared
`SelfService` reads as open while nothing is recorded; any other role is never open.

**Exit:** GWT for a declared role open by default, closed by command, reopened; and a role not
declared self-service refusing quietly whatever the policy says.

#### A3: sign-up names the role

`SignUp` takes the role, and a registration records the roles it grants as a set — one for a
sign-up, so that a door granting several at once records them all and the principal is created in
all of their groups. A role that is not self-service, or not open, records nothing — answered
exactly as a closed policy is. `CreateRegisteredPrincipal` grants the registration's roles' groups
instead of `Shopper`.

**Exit:** GWT per strategy; the live walk of *As built* repeated with two roles.

#### A4: marked doors, written into the shell's config

Each door's spec marks its part — start, complete, and invite where a plugin provides one — and the
platform collects them from the plugin structure into `config.json` as
`selfRegistration: {start, complete, roles}`, `roles` being the self-service groups. Written on both
platforms; on AWS only once the door exists. The invite marker is also what
[A6](#a6-checks-at-start-and-deploy) looks for before accepting a role declared by invitation.

*2026-10-25:* the view of [A5](#a5-a-public-read-of-the-open-roles) marks itself too
(`let admissionDoor = Reventless.Admission.OpenRoles`), and the key gains `openRoles`, the view's
list query, so the shell can ask which of the self-service roles are open without spelling a
plugin's name. Left out where no view is marked, so an older deployment's key is unchanged.

**Exit:** the local platform serves the key with no line in the root; a test on the collection.

#### A5: a public read of the open roles

An anonymous query answering which self-service roles are open now. It tells a visitor only what
[Enforced in decide](#enforced-in-decide-and-the-refusals-are-a-security-decision) already counts
as safe — that registration is or is not open here — and nothing about any address.

**Exit:** the query answers per role, and the throttle counts it like any anonymous door.

#### A6: checks at start and deploy

Refused, naming the role: a strategy for a group no role maps to; `SelfService` for an elevated
group (the administrator group, or one in `elevatedGroups`); `SelfService` or `Invitation` without
messaging and an identity provider provisioned; `Invitation` when no plugin in the deployment marks
an invite door ("Merchandiser is by invitation, but nothing in this deployment provides
invitations"); and, on AWS, `SelfService` until the door exists.

**Exit:** a test per refusal.

#### A7: the example

The hybrid shop declares `Shopper` self-service and `Merchandiser`, `Fulfilment` and `Admin`
provisioned — staff are made from the accounts file locally and by `provision-accounts` on AWS; the
local root drops any hand-written registration key.

**Exit:** the live walk: a shopper signs up, a merchandiser address cannot sign up and is answered
exactly as a closed role is, `Fulfilment` cannot be declared self-service, and closing `Shopper`
hides the link.

### As built 2026-10-25

Commit `9c37bf50f`, local platform only. What each step became:

| Step | Where | What landed |
|---|---|---|
| [A1](#a1-the-strategy-and-the-declared-table) | `reventless/spec` `Admission` | `strategy<'role>`, `declare` over the plugin's own `Roles.t`, `validate`, the JSON and structure forms (`toDefs`/`fromDefs`), an unknown strategy refused |
| [A2](#a2-the-policy-per-role) | the plugin's `RegistrationPolicy` | keyed by role; a self-service role reads as open while nothing is recorded |
| [A3](#a3-sign-up-names-the-role) | `SignUp`, `Registrations`, `CreateRegisteredPrincipal` | `Register` names one role; the ledger's events record `roles` as a set; the principal is created in every role's group. **A command that grants several roles at once does not exist yet** — see [R3](#r3-the-ledger-takes-an-invitation-a-reissued-code-and-a-withdrawal) |
| [A4](#a4-marked-doors-written-into-the-shells-config) | `let admissionDoor` on a door's spec; `Platform_SelfRegistration`; the local `Platform` | the generator collects marked doors into the structure; the platform writes `selfRegistration: {start, complete, roles}` into `config.json` once every structure has landed; since 2026-10-25 also `openRoles`, the marked view's list query |
| [A5](#a5-a-public-read-of-the-open-roles) | `RegistrationWindows` | a view of which roles are open now; anonymous read doors throttled like the writes |
| [A6](#a6-checks-at-start-and-deploy) | `reventless/spec` `AdmissionCheck`, called by the local `Platform` | refused at start, naming the role: an elevated group self-service; no start-and-complete door; no anonymous door on this platform; no messaging or identity provider; a role by invitation when no structure marks an invite door. **Not called on AWS**, which today would refuse every self-service role since it admits no anonymous caller |
| [A7](#a7-the-example) | the hybrid shop's `Admission.res` | shoppers self-service, staff provisioned; `Roles.t` grew to the four roles |

Pinned by `AdmissionTest`, `Platform_SelfRegistrationTest`, and the plugin's GWTs. The live walk
of [A7](#a7-the-example) is not recorded here.

**What the slices read, and why it matters next.** The sign-up translation reads `Admission.table`
to pick the default role, and the principal creator reads `Role.groupOf`. Both are the plugin's own
modules, which is right for a chapter copied into one app and is exactly what stops the chapter
being installed as a package: see [R2](#r2-a-packaged-slice-reads-the-apps-declaration).

## Making the chapter reusable — planned 2026-10-25

### In plain words

The registration chapter exists once, inside the hybrid shop's plugin, with that shop's roles and
that shop's admission table compiled in. Every other app that wants a self-service role copies it,
as the trait plan said hosts would until the trait is extracted
([Phase C](trait-contact-verification.md#phase-c--extract-writing-the-procedure-down-as-you-go)).
A plugin cannot be published as a package, because a plugin is per app: it carries the app's roles.
What can be published is its **slices**. So the road to reuse is: let a plugin list slices from an
installed package, let such a slice read the app's declaration without importing the app's module,
and publish the chapter as a library of slices the hybrid shop's plugin lists instead of carrying.

Two facts shape the steps. **A door relays only to a slice of its own plugin**: a published command
goes to the plugin's topic on both platforms, so a door that invites has to be a slice of the same
plugin as the ledger it writes, which is why the ledger's invitation arms are open and `@noApi` and
the door that reaches them may come from another package. And **the ledger's arms are generally
useful** whichever door reaches them: a reissued code serves a sign-up as much as an invitation, and
a withdrawal is an administrator cancelling a pending registration.

### Steps

Numbered R1 to R4. **R** stands for *reusable*.

#### R1: a plugin lists slices an installed package provides

The generator scans `src/` for slices and writes the composition. It gains a way for a plugin to
name slices from a package its `rescript.json` depends on: a list beside the discovered ones, read
off the compiled modules so the compiler checks them, in the generated `Plugin.res` and in the
structure, with the chapter of each recorded as the plugin's.

**Exit:** a test plugin lists one packaged slice; its structure and its GraphQL API show it as the
plugin's own; `generate` is byte-identical for a plugin that lists none.

**Built 2026-10-25.** `src/plugin.json` lists `slicesFrom: [{package, with?}]`. The generator
finds the package in the nearest `node_modules`, scans its `src/` as it scans the plugin's, and
aliases every module it found at the top of `Plugin.res`
(`module SignUp = RegistrationSlices.SignUp`), so the rest of the composition is generated from
bare names exactly as for the plugin's own files and the compiler checks each alias. Everything the
generator reads off source (`targetName`, `@@reventless.async`, `@@reventless.systemCallable`,
`admissionDoor`, identities) is read from the package, and the chapter is the folder the package
files the slice under. A body opening `module Make = (` is applied to the module `with` names, the
seam [R2](#r2-a-packaged-slice-reads-the-apps-declaration) uses. Refused, naming the file: a package
not installed, one with no namespace written out, one providing anything but slices, one providing
nothing, a functor body with no `with`, and a stem the plugin also uses. Pinned by
`PackagedSlicesTest` on a fixture plugin and package; regenerating every plugin in the repository
changed no file. The structure-and-API half of the exit is carried by
[R4](#r4-the-chapter-is-published-as-a-library-of-slices), where the hybrid shop composes a real
package: an alias composes a slice through the same factory call as a file of the plugin's own, so
there is no second path for the structure to differ on.

#### R2: a packaged slice reads the app's declaration

A packaged `SignUp` cannot import the app's `Admission`. Two shapes: the slices are functors over a
small module the app supplies, with its `Roles.t` and its table, so a misspelled role stays a compile
error; or the platform hands the table to its slices at construction, read off the structure. Decide
here; *recommendation:* the functor, because the declaration was designed to be checked by the
compiler, and the structure already carries the table for the platform's own reads.

**Exit:** the registration slices built with the chosen shape; the hybrid shop's plugin supplies its
roles and table and nothing else of its own to them.

**Built 2026-10-25, with [R4](#r4-the-chapter-is-published-as-a-library-of-slices), in one
commit:** a functor body only compiles once something applies it, and only a packaged one is applied
([R1](#r1-a-plugin-lists-slices-an-installed-package-provides)). The functor was taken. Three bodies
read the table, and each is now `module Make = (App: Reventless.Admission.Declaration) => {…}`:
`RegistrationPolicy_Decision`, `Registrations_Decision` and `SignUp_Translation`. The rest of each
file stays outside the functor. `Declaration` is `{let table: Admission.t}`, which a plugin's
`src/Admission.res` satisfies as written, so the shop's table is still checked against its
`Roles.t` by the compiler. The policy's own rule, `AllowRoles([Admin])`, names the framework's
administrator through a `Roles` module declared inside the spec, so the package has no top-level
`Roles` beside the app's.

#### R3: the ledger takes an invitation, a reissued code and a withdrawal

`Registrations` gains three `@noApi` commands, reachable only through a door: `Invite({email, roles,
invitedBy, requestedAt})`, which claims the address and records who invited and as what, with the set
of roles [A3](#a3-sign-up-names-the-role) left room for; `ReissueChallenge`, which voids the current
code and records a new one; and `Withdraw`, which releases the address. The events say which arm
produced them, so a sender can word an invitation differently from a sign-up. Whether an invitation's
window is longer than a sign-up's is keyed by purpose in the challenge rules.

**Exit:** GWT per command; the completion door settles an invited registration into every invited
role's group with no change to itself; nothing in the hybrid shop reaches the three commands, since
it declares no role by invitation.

**Built 2026-10-25**, in the package. The commands are `Invite`, `ReissueRegistrationChallenge`
and `WithdrawRegistration` — the last two named in full beside `IssueRegistrationChallenge`, since
a bare `Withdraw` says nothing about what — and each records an event of its own:
`RegistrationInvited`, `RegistrationChallengeReissued`, `RegistrationWithdrawn`.

- **`Invite`** checks the app's table, not the policy: the policy says whether visitors may sign
  themselves up, and an invitation is not that. Every role must be declared `Invitation`, or the
  inviter is refused `NotByInvitation`, naming the role; an empty set is refused `NoRoleToGrant`.
  These are the ledger's first errors. Every arm a visitor reaches still answers `Ok`; an inviter
  is signed in and is owed the reason. Who may invite — the inviter's own roles against the table's
  `by` — is the door's to check, once
  [a door is handed its caller](done/a-door-is-handed-its-caller.md); the ledger records `invitedBy`. An
  address holding an account, or a claim that has not lapsed, is not invited. A visitor's sign-up
  cannot take over an invited address while the invitation holds.
- **`ReissueRegistrationChallenge`** voids the code and its spent attempts, and the sender mints
  and sends a new one. Only a code that went out is voided: a reissue while the first code is still
  on its way would leave the ledger holding whichever arrived first. It is held to the resend
  cooldown, so a door reaching it cannot flood an inbox.
- **`WithdrawRegistration`** releases a claim nobody has proved. A settled one is not withdrawn,
  because the account is already on its way.
- **The window is keyed by purpose**, in `RegistrationChallenge` beside the copied rules rather than
  in them, so the copy stays a copy: an invitation's code holds a week, a sign-up's a day. The
  sender words an invitation as one, and a reissued code as its claim was.

The scenarios run in the hybrid shop. Those its table can reach live in `Registrations_GWT`, where
an invitation is refused because the shop declares no role by invitation. The accepted invitations
run in `RegistrationsByInvitation_GWT`, over a table that admits staff by invitation: the same
slice under a different table. The completion door's several-roles case was already pinned by
`CreateRegisteredPrincipal_GWT`.

#### R4: the chapter is published as a library of slices

The registration slices move to a package of their own under `reventless/`, Apache 2.0, built with
[R2](#r2-a-packaged-slice-reads-the-apps-declaration)'s shape. The hybrid shop's plugin shrinks to
`Roles.res`, `Admission.res`, the copied challenge rules until the trait is extracted, and the list
[R1](#r1-a-plugin-lists-slices-an-installed-package-provides) reads. The example is the proof that
an app's registration plugin is a declaration plus a list.

**Exit:** the hybrid shop builds and its walk passes from the package; a second plugin in the test
suite lists the same slices with different roles.

**Built 2026-10-25** as `@reventlessdev/reventless-registration` (`reventless/registration`,
namespace `ReventlessRegistration`), with the files moved by `git mv` so their history follows them.
Two corrections to the step as written:

- **The copied challenge rules moved with the slices.** `ContactVerification` and its guards are
  read by the ledger and the challenge sender, and a package cannot read an app's module, so they
  live in the package until the trait's
  [Phase C](trait-contact-verification.md#phase-c--extract-writing-the-procedure-down-as-you-go)
  extracts them. The hybrid shop's plugin is `Roles.res`, `Admission.res`, `plugin.json`'s list,
  and what the tools generate from them.
- **The scenarios stay in the plugin**, as a trait's conformance suite stays in its hosts: they run
  against the shop's table, the lifecycle harvest finds them where it finds every plugin's, and the
  package ships no test code. The plugin compiles with `-open ReventlessRegistration`, so a scenario
  names a packaged slice by its bare name. A test of a functor body applies it itself; for a
  translation that needed a PPX change — the injected `FromSlice` now follows a module the test
  declares under the body's own name (`module SignUp_Translation =
  SignUp_Translation.Make(Admission)`) rather than naming the unapplied one.

Every scenario passes from the package (55), the capability manifest re-emits unchanged, and the
lifecycle model, the DCB scope golden and the GraphQL goldens do not move.

**Walked live from the package**, on an in-memory local platform run from a scratch directory with
its own accounts file and ports:

- The SDL shows the slices as the Registration plugin's own (`Registration_SignUp`,
  `Registration_CompleteRegistration`, `Registration_OpenRegistration`, …), and the shell's
  `config.json` carries `selfRegistration: {start: "Registration_SignUp", complete:
  "Registration_CompleteRegistration", roles: ["Shopper"]}`.
- A sign-up naming no role took the one self-service role, `Shopper`, and the log transport printed
  the code. A sign-up for `Merchandiser` answered `CommandAccepted` too, and recorded and sent
  nothing.
- A wrong proof was recorded as `ProofMismatch`; the right one settled, and the account appeared in
  the scratch accounts file in `Shopper` with a minted `u_` id. Signing in answered 200 with the
  chosen password and 401 with another; the password appears nowhere in the log.
- A second sign-up for the same address answered `CommandAccepted`, and the address got "Someone
  tried to register with your address".
- An administrator closed `Shopper`; `Registration_RegistrationWindows` showed it closed, and a
  sign-up then answered `CommandAccepted` and recorded nothing. Opening `Merchandiser` was refused
  `NotSelfService`; opening anything without the `Admin` role was refused `Forbidden`.

**The second plugin is not built:** no second app here needs registration, and a plugin made
only to list the slices would be an example nobody reads. What it would prove — that nothing in the
slices is the shop's — is carried instead by the package compiling with no app module in reach and by
`PackagedSlicesTest`, which composes a fixture package under a plugin of its own.

### Decisions

- The ledger's arms are open and reachable only through doors; the framework ships the sign-up and
  completion doors and no invite door. A door another package provides is a slice of the app's
  plugin, by [R1](#r1-a-plugin-lists-slices-an-installed-package-provides).
- A plugin stays per app. What is published is slices; the roles and the table never leave the app.

## Switching it on and off, and the AWS door — planned 2026-10-25

### In plain words

Two things are missing before a deployment on AWS can let visitors sign up, and one of them is
missing on both platforms.

**Switching.** An administrator can already open and close a self-service role with
`OpenRegistration` and `CloseRegistration`, live and logged, on the local platform. What is
missing is the **starting state**: [A2](#a2-the-policy-per-role) made a declared self-service
role open while nothing is recorded, everywhere. The wanted behavior differs by platform. Locally a
self-service role starts **open**, and an administrator may close it. On AWS it starts **closed**,
and an administrator opens it for a while — for a demo, say — with an end, and it closes again by
itself, with no deploy. And there is no screen for it: the commands are reachable by any client
signed in as an administrator, but the shell offers no switch.

**The AWS door.** Everything a sign-up needs exists on AWS — SES sends the code, the Cognito
provider creates the account
([Step 3c, AWS half](identity-is-a-capability-not-a-cognito-handle.md#step-3c-aws-half--the-cognito-provider--built-2026-10-22)),
and the pool's own sign-up stays `adminOnly` — except four things: a door a caller who is not
signed in can reach, the limit on that door, a deployed stash for the password, and the deploy's
admission check and shell configuration, which today run on the local platform only. And a public
URL needs three guards besides the limit before any role is opened on it: a check that a person,
not a script, is signing up; a mail sender that cannot be turned against strangers; and an alarm on
the bill. The limit bounds one source; these bound many.

This section plans both. Steps [DW1](#dw1-a-starting-state-per-platform) to
[DW4](#dw4-a-switch-for-the-administrator) are the switch, useful locally at once;
[DW5](#dw5-a-narrow-door-for-visitors-on-aws) to [DW8](#dw8-the-admission-check-and-the-shells-configuration-on-aws)
are the door on AWS, [DW10](#dw10-a-check-that-a-person-is-signing-up) to
[DW12](#dw12-an-alarm-on-the-bill) the guards, and [DW9](#dw9-the-example-on-aws-and-the-walk) the
walk once both are in. The admission per role, the ledger and the doors do not change.

### Decisions

- **The starting state is deploy configuration; the switch is domain state.** This is the layer
  [Where each knob lives](#where-each-knob-lives--and-only-one-layer-is-config) named — "the safe
  default at first boot" — and [A2](#a2-the-policy-per-role) skipped. What a deployment starts with
  is a fact of the environment (a laptop or a public URL), so it is configuration; what an
  administrator did since is recorded and wins.
- **Open locally, closed on AWS, by default; a deployment may say otherwise.** A developer
  registering on their own machine should not need a command first; a public URL should not accept
  strangers until someone decides so.
- **An open window that ends returns to the starting state**, not to closed. On AWS that is closed,
  which is the point of a demo window; locally it is open, which is what nothing-recorded means
  there. This replaces "past its end, `Open` refuses exactly as `Closed` does" — which said the same
  thing while the only starting state was open-for-a-closed-deployment.
- **Who may switch is unchanged:** `RegistrationPolicy` is `AllowRoles([Admin])`, refused to
  anyone else by the server on both platforms. The shell hiding the switch from others is
  convenience, not the gate.
- **The door for visitors is a second, narrow API**, as the identity plan's
  [Step 3b](identity-is-a-capability-not-a-cognito-handle.md#step-3b--the-aws-door-decided-2026-09-11-deferred)
  decided; the platform API keeps its two auth types and goes on refusing `AllowAnonymous` fields.
- **The door and its guards are deployed together, never one at a time.** The AWS deploy refuses a
  self-service role unless the door, the limit, the person check, the bounded sender and the bill
  alarm are all in place ([DW8](#dw8-the-admission-check-and-the-shells-configuration-on-aws)). A
  closed starting state does not relax this: a demo opens the role on a public URL.
- **The guards are part of the framework,** as the limit is: they are safety, and a deployment
  should not have to assemble them to be safe.

### Open questions

Numbered DWQ1 to DWQ3.

**DWQ1. How does the ledger learn the starting state?** A `decide` reads events and the command,
not configuration. **Recommendation:** the sign-up door stamps it onto `Register`, as it already
stamps the arrival time — the platform hands its inbound translations the setting beside the
capabilities it hands them, filled from each platform's configuration. `Register` is `@noApi`, so
no caller can forge it, and the ledger stays a pure function of what it is told. The policy slice
needs nothing: from nothing recorded, both `OpenRegistration` and `CloseRegistration` record.

**DWQ2. What authenticates the narrow door?** Three shapes:

| Shape | For | Against |
|---|---|---|
| A second AppSync API, API key only, holding exactly the `AllowAnonymous` fields | the shell speaks GraphQL to it as to the platform API; AppSync hands the resolver the source address the limit needs; the risk sits in one small API | the key ships in `config.json` (it identifies, it does not protect); a key expires within a year; no `AppSync_ApiKey` binding exists |
| A guest role from a Cognito identity pool, IAM on the platform API | no key; IAM can name single fields | a third kind of caller on the platform API's IAM directive, which the platform's own callers use; an identity pool to provision; the shell signs requests |
| An HTTP API and a Lambda of its own, no auth | nothing to rotate | not GraphQL: a second client path in the shell and a second request shape for the same doors |

**Recommendation:** the first. It is the "separate narrow door" Step 3b chose, it keeps one request
shape, and treating the key as a public identifier is honest — the protection is the limit
([DW6](#dw6-the-limit-on-aws)) and the oracle-safe answers, as on the local platform. Each deploy
renews the key before it expires.

**DWQ3. Does the switch need a command line too?** **Recommendation:** not now. The shell's switch
([DW4](#dw4-a-switch-for-the-administrator)) serves the demo case, and the command is an ordinary
mutation any signed-in client can send; a command line is cheap to add when a deployer without a
browser asks.

### Steps

Numbered DW1 to DW12. **DW** stands for *the door and the window*.

#### DW1: a starting state per platform

`Reventless.Admission.initially = InitiallyOpen | InitiallyClosed` in spec, beside
`AnonymousRequestLimit` and read the same way: `REVENTLESS_SELF_REGISTRATION_INITIALLY` locally,
`platform:selfRegistrationInitially` on AWS, `open` or `closed`, anything else refused rather than
defaulted. Unset, the local platform reads open and AWS reads closed.

**Exit:** the type and its parse, with a test that a mistyped value refuses; each platform's
default pinned by a test.

#### DW2: the ledger and the policy read it

The policy's state gains a third arm for nothing recorded (`Unset | Open(until?) | Closed`), and
from it both commands record. The ledger reads the stamped starting state
([DWQ1](#open-questions)) where the policy is unset or its window has passed. The view
`RegistrationWindows` is unchanged: it holds what was recorded, and a role with no row reads as the
starting state.

**Exit:** GWT in the hybrid shop for each starting state: unset reads as it; closing from unset
open and opening from unset closed both record; a window past its end reads as the starting state;
a role not declared self-service is refused whatever the starting state.

*DW1 and DW2 as built (2026-11-22):* `Reventless.Admission.initially` (`InitiallyOpen` |
`InitiallyClosed`, written `open` / `closed`), `parseInitially` refusing anything else and
`initiallyFrom` reading a platform's setting over its default; the local platform reads
`REVENTLESS_SELF_REGISTRATION_INITIALLY` (`LocalSelfRegistration`, open when unset), a deployed
function the same variable, which the stack's `platform:selfRegistrationInitially` will set
(`AwsSelfRegistration`, closed when unset). The setting reaches the doors as
`Capabilities.selfRegistrationInitially`, beside what the platform can do: `Capabilities.none`
says closed, the test fake open. The sign-up door stamps it onto `Register` (`initially?`); the
ledger reads a role with nothing recorded, and one past its window's end, as that starting state
if the role is self-service, and a request stamped with none as open, which is what it meant
before. The policy slice's own state gained `Unset`, from which opening and closing both record.
The hybrid shop's scenarios cover each starting state, unset and past a window's end, and a role
not self-service under an open start.

#### DW3: the shell is told the starting state

`Platform_SelfRegistration.config` gains `initially` (`"open"` or `"closed"`), written into
`config.json` by the platform. The shell's
[`SelfRegistration.openRoles`](https://github.com/ReventlessDev/reventless-ui/blob/HEAD/reventless/ui-core/src/shell/auth/SelfRegistration.res)
reads a role with no row, and one whose window has passed, as `initially`; a key without the field
reads as open, which is what every key written before meant.

**Exit:** a test on the collection per starting state; the shell's tests for a closed start (no
link offered until a row opens it) and for an older key.

#### DW4: a switch for the administrator

`RegistrationPolicy` marks itself (`let admissionDoor = Reventless.Admission.Policy`), and the key
gains `policy`, its mutation, so the shell names no plugin. The shell shows a *Registration* panel
to a session in the administrator's group: one line per self-service role, saying open or closed
and until when, with **Open for…** (an hour, a day, until closed) and **Close**. It sends the
existing commands; nothing new on the server.

**Exit:** the panel's tests in the shell (hidden to other sessions, the commands sent, the line
following the view); a live walk on the local platform closing and reopening `Shopper` and seeing
the login page follow.

*DW3 and DW4 as built, the platform's half (2026-11-22):* the `selfRegistration` key gains
`initially` (`open` or `closed`, as the platform starts; the local platform writes its own) and
`policy: {open, close}`, the two mutations of the slice marked `Reventless.Admission.Policy`:
the command whose name starts with `Open` and the one whose name starts with `Close`, left out
unless both are there. `RegistrationPolicy` marks itself, and the generator now reads the mark
on a `StateChange/` spec too. The shell's half is built in `reventless-ui`.

#### DW5: a narrow door for visitors on AWS

The AWS adapter routes every `AllowAnonymous` field — the doors marked `Start` and `Complete`, and
the `OpenRoles` view — to a second AppSync API authenticated by an API key only
([DWQ2](#open-questions)), instead of refusing them; the platform API never carries them. The
resolvers are the ones the platform API would have had: the inbound translation entry point and the
view's query, handed an anonymous caller. Needs an `AppSync_ApiKey` binding in
`rescript/pulumi-aws`. A field that is `AllowAnonymous` is refused only where the deployment does
not host the narrow API.

**Exit:** `AppSync_AdapterTest`: anonymous fields land on the narrow API and nowhere else, the
platform API's SDL is unchanged for a deployment with none; the key's expiry is renewed by a
redeploy.

*As built (2026-11-22), not yet deployed:* a plugin stack hosts the narrow API
(`AppSync_VisitorApi`: an AppSync API whose only authorization is an API key, its role, and the
key, which lives a year less a day from the start of the deploy's day, so a redeploy renews it
and changes it at most once a day). `AppSync_VisitorSchema` says what goes where: the fields
whose rule is `AllowAnonymous` leave the plugin's own schema, with the subscriptions that
announced one of them, and make the narrow API's, with the types they reach and no other, and no
directive. The doors' resolvers are made on the narrow API (no subscriptions there); a view for
visitors gets the resolvers it would have had, on a data source of the narrow API whose role
may read the view's table and nothing more. The plugin stack exports `visitorApiEndpoint` and
`visitorApiKey` for [DW8](#dw8-the-admission-check-and-the-shells-configuration-on-aws). A
deployment that hosts no narrow API refuses the fields as before. Needed the `AppSync.ApiKey`
binding. Not yet shown on a deployed stack: that the schema document AppSync accepts, and the
key's renewal; [DW9](#dw9-the-example-on-aws-and-the-walk) walks both.

#### DW6: the limit on AWS

Two layers. **The exact limit:** the narrow API's resolvers apply `AnonymousRequestLimit`, read
from `platform:anonymousRequestLimit`, per source address as AppSync reports it, counted in a
DynamoDB table whose items expire with their window, and answer the same `Throttled` rejection as
the local platform. The query counts like the writes. The count is kept under a keyed hash of the
address, never the address, which is personal data, and no log line prints it. **A coarse ceiling:**
a web application firewall rate rule on the narrow API only, set well above the exact limit, so a
flood from one source is turned away before it runs a function; its windows cannot express the
configured one, which is why it is the ceiling and not the limit.

**Exit:** tests over a fake table for the count, the window and the rejection; the firewall rule on
the narrow API and not on the platform API; no address in a stored row or a log line; in the walk
([DW9](#dw9-the-example-on-aws-and-the-walk)), the request past the limit answers `Throttled`.

*As built (2026-11-22), not yet deployed:*

- **The exact limit** is the plugin's command function's (`VisitorLimit_Ops`,
  `AnonymousLimiter_DynamoDb`): the same fixed windows as the local limiter, one item per door,
  source and window in a count table of the plugin stack (`AppSync_VisitorLimit.table`, the
  stash table's shape: expiring items, no backup), counted up by an atomic add. The source is
  stored as a keyed fingerprint (the deployment's fingerprint key, under a purpose of its own),
  never as the address, and no line prints it. A function with no fingerprint key or no table
  admits nobody.
- **A door** on the narrow API marks its request as a visitor's and passes the first address of
  the forwarded-for header; the function counts it before anything is relayed and answers the
  local platform's `Throttled` rejection past the limit.
- **A view** on the narrow API begins every Query resolver with a step that asks the same
  function (`__visitorLimit`), and answers an error of type `Throttled` where it is not
  admitted, as the local platform answers an error rather than an empty page. A view for
  visitors in a plugin with no command function is refused at deploy.
- **The limit** is `platform:anonymousRequestLimit` on the platform stack, refused there when
  mistyped, exported, and handed to the plugin stacks' functions as
  `REVENTLESS_ANONYMOUS_REQUEST_LIMIT`. Beside it, and the same way,
  `platform:selfRegistrationInitially` and the secret `platform:fingerprintKey`, which no
  platform stack had and the doors need: an address is fingerprinted before it is a key.
- **The coarse ceiling** is a WAF rate rule on the narrow API only (`makeCeiling`): per source
  address, ten times the configured limit and never under 100 in five minutes, no sampled
  requests. Needed `WafV2.WebAcl` and `WafV2.WebAclAssociation` bindings.

Not yet shown on a deployed stack: the header AppSync passes, the rule's association, and the
request past the limit answering `Throttled` ([DW9](#dw9-the-example-on-aws-and-the-walk)).

#### DW7: the stash on AWS

A `Stash` backend over DynamoDB: `put` with an expiry attribute, `take` as a delete returning the
old item, so a value is handed over once even under two concurrent takes, and an expired item read
as `None` because DynamoDB removes expired items late. Encrypted at rest with the table's key. The
grant follows the declaration, as Cognito's does: only the functions whose slices declare `Stash`.
The deploy's refusal for `Stash` goes.

**Exit:** tests for take-once, a late expiry read as gone, and the grant following the declaration.

*As built (2026-11-22):* `Stash_DynamoDb_Backend` over a table of one item per key (`id`,
`value`, `expiresAt` in seconds): `put` writes, `take` deletes and reads what the delete
returned, and answers `None` for an item past its time that DynamoDB has not removed yet. The
platform stack always makes the table (`Stash_DynamoDb_Table`: on demand, expiry on `expiresAt`,
no point-in-time recovery, since a backup would keep a secret for weeks) and exports `stash` and
`stashArn`. A plugin stack hands `STASH_TABLE` to its functions and grants `PutItem` and
`DeleteItem` on the one table only where a slice declares `Stash`: to the automation function
for an outbound slice, and to the command function for a door. A plugin deployed against a
platform stack from before the table is refused if it declares the need, and told to deploy the
platform again. The command function now hands a door unguessable material, the stash and the
starting state (`DoorCapabilities`); a door declaring any other need is still refused there.
Not yet read from the stack's configuration: `platform:selfRegistrationInitially`, which
[DW8](#dw8-the-admission-check-and-the-shells-configuration-on-aws) hands the functions; until
then a deployed function reads closed.

#### DW8: the admission check and the shell's configuration on AWS

The AWS deploy calls `AdmissionCheck` as the local platform does at start
([A6](#a6-checks-at-start-and-deploy)); "no door for visitors on this platform" now passes where the
narrow API is hosted. One refusal is new and AWS's own: a self-service role on a deployment that
lacks any of the limit ([DW6](#dw6-the-limit-on-aws)), the person check
([DW10](#dw10-a-check-that-a-person-is-signing-up)), the bounded sender
([DW11](#dw11-a-bounded-mail-sender)) or the bill alarm ([DW12](#dw12-an-alarm-on-the-bill)),
naming what is missing. The shell configuration the AWS platform writes gains the
`selfRegistration` key, with the narrow API's address and key. The shell sends the start, complete
and open-roles calls there and everything else to the platform API.

**Exit:** a test per refusal on the AWS path, the guards' one included; the written key; the
shell's test that the three calls go to the narrow address with the key and no signed-in token.

*As built (2026-11-22), not yet deployed. One thing differs from the step as written:* the
narrow API's address and key belong to a plugin stack, which is deployed after the platform
stack has written `config.json`, so the platform cannot write them there. Decided 2026-11-22:
`config.json` names where the settings will be (`selfRegistrationUrl`, on every deployed
platform), and the plugin stack that has the doors writes that file,
`self-registration.json`, beside `config.json` in the host shell's bucket (the platform stack
exports `hostShellBucket`). The file is the `selfRegistration` key's content plus `endpoint`
and `apiKey`. A shell reads a file that is not there as no sign-up. The local platform keeps
writing the key inline.

- **The admission check** runs in the plugin stack's deploy, as the local platform's does at
  start, with a door for visitors counted as there.
- **The guards' refusal** (`AppSync_VisitorGuards`): a plugin declaring a self-service role is
  refused unless the deployment has a fingerprint key, the person check
  ([DW10](#dw10-a-check-that-a-person-is-signing-up)), the bounded sender
  ([DW11](#dw11-a-bounded-mail-sender)) and the bill alarm
  ([DW12](#dw12-an-alarm-on-the-bill)), naming each that is missing.
- **The shell** (`reventless-ui`) fetches the file at boot when `config.json` has no inline
  key, and sends the start, complete and open-roles calls to `endpoint` with the key and no
  signed-in token; the administrator's switch stays on the platform API.

#### DW9: the example on AWS, and the walk

The hybrid shop's AWS root hosts the registration plugin, starting closed, with
[DW5](#dw5-a-narrow-door-for-visitors-on-aws) to [DW8](#dw8-the-admission-check-and-the-shells-configuration-on-aws)
and [DW10](#dw10-a-check-that-a-person-is-signing-up) to [DW12](#dw12-an-alarm-on-the-bill) in place.
It deploys on every push, as now, and a closed start means nothing is open to visitors between
demos.

**Exit:** the walk on a deployed stack: the login page offers no sign-up; an administrator opens
`Shopper` for an hour in the panel and the link appears; a visitor passes the person check, signs
up, the code arrives by SES, the account is created in the `Shopper` group of a pool whose own
sign-up is `adminOnly`, and the visitor signs in; a sign-up without the check's token, a second
sign-up for the address and one while closed are answered alike, and the address is told of the
second; the request past the limit is throttled; closing hides the link at once, and an unclosed
window closes at its end; a deploy missing a guard is refused. SES in its sandbox delivers only to
verified addresses, so the walk uses one until the account has production access.

*Walked 2026-11-22 on the hybrid shop's `alpha` stack, through the APIs rather than the shell,*
with Cloudflare's Turnstile test keys (which pass every token) and mail logged rather than sent.
What held:

- The shell's settings file names the doors, `Shopper`, the closed start, the narrow API and the
  site key, and no secret. The narrow API refuses a call without its key.
- Closed: no open window; a sign-up without a token is refused with the plain message; one with a
  token is accepted and records nothing, so no code is mailed.
- An administrator opens `Shopper` for an hour; a sign-up with a token logs the code mail; the
  proof and a password make a confirmed account in the `Shopper` group of a pool whose own sign-up
  is admin-only, and it signs in.
- A second sign-up for the address is answered alike and the address is told someone tried.
- The eleventh read of the open roles in an hour from one source is throttled.
- Closing: a sign-up afterwards is answered alike and mails nothing.

Three faults the deploy found, each fixed: a door declaring the person check was refused by an
older stash-only rule; the narrow API's key raced its schema; the limit's step asked for the
command function before it was built. The walk found a fourth: a deployed function imported a
packaged functor's file, which holds only `Make`, so the generated plugin now names its applied
modules. Not yet walked: a bad token refused (needs real Turnstile keys), mail by SES, an unclosed
window closing at its end, the shell's widget in a browser (needs the UI released), and a deploy
missing a guard refused (tested, not deployed).

#### DW10: a check that a person is signing up

A capability, as messaging is: the sign-up door asks it to verify a token the form sends, before it
relays anything, and a missing or failed token is answered as every other sign-up and records
nothing. The local platform's provider always passes, so the laptop walk is unchanged; on AWS a
hosted check, chosen in a short analysis first — a puzzle-free hosted check, and a self-hosted
proof-of-work provider for deployments that cannot send visitors to a third party. The configuration
names the provider and its public site key; the shell's sign-up form renders the widget it names.
The provider's secret is deployment configuration, never in `config.json`.

**Exit:** the analysis's choice recorded here; GWT for a sign-up with no token, a bad token and a
good one; the shell's test that the widget renders and its token is sent.

*Decided 2026-11-22, from the analysis
[A check that a person is signing up](../analysis/a-check-that-a-person-is-signing-up.md#recommendation):*
Cloudflare Turnstile only, with no self-hosted provider for now. The deploy refuses a
self-service role until the check is configured, so no provider is chosen silently
([PQ1](../analysis/a-check-that-a-person-is-signing-up.md#open-questions)). A check that cannot be
asked refuses the sign-up, says so, and raises an alarm
([PQ2](../analysis/a-check-that-a-person-is-signing-up.md#open-questions)).

*As built (2026-11-22), not yet deployed. Two things differ from the step as written:*

- **A failed check is said, not answered alike.** The door refuses with "the check that a person
  is signing up did not pass; try it again", the same for every address, so it tells nothing about
  one. Answered alike, a person whose token expired would wait for mail that never comes.
- **No provider name.** With one provider, the configuration is its two keys:
  `platform:personCheckSiteKey` and the secret `platform:personCheckSecret`, both or neither. A
  second provider would add a setting that names it.

What is built:

- **The capability** `PersonCheck` in spec: `verify(~token)` answers yes, `Rejected` or
  `Unavailable`. `Capabilities.none` cannot be asked; the local platform's passes everyone. A
  capability need of the same name, declared by `SignUp`, so the AWS deploy refuses a plugin with
  the door and no check.
- **The door** asks it first and relays nothing on either no. `SignUp`'s input gains an optional
  `personCheck`, the widget's token, kept out of audit rows.
- **On AWS**, `PersonCheck_Turnstile` posts the secret and token to Turnstile's verification
  address, without the visitor's address
  ([PQ3](../analysis/a-check-that-a-person-is-signing-up.md#open-questions)), and waits five
  seconds at most. A missing token is a no without a call. Turnstile's own failure or a wrong
  secret is `Unavailable`. The command function gets the secret; the shell's
  `self-registration.json` gets `personCheck: {siteKey}`. An unavailable check writes a metric
  line, and a plugin stack with a sign-up door has an alarm on it to the operator.
- **The guards' refusal** ([DW8](#dw8-the-admission-check-and-the-shells-configuration-on-aws))
  now counts the check as present when both keys are set.

- **The shell** (`reventless-ui`) reads `personCheck: {siteKey}`, draws the Turnstile widget,
  keeps the submit disabled until it has a token, sends it as `personCheck`, and resets the widget
  after a refusal. An entry it cannot read offers no sign-up. No Content-Security-Policy is set
  anywhere, so none had to allow Turnstile's script.

A command function in a VPC (a Postgres event log) has no route to Turnstile without a NAT
gateway; it would refuse every sign-up, and the alarm would say so.

#### DW11: a bounded mail sender

The SES sender records bounces and complaints and keeps the addresses on the account's suppression
list, so a mailbox that refused once is not mailed again. A daily cap on registration mail,
configuration with a small default, stops the sender for the rest of the day and raises the alarm of
[DW12](#dw12-an-alarm-on-the-bill) rather than a bill; a sign-up past the cap is answered as every
other. The "someone tried" notice stays at one an hour per address.

**Exit:** a suppressed address is not mailed; the cap stops the sender and the alarm fires, both on a
fixture stack.

*As built (2026-11-22), not yet deployed:* where the platform has a messaging sender, its stack
makes an SES configuration set (`Platform_Guards`) that suppresses bounced and complained-about
addresses, and every send names it, so one that refused once is not mailed again. Per stack
rather than the account's own list setting, which is one per account and would be claimed by
every deployment in it. The slice that mails visitors marks itself
(`let admissionDoor = Reventless.Admission.Mail`, on `SendRegistrationChallenge`); for it, the
automation function counts the day's mail in the plugin stack's count table and refuses past
`platform:registrationMailDailyCap` (default 50), not retried, with a metric line the
deployment's alarm counts (`Messaging_DailyCap`, `AutomationMailCap`). The "someone tried"
notice keeps its hour per address, in the ledger. Not built: a sender that stops on its own
bounce rate, which SES's own reputation measures do for the account.

#### DW12: an alarm on the bill

A budget on the platform stack covering mail, the identity provider and API requests, notifying an
operator address from configuration when a threshold is crossed. The threshold is configuration,
raised without a code change.

**Exit:** the budget and its notification exist on a deployed stack; a deploy without an operator
address for it is refused where a self-service role is declared.

*As built (2026-11-22), not yet deployed:* `platform:operatorAddress` names the operator. With
it, the platform stack makes a topic for the deployment's alarms with an email subscription
(confirmed once, from the address), and a monthly budget, `platform:billAlarmMonthlyUsd`
dollars (default 20), on SES, Cognito, AppSync and WAF, which writes to the address at 100 %,
actual and forecast. A budget filters by service across the account, so it counts every
deployment in the account that uses them: an upper bound. The cap on registration mail alarms
on the same topic. Without an address the guards' check refuses a self-service role, naming
the setting.

## Verification

- ✅ Duplicate registration is indistinguishable from a fresh one to an anonymous caller, and the
  existing account receives the different message. This is the security test.
- ✅ A policy change racing a registration is caught by the append condition rather than slipping
  through — pinned by the ledger's decision query in `Registrations_GWT`.
- ✅ An abandoned registration expires and releases its claim tag; the address is registrable again.
- ✅ `Closed` refuses at `decide`, not only in the client.
- ✅ The whole flow runs locally end to end with the log transport and no AWS.
- On AWS, once a door exists, the flow completes against a pool whose own sign-up is `adminOnly` —
  nothing here leans on the provider's self-service. Walked in
  [DW9](#dw9-the-example-on-aws-and-the-walk).
- ✅ The bound is taken: past its end, an `Open` window refuses exactly as `Closed` does, with no event
  recorded to close it.
- Full build warning-free, whole suite green.

## Honesty ledger

- **Read off code:** `Platform_Stack.res`'s `preventUserExistenceErrors: ENABLED` on both pool paths;
  the messaging capability's config rationale, quoted; the local log transport's behavior; and the
  capability-layer facts recorded in the identity plan. *Added 2026-09-11:* `provision-identity
  --sign-up-mode` applies only when the script **creates** a pool — an existing one is adopted unchanged
  — and a stack given a supplied pool ignores `platform:signUpMode`, so a supplied pool's sign-up
  setting cannot be flipped by any supported path.
- **Asserted from outside the repo:** that `AdminCreateUser` succeeds on a pool with
  `AllowAdminCreateUserOnly: true` — the flag's documented purpose, and what lets the pool stay shut
  while `createPrincipal` works. Confirm when the Cognito provider is built.
- **Design proposal, not validated:** the mode table, the three-knob decomposition, the three layers,
  the bounded `Open`, and every claim about what a later per-organization layer will want. The scope-keying and claim-tag
  instructions are cheap insurance argued from that unvalidated shape — they are worth taking anyway,
  because both are single fields now and migrations later.
- **Not investigated:** the UI half; GDPR erasure of a registration that never completed; whether the
  AppSync Events API's auth config tolerates an unauthenticated mutation on the same API; and what the
  local platform does about two processes writing the user store at once.
