// InboundTranslationSlice callback: parses external input, translates it into
// commands, checks each against its own rule, and publishes them. Runtime-pure,
// since the deployed DCB command Lambda imports it.

@schema
type auditStatus =
  | Success
  | Failure

@schema
type auditRow = {
  input: string,
  status: auditStatus,
  targetIds?: array<string>,
  commandCount?: int,
  error?: string,
  receivedAt: string,
  /** Absent on rows written before the slice had a second door. */
  door?: ReventlessInfra.InboundTranslationSlice.door,
  /** Who called the door: their `userId`, `anonymous` for a caller who is not
      signed in. Absent where the platform acted for itself, and on rows written
      before doors were handed their caller. */
  caller?: string,
}

/** A refused caller is access, a failed publish the platform; anything else is
    the translation refusing its input. */
let rejectionCauseOf = (errorCode: string): CommandTopic_Helpers.refusalCause =>
  if errorCode == Reventless.CommandOutcome.code(Forbidden) {
    AccessRefusal
  } else if errorCode == Reventless.CommandOutcome.code(PublishFailed) {
    InfrastructureFailure
  } else {
    DomainRejection
  }

/** The `CommandResult` a `receive` outcome answers with: the first target as
    `entityId` (omitted when nothing was produced), the fan-out as `eventCount`. */
let receiveResultToOutcome = (
  result: ReventlessInfra.InboundTranslationSlice.receiveResult,
): CommandTopic.commandOutcome =>
  switch result {
  | Ok({requestId, targetIds, commandCount}) =>
    switch targetIds->Array.get(0) {
    | Some(entityId) => Accepted({msgId: requestId, entityId, eventCount: commandCount})
    | None => Accepted({msgId: requestId, eventCount: commandCount})
    }
  | Error({requestId, error, ?errorCode, ?cause}) =>
    let errorCode = errorCode->Option.getOr(Reventless.CommandOutcome.code(TranslationFailed))
    Rejected({
      msgId: requestId,
      errorCode,
      errorDetail: Some(error),
      cause: cause->Option.getOr(rejectionCauseOf(errorCode)),
    })
  }

/** The request a `receive` outcome belongs to, from either arm. */
let requestIdOf = (result: ReventlessInfra.InboundTranslationSlice.receiveResult): string =>
  switch result {
  | Ok({requestId}) | Error({requestId}) => requestId
  }

/** Remove one request's audit row from the in-memory log and hand it back. The
    log outlives a request in a warm process, so draining all of it would rewrite
    every row it ever held. */
let takeAuditRow = (auditLog: Dict.t<auditRow>, requestId: string): option<auditRow> => {
  let row = auditLog->Dict.get(requestId)
  auditLog->Dict.delete(requestId)
  row
}

/** Whether `caller` may send a command under `rule`. No caller, or a system
    (IAM) caller, is the platform acting for itself and passes every rule. */
let callerAdmits = (rule: Reventless.Authorization.permission, caller) =>
  switch caller {
  | None => true
  | Some(identity) =>
    switch Reventless.OwnerScope.classify(identity, ~elevated=[]) {
    | System => true
    | _ => Reventless.Authorization.isAllowed(rule, identity)
    }
  }

/** What an inbound mutation's resolver sends a deployed handler. `identity` is
    built by the resolver, and is null where the transport identified nobody. */
type doorInvocation = {
  fieldName: string,
  arguments: JSON.t,
  identity: Nullable.t<Reventless.Identity.t>,
}

/** The caller a door hands on: what its transport identified, else anonymous, so
    a door that lost the identity refuses rather than acts as the platform. */
let doorCaller = (identity: Nullable.t<Reventless.Identity.t>): Reventless.Identity.t =>
  identity->Nullable.toOption->Option.getOr(Reventless.Identity.anonymous)

/** Whether a slice's input is offered as a mutation: not when `externalInput`
    carries `@noApi`, which leaves the webhook as its only door. */
let exposesMutation = (externalInputSchema: S.t<unknown>): bool =>
  !ApiNoApiHelpers.isNoApi(externalInputSchema)

/** Refuse a slice with neither door, which nothing could ever reach. */
let checkReachable = (~plugin: string, ~slice: string, ~mutation: bool, ~webhook: bool) =>
  if !mutation && !webhook {
    JsError.throwWithMessage(
      `${plugin}: inbound translation slice ${slice} has @noApi on externalInput and declares no endpoint, so nothing can reach it`,
    )
  }

