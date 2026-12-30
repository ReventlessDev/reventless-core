type interceptResult = Allow | Deny(string)

type commandComponentKind = Aggregate | StateChangeSlice

type commandInterceptor = (
  ~identity: Reventless.Identity.t,
  ~componentName: string,
  ~componentKind: commandComponentKind,
  ~tag: string,
  ~args: JSON.t,
) => promise<interceptResult>

/** Module-level interceptor hook. None = passthrough (default). */
let commandInterceptorHook: ref<option<commandInterceptor>> = ref(None)

let registerCommandInterceptor = (interceptor: commandInterceptor) => {
  commandInterceptorHook.contents = Some(interceptor)
}

let clearCommandInterceptor = () => {
  commandInterceptorHook.contents = None
}

module type Spec = {
  let publishJsons: CommandGenerator.publishJsons
  let publishJsonsAndWait: option<CommandTopic.publishJsonsAndWait>
}

module type T = {
  let generateCommand: CommandGenerator.commandGenerator
}

/**
Overwrite every `@owner`-marked field of the command being issued with the
authenticated caller's id.

Deliberately here rather than in a transport's resolver. The local GraphQL
resolver and the AppSync mutation template build the same `payload` and both
hand it to `makeGenerateCommand`, so this is the only place a single edit is
true on both — and a rule enforced on one transport and not the other is worse
than no rule, because it reads as enforced.

**Overwrite, not fill-if-absent.** A caller who omits the field and a caller who
sends someone else's id must produce the same row. Filling only the absent case
passes every test that does not forge the field, and forging it is the whole
attack.

An exempt caller — the platform's own service traffic, or an operator — is left
alone, so acting on another principal's behalf stays possible for those who may.
A caller that cannot be identified is refused outright, but only for commands
that actually carry an owner: an anonymous caller invoking an `AllowAnonymous`
command with no owner field has nothing to prove and is not this rule's business.
*/
let stampOwnerFields = (
  obj: dict<JSON.t>,
  ~commandSchema: S.t<unknown>,
  ~command: string,
  ~scope: Reventless.OwnerScope.t,
  ~serviceName: string,
) =>
  switch Reventless.Owner.variantFieldNames(commandSchema, ~variant=command) {
  | [] => ()
  | ownerFields =>
    switch scope {
    | System | Elevated(_) => ()
    | Owned({userId}) =>
      ownerFields->Array.forEach(field => obj->Dict.set(field, JSON.Encode.string(userId)))
    | Unidentified(why) =>
      Plugin_ResolverError.throwCallerFault(
        `Forbidden: ${serviceName}.${command} records an owner, but the caller could not be identified (${why})`,
      )
    }
  }

/**
Fill every issued field (`ReferenceCode.issued`) of the command being issued with a new
random code, in the one place every transport's payload passes through, for the
reason `stampOwnerFields` gives.

**Overwrite, not fill-if-absent**, for the same reason as the owner: a caller
who sends a code of their choosing must get the same fresh code as one who sends
none, or a guessable or someone else's code gets in. An exempt caller keeps a
non-empty value it sends — example data and migrations carry codes of their own —
and gets a new one when it sends none.

The code is made here, before the handler, so it travels in the command and the
decision stays a function of its input.
*/
let stampIssuedFields = (
  obj: dict<JSON.t>,
  ~commandSchema: S.t<unknown>,
  ~command: string,
  ~scope: Reventless.OwnerScope.t,
  ~secrets: Reventless.Secrets.t,
) =>
  Reventless.ReferenceCode.variantFieldNames(
    commandSchema,
    ~variant=command,
  )->Array.forEach(field => {
    let keepsSent = switch (scope, obj->Dict.get(field)) {
    | (System | Elevated(_), Some(JSON.String(sent))) => sent->String.trim != ""
    | _ => false
    }
    if !keepsSent {
      // A source that cannot draw refuses the command: a weaker code would be accepted
      // everywhere and guessable by anyone.
      switch secrets.randomToken(~length=Reventless.ReferenceCode.length, ~alphabet=Readable) {
      | Ok(raw) => obj->Dict.set(field, JSON.Encode.string(Reventless.ReferenceCode.grouped(raw)))
      | Error(Unavailable(why)) =>
        JsError.throwWithMessage(`${command}.${field} needs a new code, but ${why}`)
      }
    }
  })

