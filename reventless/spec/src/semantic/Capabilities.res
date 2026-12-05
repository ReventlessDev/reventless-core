/**
The platform capabilities a slice's `translate` is handed.

A plugin is provider-agnostic: it depends on `reventless-spec`, never on
`reventless-aws`, so it cannot name Amazon Location — and it should not want to.
What it can do is receive a function that geocodes, and let whoever assembled the
runtime decide what is on the other end. The same capability a client reaches
through a GraphQL field, plugin code reaches through here. (The object store has
only the client half so far — `Upload_Presign`; `Offload.resolve(~fetch)` has no
injected caller yet, and the accessor for it belongs in this record.)

Injected rather than looked up, and required rather than optional, because the
alternative is a slot filled at cold start that nothing enforces: ES modules
evaluate imports before the importing module's body, so "the entry point runs
first" is an assumption a bundling change can quietly break. A missing argument
does not compile; an unfilled slot fails on the first real address, in
production.

**A record, not a widening argument list.** Adding a capability later changes
this type, which breaks the handful of places that *construct* it — the
platforms, which is exactly where a new capability has to be wired anyway — and
leaves every `translate` reading `capabilities.geocode` untouched.
*/
type t = {
  /** Turn an address into ranked candidates. See `Geocoding.search`. */
  geocode: Geocoding.search,
  /** Send a message to a person, and say which channels this deployment can
      attempt at all. See `Messaging.provider`. */
  messaging: Messaging.provider,
  /** Make, group and unmake principals, and say which of those this
      deployment's provider can do at all. Administrative only — authenticating
      one is `Auth_Adapter.Provider`'s. See `IdentityProvider.t`. */
  identityProvider: IdentityProvider.t,
  /** Unguessable material and a one-way function over it. Injected rather than
      imported so a test can pin the secret a flow is about to use — a suite
      cannot assert what a flow does with a value it cannot predict. See
      `Secrets.t`. */
  secrets: Secrets.t,
  /** A value held for minutes outside the log and handed over once — the step
      between a door that receives a secret and the slice that may act on it only
      after a `decide`. See `Stash.t`. */
  stash: Stash.t,
  /** The language to write to a recipient in, and the deployment's catalogue to write
      it with. See `Text.t`. */
  text: Text.t,
  /** Tell one thing at the app's edge something, by kind and instance. See
      `Devices.t`. */
  devices: Devices.t,
  /** What a self-service role is while no administrator has opened or closed it:
      configuration of the deployment, handed to the doors beside what it can do, so
      the sign-up door stamps it onto the request. See `Admission.initially`. */
  selfRegistrationInitially: Admission.initially,
  /** Whether a person, not a script, is at the sign-up form. See `PersonCheck.t`. */
  personCheck: PersonCheck.t,
}

/**
The capability set of a platform that provisions nothing.

Every capability here answers `Unavailable`, which is a *modeled* outcome:
`translate` maps it to `Error`, the item is retried and the sweep surfaces it.
That is the behavior wanted for a deployment that simply has no geocoder — the
work stays queued and visible rather than being written off as a verdict on the
address, which is what `NoMatch` would mean.

Named so that a platform passing it is making a statement rather than filling in
a blank.
*/
let none: t = {
  geocode: async (~text as _) => Error(Unavailable("no geocoder is configured for this platform")),
  // `channels: []` and a retryable `send` say two different true things, and both
  // are needed. The empty list is what a deploy gate reads and what a preference
  // centre renders — offering a channel nothing can deliver on would collect a
  // subscription that never arrives. The send stays `Unavailable` rather than
  // `UnsupportedChannel` because a caller that got this far is looking at a
  // deployment gap, not at a fact about the recipient, and abandoning the message
  // would record the second.
  messaging: Messaging.makeProvider(~emailAndSms=[], ~pushServices=[], ~send=async (
    ~recipient as _,
    ~message as _,
  ) => Error(Unavailable("no messaging provider is configured for this platform"))),
  identityProvider: IdentityProvider.unavailable(
    ~reason="no identity provider is configured for this platform",
  ),
  // Refusing rather than falling back to a weak source. Every runtime has a
  // cryptographic one, so a platform reaching this arm has skipped wiring rather
  // than declined to provision — and a guessable token would be accepted
  // everywhere while looking exactly like a real one.
  secrets: Secrets.unavailable(~reason="no secret source is configured for this platform"),
  stash: Stash.unavailable(~reason="no stash is configured for this platform"),
  // Not unavailable: a deployment with no catalogue writes in English, which is a
  // complete answer rather than a gap.
  text: Text.sourceOnly,
  devices: Devices.unreachable(~reason="no devices provider is configured for this platform"),
  // Closed: a platform that says nothing about its starting state takes no stranger.
  selfRegistrationInitially: Admission.InitiallyClosed,
  // Refusing: a door with no check would let every script through.
  personCheck: PersonCheck.unavailable(~reason="no person check is configured for this platform"),
}

/**
One capability as a platform provisions it: the answer to "which provider, and is
it set up", in the terms a plugin declares its needs.

Each platform builds these from the same values that hand a slice its
capabilities, so what it says cannot disagree with what a slice is given.
*/
type provision = {
  need: CapabilityNeed.t,
  /** The provider as a short stable word: `log`, `ses`, `places`, `aws-location`,
      `account-store`, `cognito`, `memory`, `dynamodb`, `pass-all`, `turnstile`. */
  provider: string,
  /** Whether a slice reaching for it is served. */
  setUp: bool,
  /** What it is set up with, where one value names it: the sender, the place index. */
  detail?: string,
  /** Where it is not set up, what is missing, in one sentence naming the key to set. */
  missing?: string,
}

/** The needs the provisions meet: what `CapabilityNeed.unmet` reads against. */
let needsMet = (provisions: array<provision>): array<CapabilityNeed.t> =>
  provisions->Array.filterMap(p => p.setUp ? Some(p.need) : None)

/** A need a plugin declares that the platform does not meet. */
type unmetNeed = {need: CapabilityNeed.t, plugin: string, component: string}

/** What a platform provisions, and which declared needs it leaves unmet. */
type provisioned = {provisions: array<provision>, unmet: array<unmetNeed>}

/** The answer for plugins declaring `(capability, component)` pairs, per plugin. */
let answer = (
  ~provisions: array<provision>,
  ~declared: array<(string, array<(string, string)>)>,
): provisioned => {
  provisions,
  unmet: declared->Array.flatMap(((plugin, pairs)) =>
    CapabilityNeed.unmet(~declared=pairs, ~provisioned=needsMet(provisions))->Array.map((
      u
    ): unmetNeed => {need: u.need, plugin, component: u.component})
  ),
}

/** The refusal or warning for unmet needs: `CapabilityNeed.unmetMessage`, then each
    unmet need's `missing` sentence once. `None` when every need is met. */
let unmetMessage = (answer: provisioned): option<string> =>
  switch answer.unmet {
  | [] => None
  | unmet =>
    let needs =
      unmet->Array.reduce([], (acc, u) => acc->Array.includes(u.need) ? acc : [...acc, u.need])
    Some(
      CapabilityNeed.unmetMessage(
        unmet->Array.map((u): CapabilityNeed.unmet => {need: u.need, component: u.component}),
      ) ++
      needs
      ->Array.filterMap(need =>
        answer.provisions
        ->Array.find(p => p.need == need)
        ->Option.flatMap(p => p.missing)
        ->Option.map(m => `\n  ${CapabilityNeed.toString(need)}: ${m}`)
      )
      ->Array.join(""),
    )
  }
