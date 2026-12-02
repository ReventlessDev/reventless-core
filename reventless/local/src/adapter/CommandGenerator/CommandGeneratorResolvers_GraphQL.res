// GraphQL mutation resolvers for in-memory CommandGenerator.
//
// Two-phase registration for both Aggregate and DCB StateChangeSlice mutations:
//   Phase 1 (synchronous): Plugin_Builder/Dcb_Builder calls register/registerDcb via hooks
//     during construct(). This registers SDL fields and resolver stubs in GraphQL_Server
//     immediately — before Output.apply chains fire.
//   Phase 2 (async, inside Output.apply):
//     - Aggregates: AggregateRuntime_Builder calls handleResolversEvent then make().
//     - DCB: Dcb_Builder calls bindHandler() directly.

@@warning("-44")
open ReventlessCore

type api = unit
type runtimeParts = LocalRuntimeEnvironment.parts

// -- Identity extraction from GraphQL context ---------------------------------
// graphql-yoga's `context` factory in DomainGraphQL_Server.buildAuthContext
// runs LocalAuth.authenticate per request and attaches the resolved
// `Identity.t` to `ctx.identity`. Resolvers read it from there; fallback to
// anonymous only when ctx is malformed.

let extractIdentity = (ctx: JSON.t): Reventless.Identity.t => {
  try {
    switch (ctx->Obj.magic)["identity"]->Nullable.toOption {
    | Some(id) => (id: Reventless.Identity.t)
    | None => Reventless.Identity.anonymous
    }
  } catch {
  | _ => Reventless.Identity.anonymous
  }
}

// -- Authorization rejection --------------------------------------------------
// Returns a `CommandRejected` outcome with a fresh msgId so the GraphQL union
// resolves consistently — matches the existing CommandResult contract.

let rejectForbidden = (~field: string): JSON.t =>
  CommandTopic.commandOutcomeToJson(
    Rejected({
      msgId: ReventlessCore.Message.uuid(),
      errorCode: Reventless.CommandOutcome.code(Forbidden),
      errorDetail: Some(`Mutation.${field}: identity is not authorized`),
      cause: AccessRefusal,
    }),
  )

// -- Limit on anonymous doors ---------------------------------------------------
// A door whose rule admits callers who are not signed in is counted per source
// address, whoever the caller turns out to be. See `LocalAnonymousLimit`.

@get @return(nullable) external sourceAddressOf: JSON.t => option<string> = "sourceAddress"
@get @return(nullable) external userAgentOf: JSON.t => option<string> = "userAgent"
@get @return(nullable) external languageOf: JSON.t => option<string> = "language"
@get @return(nullable) external acceptLanguageOf: JSON.t => option<string> = "acceptLanguage"

/** What the request says of itself, for the command fields `RequestOrigin` marks. */
let originOf = (ctx: JSON.t): CommandGenerator.origin => {
  sourceAddress: ?(ctx->sourceAddressOf),
  userAgent: ?(ctx->userAgentOf),
  language: ?(ctx->languageOf),
  acceptLanguage: ?(ctx->acceptLanguageOf),
}

let rejectThrottled = (~field: string): JSON.t =>
  CommandTopic.commandOutcomeToJson(
    Rejected({
      msgId: ReventlessCore.Message.uuid(),
      errorCode: Reventless.CommandOutcome.code(Throttled),
      errorDetail: Some(`Mutation.${field}: too many requests from this source; retry later`),
      cause: InfrastructureFailure,
    }),
  )

/** `Some(rejection)` when `rule` admits anonymous callers and this request's
    source has spent its allowance for the door. */
let throttled = (~rule: Reventless.Authorization.permission, ~field, ~ctx): option<JSON.t> =>
  switch rule {
  | AllowAnonymous
    if !LocalAnonymousLimit.admit(
      ~kind=Door,
      ~door=field,
      ~source=ctx->sourceAddressOf->Option.getOr("unknown"),
    ) =>
    Some(rejectThrottled(~field))
  | _ => None
  }

