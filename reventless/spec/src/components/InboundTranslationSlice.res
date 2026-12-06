/**
Module types for a DCB inbound translation slice: external input (a webhook, an
API call) translated into domain commands by an anti-corruption layer, triggered
through `operations.receive` rather than by events.

`Spec` holds the types, schemas and target; `Translation` the `translate` function.
The slice moves no lifecycle of its own — its target owns that.
*/
/**
How a sender proves a webhook request is theirs: an HMAC-SHA256 over the raw
body, hex-encoded, in `header` (after `prefix`, e.g. `"sha256="`). With
`timestampHeader`, the signed text is `<timestamp>.<body>` and a timestamp more
than `toleranceSeconds` (default 300) from now is refused, so a captured request
cannot be replayed later. `secret` names the shared secret, never its value: the
platform reads it from `REVENTLESS_WEBHOOK_SECRET_<SECRET>`, which may list
several, comma-separated, while one is being rotated.
*/
type signature = {
  header: string,
  prefix?: string,
  timestampHeader?: string,
  toleranceSeconds?: int,
  secret: string,
}

/** Who may call a webhook. `Open` admits anybody, as an anonymous caller. */
type webhookAuth =
  | Open
  | SignedBody(signature)

type webhookMethod =
  | @as("POST") Post
  | @as("PUT") Put

/** How the URL is served. On AWS, a Lambda Function URL on the plugin's command
    handler, every slice's webhook a path under it. */
type webhookTransport = FunctionUrl

/**
A URL beside the slice's mutation, for a sender that only posts JSON to an
address. `path` is the slice's segment under the plugin's webhook base URL. A
request that passes `auth` acts as a signed-in caller holding `role` (none when
absent); each command it translates into is checked against its own rule, as on
the mutation.
*/
type endpointConfig<'role> = {
  path: string,
  method?: webhookMethod,
  auth: webhookAuth,
  role?: 'role,
  transport?: webhookTransport,
}

module type Spec = {
  /** Logical name of this inbound translation slice (used as a component prefix). */
  let name: string
  let moduleUrl: string

  /** The external input type received from the outside world. Must carry `@schema`.
      A record is one message. A variant is several, a case each: the webhook's
      body says which in `TAG`, and each case is a mutation of its own,
      `<Plugin>_<Slice>_<Case>`. */
  @schema
  type externalInput

  /** The command type produced by the anti-corruption layer. Must carry `@schema`. */
  @schema
  type command

  /** Name of the aggregate or StateChangeSlice that receives the produced command.
      Where the commands go to several slices, the first of them: each command is
      published as the slice's that declares it. */
  let targetName: string

  /** The foreign system this slice receives from (e.g. `"SupplierFeed"`), drawn as a
      box outside the plugin. Injected as `None` by `@@reventless.spec`. */
  let externalSystem: option<string>

  /** The roles this spec's rules name: its plugin's `Roles.t`, which the PPX
      supplies; `Role.name` where the plugin declares none. */
  type role
  /** Each command's rule, by constructor name. The door admits a caller
      satisfying any command's rule; each command the input translates into is
      then checked against its own, and one refused refuses the whole input.
      Defaults to `AllowAuthenticated`. */
  let authorizationOf: string => Authorization.rule<role>

  /** The slice's webhook URL, if it has one. Injected as `None` by
      `@@reventless.spec`. */
  let endpoint: option<endpointConfig<role>>

  /** The platform capabilities `translate` reaches for, as on an outbound slice:
      `[]` for one that only maps input to commands. A named need reaches the
      plugin's `requiredCapabilities` and the deploy gate. */
  let capabilityNeeds: array<CapabilityNeed.t>
}

/** The translate function. */
module type Translation = {
  module Spec: Spec

  /**
  External input into `(targetId, command)` pairs; `Ok([])` is an idempotent
  no-op, `Error(msg)` rejects the input.

  Async and handed `~capabilities` so a door can act on what it receives before
  any command exists — set a password, create a principal — where the input must
  reach a provider and must not reach the log. A field that carries such a value
  is marked `@sensitive` on `externalInput`, which keeps it out of the slice's
  audit row too.

  Handed `~caller` too: who called the door, as its transport identified them
  (`Identity.anonymous` for a caller who is not signed in), or `None` where the
  platform acts for itself. A door that must look at the caller before it
  decides — an invitation only some roles may send — refuses here, before any
  capability is touched; each command it returns is still checked against the
  caller's rule afterwards, so reading the caller widens nothing. A translation
  that only maps input ignores all three.
  */
  let translate: (
    Spec.externalInput,
    ~capabilities: Capabilities.t,
    ~caller: option<Identity.t>,
  ) => promise<result<array<(string, Spec.command)>, string>>

  /** File URL of this Translation module (`import.meta.url`). */
  let moduleUrl: string
}