/**
One mutation of a slice. A slice whose `externalInput` is a record has one, named
after the slice, its arguments the record's fields. One whose input is a variant
has one per case, `<Plugin>_<Slice>_<Case>`, its arguments that case's fields:
GraphQL has no input that is one of several shapes, and a caller sending one
message should be held to that message's required fields. The webhook door stays
one URL either way, its body saying which case it is.
*/
type mutationDoor = {
  fieldName: string,
  /** What the field's arguments are read from: the input, or one case of it. */
  schema: S.t<unknown>,
  /** The case this field sends, where the input is a variant. */
  case?: string,
}

let caseOf = (member: S.t<unknown>): option<string> =>
  switch member {
  | Object({properties}) => SchemaWalker.tagConstOf(properties)
  | String({const: ?Some(name)}) => Some(name)
  | _ => None
  }

/** The mutations a slice's input is offered as, a case marked `@noApi` left out. */
let mutationDoors = (~plugin: string, ~slice: string, externalInputSchema: S.t<unknown>): array<
  mutationDoor,
> => {
  let whole = Api_Naming.sliceMutationField(~plugin, ~slice)
  switch externalInputSchema {
  | AnyOf({anyOf}) =>
    let excluded = ApiNoApiHelpers.excludedByMembers(externalInputSchema)
    anyOf->Array.filterMap(member =>
      member
      ->caseOf
      ->Option.filter(case => !(excluded->Array.includes(case)))
      ->Option.map(case => {
        fieldName: Api_Naming.inboundCaseMutationField(~plugin, ~slice, ~case),
        schema: member,
        case,
      })
    )
  // A variant of one case is an object with a tag: one field, which still names its case.
  | _ => [{fieldName: whole, schema: externalInputSchema, case: ?caseOf(externalInputSchema)}]
  }
}

/** A mutation's arguments as the input its slice parses: the case's tag put back,
    which the field's name carried. A case that holds nothing is its name alone. */
let inputOf = (door: mutationDoor, arguments: JSON.t): JSON.t =>
  switch (door.case, door.schema, arguments) {
  | (Some(case), String(_), _) => JSON.String(case)
  | (Some(case), _, Object(fields)) =>
    JSON.Object(Dict.fromArray(Array.concat([("TAG", JSON.String(case))], fields->Dict.toArray)))
  | (Some(case), _, _) => JSON.Object(Dict.fromArray([("TAG", JSON.String(case))]))
  | (None, _, _) => arguments
  }

/**
Each command published as its own slice's. A translation's commands may go to
several slices, and the one `targetName` its spec names can stand for only one of
them; `sliceOf` answers the slice that declares a command, and a command none
declares (an aggregate's) keeps the service it was given.
*/
let retargeted = (
  msgs: array<Reventless.Message.commandJson>,
  ~sliceOf: string => option<string>,
): array<Reventless.Message.commandJson> =>
  msgs->Array.map(msg =>
    switch msg.commandJson->Reventless.Message.variantNameOfJson->sliceOf {
    | Some(service) if service != msg.meta.service => {...msg, meta: {...msg.meta, service}}
    | _ => msg
    }
  )

/** The fields an input marks `@sensitive`, in any of its cases. */
let sensitiveFields = (externalInputSchema: S.t<unknown>): array<string> =>
  switch externalInputSchema {
  | AnyOf({anyOf}) =>
    anyOf
    ->Array.flatMap(Reventless.Sensitive.fieldNames)
    ->Array.reduce([], (acc, name) => acc->Array.includes(name) ? acc : [...acc, name])
  | schema => Reventless.Sensitive.fieldNames(schema)
  }

/** What an audit row holds in place of a sensitive value. */
let withheld = JSON.String("[withheld]")

/**
The input as an audit row may hold it: every field `externalInput` marks
`@sensitive` replaced by [withheld].

The row is stored, and readable by operators, so a password a registration door
receives would otherwise sit there for as long as the row does. Redacted by the
field names the schema declares rather than by guessing at values, and on the raw
JSON rather than the decoded input, so a request that failed to decode is
redacted all the same.
*/
let redactInput = (inputJson: JSON.t, ~sensitive: array<string>): JSON.t =>
  switch inputJson {
  | Object(fields) if sensitive != [] =>
    fields
    ->Dict.toArray
    ->Array.map(((name, value)) => (name, sensitive->Array.includes(name) ? withheld : value))
    ->Dict.fromArray
    ->JSON.Object
  | other => other
  }