// -- Plugin status gate -------------------------------------------------------
// Set by the platform after Admin.construct to wire a per-mutation lookup against
// the Plugin read model. Takes a mutation field name (e.g. "Catalog_Product_Add"),
// returns `Some((errorCode, errorDetail))` if the mutation should be rejected,
// or `None` otherwise. Platform_* admin mutations are exempt — the gate function
// should return None for them. The error code distinguishes the two off-tiers
// from `docs/analysis/plugin-lifecycle-tiers.md`:
//   - `PluginUnavailable` — tier 1 (Disconnected); retryable.
//   - `PluginInactive`    — tier 2 (Inactive);     admin-controlled, do not retry.
// Wrapping a ref instead of a functor argument keeps the module callable as-is
// from existing call sites.

let pluginStatusGate: ref<option<string => option<(string, string)>>> = ref(None)
let setPluginStatusGate = fn => pluginStatusGate := Some(fn)
let resetPluginStatusGate = () => pluginStatusGate := None

// The plugin, not the model, is what said no.
let rejectPluginStatus = (~field: string, ~errorCode: string, ~detail: string): JSON.t =>
  CommandTopic.commandOutcomeToJson(
    Rejected({
      msgId: ReventlessCore.Message.uuid(),
      errorCode,
      errorDetail: Some(`Mutation.${field}: ${detail}`),
      cause: InfrastructureFailure,
    }),
  )

let checkPluginStatus = (~field: string): option<JSON.t> =>
  switch pluginStatusGate.contents {
  | Some(gate) =>
    switch gate(field) {
    | Some((errorCode, detail)) => Some(rejectPluginStatus(~field, ~errorCode, ~detail))
    | None => None
    }
  | None => None
  }

let capitalize = s => s->String.charAt(0)->String.toUpperCase ++ s->String.slice(~start=1)

// -- CommandResult SDL types --------------------------------------------------
// Source of truth lives in GraphQL_FragmentGenerator.commandResultSdlTypes so
// the AWS stitched schema and the in-memory graphql-yoga server agree on the
// CommandResult shape. We join the 4 declarations into a single SDL block for
// the in-memory server's registerTypes API.
// Registered unconditionally: registerTypes dedupes identical blocks, so on
// the scoped domain server every plugin scope gets its own copy (keeping each
// subgraph standalone-valid, mirroring the AWS source-API SDL) while repeat
// registrations within one scope/instance collapse to a single definition.

let commandResultSdl = GraphQL_FragmentGenerator.commandResultSdlTypes->Array.join("\n\n")

let ensureCommandResultTypes = (server: ReventlessGraphqlServer.GraphQL_ServerInstance.t) =>
  server.registerTypes(~sdlTypes=[commandResultSdl])

// Re-export the shared encoder. Source of truth is
// CommandTopic_Helpers.commandOutcomeToJson — same encoder is also reused by
// the AWS Lambda direct-invocation entry point so both surfaces produce
// AppSync-compatible CommandResult payloads.
let commandOutcomeToJson = CommandTopic.commandOutcomeToJson

let extractCommandName = (fieldName: string) => {
  let parts = fieldName->String.split("_")
  parts->Array.get(parts->Array.length - 1)->Option.getOr(fieldName)->capitalize
}

// -- Shared SDL derivation helpers --------------------------------------------

let extractVariantSchema = (commandSchema: S.t<unknown>, ~index=0) =>
  switch commandSchema {
  | AnyOf({anyOf}) => anyOf->Array.get(index)->Option.getOr(commandSchema)
  | _ => commandSchema
  }

// Find the variant index in commandSchema that matches the constructor name
// extracted from `field` (e.g. `Platform_Plugin_Activate` → `Activate`). When
// the auto-flow filters @noApi variants out of `fields` but passes the
// unfiltered commandSchema, position-based lookup mismatches names against
// variant payloads — e.g. it would marry the `Platform_Plugin_Deactivate`
// field name to the `Connect(pluginDefinition)` variant schema, leaking a
// stale `_0` payload arg into the SDL. Looking up by name avoids that.
let variantIndexForField = (commandSchema: S.t<unknown>, ~field: string): int => {
  let cname = extractCommandName(field)
  let allNames = Reventless.DcbTag.extractAllVariantNames(commandSchema)
  allNames->Array.indexOf(cname)
}

let deriveSdlField = (~fieldName, variantSchema: S.t<unknown>) =>
  switch GraphQL_FragmentGenerator.deriveMutationFieldFromObject(
    ~fieldName,
    ~collectedTypes=[],
    ~seenTypes=Set.make(),
    variantSchema,
  ) {
  | Some(field) => field
  | None => `  ${fieldName}: CommandResult!`
  }