/** The language a `pageLanguage` field takes when the request names none: the app's
    first. A platform that declares its languages sets it at start. */
let defaultLanguage: ref<Reventless.Language.t> = ref(Reventless.Text.sourceLanguage)

let setDefaultLanguage = (language: Reventless.Language.t) => defaultLanguage := language

/**
Fill every field `RequestOrigin` marks with what the transport read off the request,
here for the reason `stampOwnerFields` gives, and overwriting for its reason too: a
caller who writes their own address must get the same value as one who sends none.
An exempt caller keeps a non-empty value it sends. A request with nothing to give
fills `unknown`, so a missing header never refuses a consent; a language falls back
to the app's first. `now` is the moment the command path took the command, which the
command's events take as `meta.time`.
*/
let stampOriginFields = (
  obj: dict<JSON.t>,
  ~commandSchema: S.t<unknown>,
  ~command: string,
  ~scope: Reventless.OwnerScope.t,
  ~origin: option<CommandGenerator.origin>,
  ~now: string,
) => {
  // A transport's JSON may carry null where it read nothing.
  let given = (value: option<string>) =>
    switch value {
    | Some(s) if typeof(s) == #string && s->String.trim != "" => Some(s)
    | _ => None
    }
  Reventless.RequestOrigin.variantFields(commandSchema, ~variant=command)->Array.forEach(((
    field,
    fact,
  )) => {
    let keepsSent = switch (scope, obj->Dict.get(field)) {
    | (System | Elevated(_), Some(JSON.String(sent))) => sent->String.trim != ""
    | _ => false
    }
    if !keepsSent {
      let read = (value: option<string>) =>
        value
        ->given
        ->Option.map(s => s->String.slice(~start=0, ~end=Reventless.RequestOrigin.maxLength))
        ->Option.getOr(Reventless.RequestOrigin.unknown)
      let value = switch fact {
      | SourceAddress => origin->Option.flatMap(o => o.sourceAddress)->read
      | UserAgent => origin->Option.flatMap(o => o.userAgent)->read
      | SentAt => now
      | PageLanguage =>
        Reventless.RequestOrigin.languageOf(
          ~shown=origin->Option.flatMap(o => o.language->given),
          ~accepted=origin->Option.flatMap(o => o.acceptLanguage->given),
        )->Option.getOr(defaultLanguage.contents)
      }
      obj->Dict.set(field, JSON.Encode.string(value))
    }
  })
}

/**
Drop the arguments a caller explicitly sent as null.

A transport hands over exactly the arguments the caller supplied, and GraphQL
lets a caller supply null for any nullable argument. A command cannot represent
that: sury compiles both spellings of an optional field — `field?: t` and
`option<t>` — to `T | undefined`, so an explicit null fails to decode where
leaving the argument out succeeds. Two ways of saying the same thing, one of
them accepted.

Nothing is lost by collapsing them. No generated argument can *hold* a JSON
null either — `GraphQL_FragmentGenerator` maps every schema type to a scalar, a
generated enum, an input object or a list — so a null argument carries no
information beyond "not supplied", which is what its absence says.

Shallow on purpose. A null *inside* an input object is a malformed value rather
than an omission, and the one payload that can legitimately carry nulls is the
permissive `S.json` direct-invocation schema, where they are the caller's data
and not arguments at all.

Here rather than in a resolver: this is the one place every transport's payload
passes through, for the reason `stampOwnerFields` gives just above.
*/
let dropNullArguments = (obj: dict<JSON.t>) =>
  obj
  ->Dict.keysToArray
  ->Array.forEach(key =>
    switch obj->Dict.get(key) {
    | Some(JSON.Null) => obj->Dict.delete(key)
    | _ => ()
    }
  )