/**
A raw body as an audit row may hold it. A body that does not parse cannot be
redacted field by field, so a slice with sensitive fields keeps none of it.
*/
let redactBody = (body: string, ~sensitive: array<string>): string =>
  switch sensitive {
  | [] => body
  | _ =>
    switch JSON.parseOrThrow(body) {
    | json => json->redactInput(~sensitive)->JSON.stringify
    | exception _ => "[withheld: unreadable, and this input carries sensitive fields]"
    }
  }

module type T = {
  module Spec: Reventless.InboundTranslationSlice.Spec
  module Translation: Reventless.InboundTranslationSlice.Translation with module Spec := Spec

  /** The audit log -- maps request ID to audit row. */
  let auditLog: Dict.t<auditRow>

  /** Receive external input, translate it, and publish commands. With
      `~publishJsonsAndWait`, the caller hears the first command the target
      refused instead of an acceptance. */
  let receive: (
    ReventlessInfra.CommandTopic.publishJsons,
    JSON.t,
    ~capabilities: Reventless.Capabilities.t,
    ~publishJsonsAndWait: CommandTopic_Helpers.publishJsonsAndWait=?,
    ~caller: Reventless.Identity.t=?,
    ~door: ReventlessInfra.InboundTranslationSlice.door=?,
  ) => promise<ReventlessInfra.InboundTranslationSlice.receiveResult>

  /** Record a webhook request refused before it could be read, and reject it. */
  let refuse: (
    ~body: string,
    ~errorCode: string,
    string,
  ) => ReventlessInfra.InboundTranslationSlice.receiveResult

  /** The slice's webhook route, if its spec declares an endpoint. */
  let webhook: option<InboundTranslationSlice_Webhook.route>
}