// -- Per-field handler refs ---------------------------------------------------
// Populated by register()/registerDcb() with empty refs; bound by make() or
// bindHandler() when generateCommand becomes available.

let handlerRefs: dict<ref<option<CommandGenerator.commandGenerator>>> = Dict.make()

// Run a command through its generator, letting a failure that describes the
// caller's own request reach them.
//
// Without this every such failure arrives as "Unexpected error /
// INTERNAL_SERVER_ERROR": yoga masks anything that is not a `GraphQLError`, so
// a payload that does not decode and a database outage read identically from
// outside. Only errors core marked as the caller's are unwrapped — everything
// else propagates untouched and stays masked, which is what masking is for.
let runCommand = async (
  generateCommand: CommandGenerator.commandGenerator,
  payload: CommandGenerator.payload,
) =>
  try await generateCommand(payload)->Effect.runPromise catch {
  | e if ReventlessCore.Plugin_ResolverError.isCallerFault(e) =>
    let message =
      e->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("invalid command")
    throw(
      switch ReventlessCore.Plugin_ResolverError.refusedOf(e) {
      | Some({field, rule}) => GraphQL_CallerError.badUserInputRefused(message, ~field, ~rule)
      | None => GraphQL_CallerError.badUserInput(message)
      },
    )
  }

// -- register (Phase 1 — synchronous, Aggregates) ----------------------------
// Called by Plugin_Builder via aggregateMutationResolverHook before any
// Output.apply chains fire. Registers SDL + resolver stubs in GraphQL_Server.

let register = (
  ~fields: array<string>,
  ~commandSchema: S.t<unknown>,
  ~authorizationOf: string => Reventless.Authorization.permission,
  ~server: ReventlessGraphqlServer.GraphQL_ServerInstance.t,
) => {
  ensureCommandResultTypes(server)
  // Aggregate commands target a specific instance — prepend id: ID!
  let sdlFields = fields->Array.map(field => {
    let variantIndex = variantIndexForField(commandSchema, ~field)
    let sdl = deriveSdlField(
      ~fieldName=field,
      extractVariantSchema(commandSchema, ~index=variantIndex),
    )
    if sdl->String.includes("(") {
      sdl->String.replace(`${field}(`, `${field}(id: ID!, `)
    } else {
      sdl->String.replace(`${field}:`, `${field}(id: ID!):`)
    }
  })

  let resolvers = Dict.make()
  fields->Array.forEach(field => {
    let handlerRef = ref(None)
    handlerRefs->Dict.set(field, handlerRef)
    let commandName = extractCommandName(field)
    let resolver: ReventlessGraphqlServer.GraphQL_ServerInstance.resolverFn = async (
      _root,
      args,
      ctx,
    ) => {
      switch handlerRef.contents {
      | Some(generateCommand) =>
        switch checkPluginStatus(~field) {
        | Some(rejected) => rejected
        | None =>
          let identity = extractIdentity(ctx)
          let rule = authorizationOf(commandName)
          if !Reventless.Authorization.isAllowed(rule, identity) {
            rejectForbidden(~field)
          } else if throttled(~rule, ~field, ~ctx)->Option.isSome {
            rejectThrottled(~field)
          } else {
            let payload: CommandGenerator.payload = {
              command: commandName,
              arguments: args->Obj.magic,
              meta: {user: identity.userId, info: `Mutation.${field}`},
              identity,
              origin: originOf(ctx),
            }
            let outcome = await runCommand(generateCommand, payload)
            outcome->commandOutcomeToJson
          }
        }
      | None => JSON.Encode.null
      }
    }
    resolvers->Dict.set(field, resolver)
  })

  server.registerMutations(~sdlFields, ~resolvers)
}

// -- registerDcb (Phase 1 — synchronous, DCB StateChangeSlices) ---------------
// Called by Dcb_Builder via dcbMutationResolverHook. Registers SDL + resolver
// stubs for DCB mutations. Unlike aggregate mutations, DCB commands use tagged
// ID field(s) (e.g., itemId, or composite-partition members) — the envelope id
// is the command's value of its slice's partition key, taken inside
// makeGenerateCommand, so the resolver just forwards args verbatim.