let makeGenerateCommand = (
  ~publishJsons: CommandGenerator.publishJsons,
  ~publishJsonsAndWait: option<CommandTopic.publishJsonsAndWait>=?,
  ~serviceName: string,
  ~commandSchema: S.t<unknown>,
  ~componentKind: commandComponentKind,
  ~stripIdFromParams: bool=true,
  // The handling slice's partition; the envelope id is its value on the command.
  ~partitionTag: option<Reventless.DcbTag.derivedPartitionTag>=?,
  // Where an issued field's code is drawn from. Defaults to the node source both
  // platforms use; a test pins it with `Secrets.fixed`.
  ~secrets: Reventless.Secrets.t=Secrets_Node_Backend.provider,
  // The platform's clock: when the command path takes a command. A test pins it.
  ~now: unit => string=Message.nowAsISOString,
): CommandGenerator.commandGenerator => {
  // Registered when the generator is built, not at the first decode: the "generated command"
  // line prints a command before decoding it, and would otherwise show the personal fields
  // of a process's first command.
  Reventless.LogRedaction.register(commandSchema)
  // A command refused before its handler ran: one warning with its ids, and, when the caller
  // may not act, the outcome a handler would have reported. A payload that cannot be decoded
  // is the caller's mistake, not a refusal of access, and reaches no outcome listener.
  let refusedBeforeHandler = (~meta: Message.meta, ~reason: string, ~access: bool) => {
    EffectLogger.logWarn(
      ~comp=`CommandGenerator(${serviceName})`,
      ~ids=EffectLogger.idsOf(meta),
      `refused before its handler: ${reason}`,
    )->Effect.runSync
    if access {
      CommandTopic_Helpers.fireCommandOutcome(
        ~component=serviceName,
        ~reference=meta.msgId,
        ~correlationId=meta.correlationId,
        OutcomeRejected({
          errorCode: Reventless.CommandOutcome.code(Forbidden),
          errorDetail: reason,
          cause: AccessRefusal,
        }),
      )
    }
  }
  (payload: CommandGenerator.payload) =>
    Effect.sync(() => {
      let msgId = Message.uuid()
      let takenAt = now()
      // One classification for the stamp below and for the claim the handler
      // checks ownership against, so the two cannot disagree about the caller.
      // The claim is built here and nowhere from the payload, which is all a
      // client controls.
      let scope = payload.identity->Reventless.OwnerScope.resolve
      let meta = {
        {
          Message.service: serviceName,
          user: payload.meta.user,
          time: takenAt,
          msgId,
          correlationId: msgId,
          callerClaim: scope->Reventless.OwnerScope.toClaim,
        }
      }
      let params = switch payload.arguments
      ->JSON.stringifyAny
      ->Option.flatMap(jsonString => jsonString->JSON.parseOrThrow->JSON.Decode.object) {
      | Some(obj) => {
          if stripIdFromParams {
            obj->Dict.delete("id")
          }
          obj->dropNullArguments
          try obj->stampOwnerFields(
            ~commandSchema,
            ~command=payload.command,
            ~scope,
            ~serviceName,
          ) catch {
          | JsExn(e) =>
            // The original error goes on, so a transport still sees it as the caller's.
            refusedBeforeHandler(
              ~meta,
              ~reason=e->JsExn.message->Option.getOr("owner"),
              ~access=true,
            )
            JsExn.throw(e)
          }
          obj->stampIssuedFields(~commandSchema, ~command=payload.command, ~scope, ~secrets)
          obj->stampOriginFields(
            ~commandSchema,
            ~command=payload.command,
            ~scope,
            ~origin=payload.origin,
            ~now=takenAt,
          )
          obj->Dict.toArray
        }
      | None =>
        let reason =
          "Couldn't decode:" ++
          payload.arguments
          ->JSON.stringifyAny
          ->Option.getOr("<payload.arguments>")
        refusedBeforeHandler(~meta, ~reason, ~access=false)
        JsError.throwWithMessage(reason)
      }
      let commandStr = JSON.Encode.string(payload.command)
      let commandJson = switch params->Array.length {
      | 0 => commandStr
      | _ => [("TAG", commandStr)]->Array.concat(params)->Dict.fromArray->JSON.Encode.object
      }
      // Resolve the envelope id.
      // - Aggregates always rely on the resolver-supplied id (id: ID! arg in SDL).
      // - DCB StateChangeSlices fall back to the value of the handling slice's
      //   partition field on the command when the resolver didn't supply one —
      //   what makes @compositePartitionTag work end-to-end without per-call-site
      //   id stuffing. A command without that field, or a generator that was not
      //   given the partition (the permissive `S.json` fallback), gets `""`.
      let suppliedId = payload.arguments.id
      let id = switch componentKind {
      | Aggregate => suppliedId
      | StateChangeSlice =>
        switch (suppliedId->Obj.magic: Nullable.t<string>)->Nullable.toOption {
        | Some(idValue) => idValue
        | None =>
          partitionTag->Option.mapOr("", pt =>
            Reventless.DcbTag.extractTagsFromJson(
              commandSchema,
              commandJson,
            )->Reventless.DcbTag.partitionValueOfTags(pt)
          )
        }
      }
      (meta, commandJson, id)
    })
    ->Effect.tap(((meta, commandJson, _id)) =>
      // Render `Name({fields})` without the standalone id: it's the command's
      // partition-tag value, already shown among the fields, so a leading
      // `(id)` would just duplicate it.
      // `via` names the door the request came through: `Mutation.<field>`, `mcp/tools/<tool>`.
      EffectLogger.logInfo(
        ~comp=`CommandGenerator(${serviceName})`,
        ~ids=EffectLogger.idsOf(meta),
        ~detail=commandJson,
        `generated command: ${commandJson->LogFormat.cmdLabelOfJson}`,
      )->Effect.annotateLogs("via", payload.meta.info)
    )
    ->Effect.flatMap(((meta, commandJson, id)) => {
      switch commandJson->Message.decode(commandSchema) {
      | _ =>
        let interceptEffect = switch commandInterceptorHook.contents {
        | Some(interceptor) =>
          Effect.promise(() =>
            interceptor(
              ~identity=payload.identity,
              ~componentName=serviceName,
              ~componentKind,
              ~tag=payload.command,
              ~args=payload.arguments->Obj.magic,
            )
          )
        | None => Effect.succeed(Allow)
        }
        interceptEffect->Effect.flatMap(interceptResult =>
          switch interceptResult {
          | Allow =>
            switch publishJsonsAndWait {
            | Some(publishAndWait) =>
              Effect.promise(() => publishAndWait([{id, meta, commandJson}]))->Effect.map(
                outcomes => {
                  // For aggregates, entityId comes from the envelope id.
                  // DCB slices populate entityId via the side-channel; don't override it.
                  switch outcomes->Array.getUnsafe(0) {
                  | CommandTopic.Accepted(payload) if payload.entityId->Option.isNone =>
                    CommandTopic.Accepted({...payload, entityId: id})
                  | outcome => outcome
                  }
                },
              )
            | None =>
              Effect.promise(() => publishJsons([{id, meta, commandJson}]))->Effect.map(
                _ => CommandTopic.Pending({msgId: meta.msgId}),
              )
            }
          | Deny(msg) =>
            refusedBeforeHandler(~meta, ~reason=msg, ~access=true)
            JsError.throwWithMessage(msg)
          }
        )
      | exception err =>
        switch Plugin_ResolverError.onResolverErrorHook.contents {
        | Some(hook) =>
          hook({
            pluginName: "",
            componentName: serviceName,
            attemptedCommandType: commandJson->Message.variantNameOfJson,
            timestamp: Message.nowAsISOString(),
          })
        | None => ()
        }
        // sury's own message says which field and why ("Failed parsing at
        // [\"deliveryWindow\"]: Expected … received null"). Serialising the
        // error object instead produced its internal representation, which is
        // now the caller's to read and was never the more informative of the two.
        let reason = switch err->JsExn.fromException->Option.flatMap(JsExn.message) {
        | Some(message) => message
        | None => err->JSON.stringifyAny->Option.getOr("unknown error")
        }
        // A value type's refusal says which field and rule, and why; the log
        // keeps the field and rule, since a reason may describe the value.
        let refused = Reventless.Semantic.refusalOf(err)
        switch refused {
        | Some({field, rule, reason}) =>
          refusedBeforeHandler(~meta, ~reason=`${field}: refused by ${rule}`, ~access=false)
          Plugin_ResolverError.throwCallerFault(
            `Error: Couldn't decode ${commandJson->JSON.stringify}: ${field}: ${reason}`,
            ~refused?,
          )
        | None =>
          refusedBeforeHandler(~meta, ~reason, ~access=false)
          Plugin_ResolverError.throwCallerFault(
            `Error: Couldn't decode ${commandJson->JSON.stringify}: ${reason}`,
          )
        }
      }
    })
}

module Make = (Spec: Spec, AggregateSpec: Reventless.Aggregate.Spec): T => {
  let generateCommand = makeGenerateCommand(
    ~publishJsons=Spec.publishJsons,
    ~publishJsonsAndWait=?Spec.publishJsonsAndWait,
    ~serviceName=AggregateSpec.name,
    ~commandSchema=AggregateSpec.commandSchema->S.castToUnknown,
    ~componentKind=Aggregate,
  )
}