module Make = (
  Spec: Reventless.InboundTranslationSlice.Spec,
  Translation: Reventless.InboundTranslationSlice.Translation with module Spec := Spec,
): (T with module Spec = Spec and module Translation := Translation) => {
  module Spec = Spec
  module Translation = Translation

  let auditLog: Dict.t<auditRow> = Dict.make()

  let sensitive = sensitiveFields(Spec.externalInputSchema->S.castToUnknown)

  let now = () => Date.make()->Date.toISOString

  // External input has no upstream meta, so each command starts a correlation
  // chain. `service` names the command's target, on which its events dispatch.
  let makeMeta = (): Reventless.Message.meta => Message.generateMeta(~service=Spec.targetName)

  let messageOf = (exn, fallback) =>
    exn->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr(fallback)

  // One audit row per request, whatever the outcome.
  let failWith = (~requestId, ~input, ~door, ~caller=?, ~errorCode=?, ~cause=?, error) => {
    auditLog->Dict.set(requestId, {input, status: Failure, error, receivedAt: now(), door, ?caller})
    Error({ReventlessInfra.InboundTranslationSlice.requestId, error, ?errorCode, ?cause})
  }

  let succeed = (~requestId, ~inputJson, ~door, ~caller=?, targetIds) => {
    let commandCount = targetIds->Array.length
    auditLog->Dict.set(
      requestId,
      {
        input: inputJson->redactInput(~sensitive)->JSON.stringify,
        status: Success,
        targetIds,
        commandCount,
        receivedAt: now(),
        door,
        ?caller,
      },
    )
    Ok({ReventlessInfra.InboundTranslationSlice.requestId, targetIds, commandCount})
  }

  // Encoded with the command's schema, the one its target decodes with.
  let encode = ((targetId, cmd): (string, Spec.command)): result<
    Reventless.Message.commandJson,
    string,
  > =>
    try Ok({
      id: targetId,
      meta: makeMeta(),
      commandJson: cmd->Reventless.Util_Sury.toJson(Spec.commandSchema),
    }) catch {
    | exn =>
      EffectLogger.logError(
        ~comp=`InboundTranslationSlice(${Spec.name})`,
        `failed to encode command: ${messageOf(exn, "unknown")}`,
      )->Effect.runSync
      Error("failed to encode command")
    }

  let receive = async (
    publishJsons: ReventlessInfra.CommandTopic.publishJsons,
    inputJson: JSON.t,
    ~capabilities: Reventless.Capabilities.t,
    ~publishJsonsAndWait: option<CommandTopic_Helpers.publishJsonsAndWait>=?,
    ~caller: option<Reventless.Identity.t>=?,
    ~door: ReventlessInfra.InboundTranslationSlice.door=Mutation,
  ): ReventlessInfra.InboundTranslationSlice.receiveResult => {
    let publishJsons = CommandSent.announcing(
      ~comp=`InboundTranslationSlice(${Spec.name})`,
      publishJsons,
    )
    let publishJsonsAndWait =
      publishJsonsAndWait->Option.map(wait =>
        CommandSent.announcingAndWaiting(~comp=`InboundTranslationSlice(${Spec.name})`, wait)
      )
    let requestId = Uuid.v4()
    let callerId = caller->Option.map(identity => identity.userId)
    let fail = (~errorCode=?, ~cause=?, error) =>
      failWith(
        ~requestId,
        ~input=inputJson->redactInput(~sensitive)->JSON.stringify,
        ~door,
        ~caller=?callerId,
        ~errorCode?,
        ~cause?,
        error,
      )
    let succeed = succeed(~requestId, ~inputJson, ~door, ~caller=?callerId, ...)
    let parsed = try Ok(inputJson->S.parseOrThrow(~to=Spec.externalInputSchema)) catch {
    | exn => Error(messageOf(exn, "invalid input"))
    }

    switch parsed {
    | Error(msg) => fail(msg)
    | Ok(input) =>
      // A throw is the translation failing, not the platform: it is the input's
      // answer, recorded like any other refusal.
      switch try await Translation.translate(input, ~capabilities, ~caller) catch {
      | exn => Error(messageOf(exn, "translate failed"))
      } {
      | Error(msg) => fail(msg)
      | Ok(pairs) =>
        switch pairs->Array.reduce(Ok([]), (acc, pair) =>
          switch (acc, encode(pair)) {
          | (Ok(msgs), Ok(msg)) => Ok(msgs->Array.concat([msg]))
          | (Error(_) as failed, _) => failed
          | (_, Error(msg)) => Error(msg)
          }
        ) {
        | Error(msg) => fail(msg)
        // Each command against its own rule, read by the name it encodes to; one
        // refused refuses the message.
        | Ok(msgs)
          if msgs->Array.some(({commandJson}) =>
            !callerAdmits(
              commandJson
              ->Reventless.Message.variantNameOfJson
              ->Spec.authorizationOf
              ->Reventless.Authorization.named,
              caller,
            )
          ) =>
          fail(
            ~errorCode=Reventless.CommandOutcome.code(Forbidden),
            `${Spec.name}: the caller is not authorized for every command this input translates into`,
          )
        | Ok([]) => succeed([])
        | Ok(msgs) =>
          try {
            let refusal = switch publishJsonsAndWait {
            | Some(wait) =>
              (await wait(msgs))->Array.findMap(outcome =>
                switch outcome {
                | Rejected({errorCode, errorDetail, cause}) =>
                  Some((
                    errorCode,
                    cause,
                    CommandTopic_Helpers.describeRefusal(~errorCode, ~errorDetail),
                  ))
                | Accepted(_) | Pending(_) => None
                }
              )
            | None =>
              await publishJsons(msgs)
              None
            }
            switch refusal {
            // The first refusal answers; any other is in its own log line.
            | Some((errorCode, cause, error)) => fail(~errorCode, ~cause, error)
            | None => succeed(pairs->Array.map(((targetId, _)) => targetId))
            }
          } catch {
          | exn =>
            fail(
              ~errorCode=Reventless.CommandOutcome.code(PublishFailed),
              messageOf(exn, "publish failed"),
            )
          }
        }
      }
    }
  }

  let refuse = (~body, ~errorCode, error) =>
    failWith(
      ~requestId=Uuid.v4(),
      ~input=body->redactBody(~sensitive),
      ~door=Webhook,
      ~errorCode,
      error,
    )

  let webhook =
    Spec.endpoint->Option.map(endpoint =>
      InboundTranslationSlice_Webhook.routeOf(~slice=Spec.name, endpoint)
    )
}