let registerDcb = (
  ~fieldName: string,
  ~commandSchema: S.t<unknown>,
  ~authorizationOf: string => Reventless.Authorization.permission,
  ~server: ReventlessGraphqlServer.GraphQL_ServerInstance.t,
) => {
  ensureCommandResultTypes(server)
  // Derive the constructor from the field name's trailing `_` segment (mirrors the
  // aggregate resolver). A single-command slice's `Plugin_Slice` resolves to its sole
  // constructor (slice name == constructor); a multi-command slice's `Plugin_Ctor`
  // resolves to `Ctor`. Position 0 was previously hardcoded, which dropped every
  // non-first constructor of a multi-command slice.
  let constructorNames = Reventless.DcbTag.extractAllVariantNames(commandSchema)
  let variantIndex = variantIndexForField(commandSchema, ~field=fieldName)
  let variantSchema = extractVariantSchema(
    commandSchema,
    ~index=variantIndex >= 0 ? variantIndex : 0,
  )
  let sdlFields = [deriveSdlField(~fieldName, variantSchema)]

  // Extract TAG (variant constructor name) for routing
  let tag =
    (
      variantIndex >= 0 ? constructorNames->Array.get(variantIndex) : constructorNames->Array.get(0)
    )->Option.getOr(fieldName)

  let handlerRef = ref(None)
  handlerRefs->Dict.set(fieldName, handlerRef)

  let resolver: ReventlessGraphqlServer.GraphQL_ServerInstance.resolverFn = async (
    _root,
    args,
    ctx,
  ) => {
    switch handlerRef.contents {
    | Some(generateCommand) =>
      switch checkPluginStatus(~field=fieldName) {
      | Some(rejected) => rejected
      | None =>
        let identity = extractIdentity(ctx)
        let rule = authorizationOf(tag)
        if !Reventless.Authorization.isAllowed(rule, identity) {
          rejectForbidden(~field=fieldName)
        } else if throttled(~rule, ~field=fieldName, ~ctx)->Option.isSome {
          rejectThrottled(~field=fieldName)
        } else {
          let payload: CommandGenerator.payload = {
            command: tag,
            arguments: args->Obj.magic,
            meta: {user: identity.userId, info: `Mutation.${fieldName}`},
            identity,
            origin: originOf(ctx),
          }
          let outcome = await runCommand(generateCommand, payload)
          outcome->commandOutcomeToJson
        }
      }
    | None => JSON.Encode.null
    }
  }

  let resolvers = Dict.make()
  resolvers->Dict.set(fieldName, resolver)
  server.registerMutations(~sdlFields, ~resolvers)
}

// -- bindHandler (Phase 2 — direct binding) -----------------------------------
// Binds a generateCommand function to a pre-registered resolver stub.
// Used by DCB StateChangeSlices via dcbMutationBindHook.

let bindHandler = (~field: string, ~generateCommand: CommandGenerator.commandGenerator) => {
  switch handlerRefs->Dict.get(field) {
  | Some(handlerRef) => handlerRef.contents = Some(generateCommand)
  | None => ()
  }
}

// -- Pending handler slot (Phase 2, Aggregates) -------------------------------

let pending: ref<option<CommandGenerator.commandGenerator>> = ref(None)

let handleResolversEvent = (generateCommand: CommandGenerator.commandGenerator) => {
  pending.contents = Some(generateCommand)
  Pulumi.Output.make((event, _context) => event->generateCommand)
}

// -- make (Phase 2 — inside Output.apply, Aggregates) -------------------------
// Binds the real generateCommand to resolver stubs created by register().

let make: CommandGenerator_Adapter.resolversMaker<unit, runtimeParts> = (
  ~name as _,
  ~api as _,
  ~fields,
  ~commandSchema as _,
  ~runtime as _,
  ~resources as _,
  ~opts as _,
) => {
  let generateCommand = switch pending.contents {
  | Some(fn) =>
    pending.contents = None
    fn
  | None => JsError.throwWithMessage("CommandGeneratorResolvers_GraphQL.make: no pending handler")
  }

  // Bind generateCommand to the pre-registered resolver stubs
  fields->Array.forEach(field => {
    switch handlerRefs->Dict.get(field) {
    | Some(handlerRef) => handlerRef.contents = Some(generateCommand)
    | None => ()
    }
  })

  {resources: []}
}
