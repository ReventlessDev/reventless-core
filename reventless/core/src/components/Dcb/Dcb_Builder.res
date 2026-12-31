let log = Logger.fromEnv()

// The tag of one compiled variant arm: `{TAG: "<Name>", …}` for a payload-bearing
// constructor, a bare string const for a payload-less one.
let variantTag = (variant: S.t<unknown>) =>
  switch variant {
  | S.Object({properties}) =>
    switch properties->Dict.get("TAG") {
    | Some(String({const: ?Some(tag)})) => Some(tag)
    | _ => None
    }
  | S.String({const: ?Some(tag)}) => Some(tag)
  | _ => None
  }

/**
The event schema of a DCB event log: one union over every event its slices produce.

Flattened, not nested. Every reader of an `eventLogSchemaEntry` walks exactly one
level — `Union` → per-variant `Object` with a `TAG` const — so a union OF unions
would present each slice as an arm with no tag and read as a log carrying no
event types at all. Arms are deduped by tag because two slices producing the same
event would otherwise hand sury two arms with one discriminant.
*/
let mergedEventSchema = (schemas: array<S.t<unknown>>) =>
  switch schemas {
  | [single] => single
  | many =>
    let seen = Set.make()
    many
    ->Array.flatMap(schema =>
      switch schema {
      | S.AnyOf({anyOf}) => anyOf
      | other => [other]
      }
    )
    ->Array.filter(arm =>
      switch arm->variantTag {
      | Some(tag) if seen->Set.has(tag) => false
      | Some(tag) =>
        seen->Set.add(tag)
        true
      | None => true
      }
    )
    ->S.union
  }

type dcbResult = {
  dcbEventLogOutputs?: DcbEventLog.outputs,
  stateChangeSlicesOutputs: dict<StateChangeSlice.outputs>,
  stateViewSlicesOutputs: dict<StateViewSlice.outputs>,
  automationSlicesOutputs: dict<AutomationSlice.outputs>,
  outboundTranslationSlicesOutputs: dict<OutboundTranslationSlice.outputs>,
  inboundTranslationSlicesOutputs: dict<InboundTranslationSlice.outputs>,
  dcbRuntimeSetup?: unit => unit,
  // Shared publishJsons for all DCB StateChangeSlices in this plugin (same command topic).
  // Used by Plugin_Builder to register slice names in publishToAggregates so extensions
  // can dispatch commands to DCB slices via the same mechanism as regular aggregates.
  dcbPublishJsons?: Pulumi.Output.t<CommandTopic.publishJsons>,
  // SQS URL of the DCB command topic — shared by all StateChangeSlices in this
  // plugin. Surfaced so the bundled Plugin EventCollector Lambda can dispatch
  // PublishStateChangeSliceCommand actions from user extensions to the right
  // queue. Resolves to "" when the plugin has no DCB slices — deliberately NOT
  // option<Pulumi.Output.t<string>> (that combination is a repo-wide
  // anti-pattern; it minted the nested-option sentinel that broke the
  // collector's SendMessage grant). The Output is gated on the topic's
  // `Component.operations`, so it resolves only after the topic finished
  // constructing — see the construction site and
  // docs/analysis/ec-publish-to-aggregates-grant-broken.md.
  dcbCommandTopicQueueUrl: Pulumi.Output.t<string>,
  mutationEntries: array<ReventlessInfra.Api.mutationSchemaEntry>,
  queryEntries: array<ReventlessInfra.Api.querySchemaEntry>,
  eventLogEntries: array<ReventlessInfra.Api.eventLogSchemaEntry>,
}

let emptyResult: dcbResult = {
  stateChangeSlicesOutputs: Dict.make(),
  stateViewSlicesOutputs: Dict.make(),
  automationSlicesOutputs: Dict.make(),
  outboundTranslationSlicesOutputs: Dict.make(),
  inboundTranslationSlicesOutputs: Dict.make(),
  dcbCommandTopicQueueUrl: Pulumi.Output.make(""),
  mutationEntries: [],
  queryEntries: [],
  eventLogEntries: [],
}

// An inbound slice's door rule, read off its spec.
let inboundDoorPermission = (
  commandSchema: S.t<'command>,
  authorizationOf: string => Reventless.Authorization.rule<'role>,
) =>
  Plugin_Structure.inboundDoorPermission(
    ~commandSchema=commandSchema->S.castToUnknown,
    ~authorizationOf=name => name->authorizationOf->Reventless.Authorization.named,
  )

// The rule a door is gated by in this plugin: the one its admission table
// derives for the door that invites, else its spec's.
let doorPermissionIn = (
  pluginStructure: option<Reventless.Plugin.pluginStructure>,
  ~component: string,
  commandSchema: S.t<'command>,
  authorizationOf: string => Reventless.Authorization.rule<'role>,
) =>
  switch pluginStructure->Option.flatMap(s => Plugin_Structure.admissionDoorRuleOf(s, component)) {
  | Some(rule) => Some(rule)
  | None => inboundDoorPermission(commandSchema, authorizationOf)
  }

/**
The aggregate an outbound slice's command goes to, when its `targetName` names one
`publishToAggregates` holds. Chosen by name, never as an `option` of the Output: an
Output answers every property read, so unwrapping one from an option reads it as a
nested `None`, and the slice is handed that instead of a publisher.
*/
let aggregateTarget = (~targetName: option<string>, publishToAggregates: dict<_>) =>
  targetName->Option.filter(target => publishToAggregates->Dict.has(target))

/** The publisher for that aggregate, or `fallback` (the plugin's DCB topic). */
let publisherFor = (
  ~targetName: option<string>,
  publishToAggregates: dict<Pulumi.Output.t<'publish>>,
  ~fallback: Pulumi.Output.t<'publish>,
): Pulumi.Output.t<'publish> =>
  switch aggregateTarget(~targetName, publishToAggregates) {
  | Some(target) => publishToAggregates->Dict.getUnsafe(target)
  | None => fallback
  }

/**
Refuses the start over findings that stop it: logs the refusal, with the
findings as the record's `detail`, and throws it (`StartRefusal.error`).
Nothing happens when there are none.
*/
let refuse = (~component: string, findings: array<Reventless.DcbValidation.validationError>) => {
  let refusals = findings->Array.filterMap(e => e.refusal)
  if refusals != [] {
    let refusal: Reventless.StartRefusal.t = {component, refusals}
    Logger.withDetail(
      Error,
      ~comp="Dcb_Builder",
      ~detail=refusal->Reventless.StartRefusal.toJson,
      refusal->Reventless.StartRefusal.message,
    )
    refusal->Reventless.StartRefusal.throw
  }
}

/**
A `@partitionTag` inference contradicts would steer storage, fence and read
scope to a key the slice only references, so it stops the build. One that
inference agrees with is noise, and says so. One its chapter backs against
inference is the author deciding what inference cannot see, and is kept.
*/
let checkPartitionHints = (~component, ~shapes) => {
  let hintIssues = Reventless.DcbValidation.validatePartitionHintsVsInference(~shapes)
  hintIssues.redundancies
  ->Array.concat(hintIssues.overrides)
  ->Array.forEach(e =>
    log.info(~comp="Dcb_Builder", `DCB partition (${e.sliceName}): ${e.message}`)
  )
  refuse(~component, hintIssues.contradictions)
}

/**
A `@crossPartition` on a consumed arm reads the slice's own key across
partitions. On another key it says nothing the build could act on, and stops it.
*/
let checkCrossPartitionArms = (~component, ~shapes, ~inferred) => {
  let armIssues = Reventless.DcbValidation.validateCrossPartitionArms(~shapes, ~inferred)
  armIssues.redundancies->Array.forEach(e =>
    log.info(~comp="Dcb_Builder", `DCB scope (${e.sliceName}): ${e.message}`)
  )
  refuse(~component, armIssues.contradictions)
}

/** `DcbTag.deriveBoundaryPartition`, its refusal naming the component it refused. */
let deriveBoundaryPartition = (~component, slices) =>
  switch Reventless.DcbTag.deriveBoundaryPartition(slices) {
  | partition => partition
  | exception JsExn(e) =>
    switch Reventless.StartRefusal.ofError(e) {
    | Some(refusal) => {...refusal, component}->Reventless.StartRefusal.throw
    | None => JsExn.throw(e)
    }
  }

module Make = (
  DcbEventLogStorage: DcbEventLog_Adapter.Storage,
  DcbEventTopicPublisher: EventTopic_Adapter.Publisher,
  DcbCommandTopicChannel: CommandTopic_Adapter.Channel,
  DcbCommandTopicChannelAsync: CommandTopic_Adapter.Channel,
  RuntimeBuilder: PluginRuntime_Builder.T,
  HooksConfig: Plugin_Helpers.HooksConfig,
) => {
  let construct = (
    ~name: string,
    ~childName: string,
    // API mutation-field prefix for a slice's GraphQL command fields. Defaults to `name`
    // (`${plugin}_${command}`), so plugins are unchanged. The admin builder passes "Platform"
    // so its exposed slice commands render as `Platform_RegisterApiFragment` — byte-equal to
    // `Api_Naming.adminField("RegisterApiFragment")`, keeping the hand-declared admin SDL and
    // the auto-bound DCB resolver field names aligned.
    ~apiNamePrefix: string=name,
    // True for the platform admin build — routes the DCB mutation resolvers to the Platform API
    // (via the provider hook's `hooks.adminApi`) in split mode. Plugins leave it false.
    ~onAdminApi: bool=false,
    ~environment: string="",
    ~platformName: string="",
    ~aggregateEventTopics: EventTopic.allOutputs=Dict.make(),
    // `(Aggregate name, its event schema)` for every aggregate in this plugin.
    // Feeds the produced/consumed check only — an outbound or automation slice
    // may name an Aggregate as a source, and without these its events look like
    // events nothing produces. Deliberately *not* folded into `produced`, which
    // also drives DCB GSI creation: an aggregate's events live on its own
    // EventLog and must not mint indexes on the DCB table.
    ~aggregateProducedEvents: array<(string, S.t<unknown>)>=[],
    // Per-aggregate command publishers, keyed by Aggregate `Spec.name`. An
    // OutboundTranslationSlice naming one in `targetName` publishes its command
    // through that aggregate's CommandTopic instead of this plugin's DCB topic —
    // the two are handled by different Lambdas, so sending an aggregate command
    // to the DCB queue delivers it somewhere nothing handles it.
    //
    // Populated before this runs (`createAggregatesWithoutEventMappers`), so the
    // publisher is in hand by the time a slice is built. DCB StateChangeSlice
    // publishers are registered *after* and are deliberately absent: a slice
    // targeting one wants the DCB topic, which is the fallback.
    ~publishToAggregates: dict<Pulumi.Output.t<CommandTopic.publishJsons>>=Dict.make(),
    ~stateChangeSlices: array<module(StateChangeSlice.T)>,
    ~stateViewSlices: array<module(StateViewSlice.T)>,
    ~automationSlices: array<module(AutomationSlice.T)>,
    ~outboundTranslationSlices: array<module(OutboundTranslationSlice.T)>,
    ~inboundTranslationSlices: array<module(InboundTranslationSlice.T)>,
    // Spec names of slices whose GraphQL fields a deploy-time system caller
    // (machine credentials — IAM/SigV4 on AWS) must invoke — sets
    // `systemCallable` on the matching mutation / state-view query schema entries.
    ~systemCallableComponents: array<string>=[],
    // Per-component runtime hints keyed by slice `Spec.name`; forwarded into each
    // slice's `make`. Empty for admin/legacy callers.
    ~componentRuntime: dict<ReventlessInfra.RuntimeHints.t>=Dict.make(),
    ~pluginStructure: option<Reventless.Plugin.pluginStructure>=?,
    ~opts: Pulumi.ComponentResource.options,
  ): dcbResult => {
    // DCB requires at least one StateChangeSlice to produce events to the event log.
    // View/automation/translation slices are consumers and need produced events to exist.
    let hasDcb = stateChangeSlices->Array.length > 0
    if hasDcb {
      // Partition slices by channel mode (set by MakeAsync vs Make)
      let syncSlices =
        stateChangeSlices->Array.filter((module(M: StateChangeSlice.T)) => !M.isAsync)
      let asyncSlices =
        stateChangeSlices->Array.filter((module(M: StateChangeSlice.T)) => M.isAsync)

      // Run validation: check produced vs consumed event compatibility
      let produced =
        stateChangeSlices->Array.map((module(Sc: StateChangeSlice.T)) => (
          Sc.Spec.name,
          Sc.Spec.eventSchema->S.castToUnknown,
        ))
      let consumed =
        stateChangeSlices
        ->Array.map((module(Sc: StateChangeSlice.T)) => (
          Sc.Spec.name,
          Sc.Spec.consumedEventSchema->S.castToUnknown,
        ))
        ->Array.concat(
          stateViewSlices->Array.map((module(V: StateViewSlice.T)) => (
            V.Spec.name,
            V.Spec.consumedEventSchema->S.castToUnknown,
          )),
        )
        ->Array.concat(
          // Plan 04: AutomationSlice has per-source Mappings, each carrying
          // its own `sourceEventSchema`. Validation contributes one entry per
          // (slice, source) pair so unknown variants surface against the right
          // mapping context.
          // The Clock's ticks come from the slice's schedules, not from a slice.
          automationSlices->Array.flatMap((module(A: AutomationSlice.T)) =>
            A.Automation.mappings->Array.filterMap((module(M: A.Automation.Mapping)) =>
              M.sourceName == Reventless.Clock.name
                ? None
                : Some((A.Spec.name, M.sourceEventSchema->S.castToUnknown))
            )
          ),
        )
        ->Array.concat(
          outboundTranslationSlices->Array.map((module(O: OutboundTranslationSlice.T)) => (
            O.Spec.name,
            O.Spec.consumedEventSchema->S.castToUnknown,
          )),
        )

      switch Reventless.DcbValidation.validateProducedAndConsumed(
        ~produced=produced->Array.concat(aggregateProducedEvents),
        ~consumed,
      ) {
      | Error(errors) =>
        // A decision that cannot read what is produced stops the start, as the generated
        // boundary test does; a view's or an automation's reading is logged as before.
        let deciders =
          stateChangeSlices->Array.map((module(Sc: StateChangeSlice.T)) => Sc.Spec.name)
        let (decisions, readers) =
          errors->Array.reduce(([], []), ((d, r), e) =>
            deciders->Array.includes(e.sliceName)
              ? (d->Array.concat([e]), r)
              : (d, r->Array.concat([e]))
          )
        readers->Array.forEach(err =>
          log.error(~comp="Dcb_Builder", `DCB validation error (${err.sliceName}): ${err.message}`)
        )
        refuse(~component=name, decisions)
      | Ok() => ()
      }

      // Extract tagged fields from all produced event schemas for DynamoDB GSI creation
      let producedSchemas = produced->Array.map(((_, schema)) => schema)
      let indexes =
        producedSchemas
        ->Array.flatMap(schema => Reventless.DcbTag.extractTaggedFields(schema))
        ->(arr => {
          let seen = Set.make()
          arr->Array.filter(f => {
            if seen->Set.has(f) {
              false
            } else {
              seen->Set.add(f)
              true
            }
          })
        })
        ->Array.map(tagKey => `tag_${tagKey}`)
      // A kind some slice reads whole is read by its kind tag's index.
      let readsWhole =
        stateChangeSlices->Array.some((module(Sc: StateChangeSlice.T)) =>
          Reventless.DcbTag.wholeEventTypesOfSchema(Sc.Spec.consumedEventSchema) != []
        )
      let indexes = readsWhole
        ? indexes->Array.concat([`tag_${Reventless.DcbTag.kindTagKey}`])
        : indexes
      let indexes = if indexes->Array.length > 1 {
        indexes->Array.concat(["tag_composite"])
      } else {
        indexes
      }

      let sliceSchemas = stateChangeSlices->Array.map((module(Sc: StateChangeSlice.T)) => {
        Reventless.DcbTag.name: Sc.Spec.name,
        commandSchema: Sc.Spec.commandSchema->S.castToUnknown,
        consumedEventSchema: Sc.Spec.consumedEventSchema->S.castToUnknown,
        eventSchema: Sc.Spec.eventSchema->S.castToUnknown,
        moduleUrl: Sc.Spec.moduleUrl,
      })
      let inferenceShapes = sliceSchemas->Array.map(Reventless.DcbTag.sliceShape)

      // Each `@partitionTag` against inference: a contradiction stops the build.
      checkPartitionHints(~component=name, ~shapes=inferenceShapes)

      // Where each event is stored — and so its fence, and each command's envelope
      // id. Throws, naming the slice, when a partition cannot be inferred.
      let boundaryPartition = deriveBoundaryPartition(~component=name, sliceSchemas)
      let partitionTag = boundaryPartition.partitionTag
      let partitionTagOf = sliceName =>
        boundaryPartition->Reventless.DcbTag.slicePartitionTag(sliceName)

      // Tag keys declared `@crossPartition` across the produced event schemas.
      // Derived once at build time (the scope is a property of the tag key, and
      // must agree across every producer that carries it). Threaded to both the
      // decision-model query builder (fan a cross-partition scalar tag into its
      // own single-tag clause) and the storage adapter (read routing +
      // fence scope), keeping read-scope = fence-scope per tag.
      let crossPartitionTagKeys =
        producedSchemas
        ->Array.flatMap(schema => Reventless.DcbTag.extractCrossPartitionTagKeys(schema))
        ->(
          arr => {
            let seen = Set.make()
            arr->Array.filter(f => {
              if seen->Set.has(f) {
                false
              } else {
                seen->Set.add(f)
                true
              }
            })
          }
        )

      // A tag key's scope must agree across every producer that carries it,
      // else the (writer-driven) fence is ambiguous. Non-fatal — surfaces a
      // mismatch loudly without aborting the deploy.
      Reventless.DcbValidation.validateCrossPartitionScope(
        ~producers=produced,
      )->Array.forEach(err =>
        log.error(
          ~comp="Dcb_Builder",
          `DCB cross-partition scope error (${err.sliceName}): ${err.message}`,
        )
      )

      // Map each produced event type to its full produced tag-key set. Threaded
      // into each StateChangeSlice so the decision-model query drops vacuous
      // (type, tag) clause combinations (a type that can't carry the clause's
      // tag) — pure dead-clause removal, results unchanged. Built from the
      // producer schemas (not consumers' `consumedEventSchema`, which may
      // under-declare tags a slice legitimately reads by).
      let tagKeysByEventType =
        producedSchemas
        ->Array.map(schema => Reventless.DcbTag.extractTagKeysByEventType(schema))
        ->Reventless.DcbTag.mergeTagKeysByEventType

      // --- Phase 2 (dcb-tag-scope-inference): derive scope from the global slice
      // graph and THREAD it into the decision-query wiring, replacing the
      // annotation-based extraction. The derived `tagKeysByEventType` is what
      // fixes the sibling leak — a foreign reference key (e.g. `categoryId` on
      // `ProductAdded`) is payload, so the cross-partition read clause no longer
      // sweeps up sibling products. Cross-partition fan-out and capacity reads are
      // preserved (generalised rule 3). Safety guard: if any slice's partition is
      // ambiguous we keep the annotated values for the whole boundary rather than
      // thread a partial inference. See docs/plans/done/dcb-tag-scope-inference.md.
      let inferred = Reventless.DcbScopeInference.infer(inferenceShapes)
      if inferred.crossPartitionTagKeys != crossPartitionTagKeys {
        log.info(
          ~comp="Dcb_Builder",
          `DCB scope-inference diff: crossPartitionTagKeys annotated=[${crossPartitionTagKeys->Array.join(
              ", ",
            )}] inferred=[${inferred.crossPartitionTagKeys->Array.join(", ")}]`,
        )
      }
      inferred.tagKeysByEventType
      ->Dict.toArray
      ->Array.forEach(((eventType, inferredKeys)) => {
        let annotatedKeys = tagKeysByEventType->Dict.get(eventType)->Option.getOr([])
        let dropped = annotatedKeys->Array.filter(k => !(inferredKeys->Array.includes(k)))
        if dropped->Array.length > 0 {
          log.info(
            ~comp="Dcb_Builder",
            `DCB scope-inference diff: ${eventType} indexes [${inferredKeys->Array.join(
                ", ",
              )}] (inferred) vs [${annotatedKeys->Array.join(
                ", ",
              )}] (annotated) — payload now: [${dropped->Array.join(", ")}]`,
          )
        }
      })
      inferred.ambiguities->Array.forEach(((sliceName, reason)) =>
        log.warn(~comp="Dcb_Builder", `DCB scope-inference ambiguity (${sliceName}): ${reason}`)
      )

      // Validate any remaining explicit @crossPartition against the derived scope:
      // contradictions (a key marked cross-partition that is the slice's own
      // partition) are likely bugs; redundant annotations can simply be dropped.
      let scopeAnnotations =
        stateChangeSlices->Array.map((module(Sc: StateChangeSlice.T)) => (
          Sc.Spec.name,
          Reventless.DcbTag.extractCrossPartitionTagKeys(Sc.Spec.eventSchema->S.castToUnknown),
        ))
      let scopeIssues = Reventless.DcbValidation.validateScopeVsInference(
        ~annotations=scopeAnnotations,
        ~inferred,
      )
      scopeIssues.contradictions->Array.forEach(e =>
        log.warn(~comp="Dcb_Builder", `DCB scope contradiction (${e.sliceName}): ${e.message}`)
      )
      scopeIssues.redundancies->Array.forEach(e =>
        log.info(~comp="Dcb_Builder", `DCB scope (${e.sliceName}): ${e.message}`)
      )

      // A `@crossPartition` on a consumed arm by another key than the slice's own stops it.
      checkCrossPartitionArms(~component=name, ~shapes=inferenceShapes, ~inferred)

      // A kind read whole that no slice of the boundary writes is never tagged: it stops the build.
      refuse(~component=name, Reventless.DcbValidation.validateWholeReads(~shapes=inferenceShapes))

      // All-or-nothing: thread the derived scope only when every slice resolved.
      // An ambiguous boundary keeps the annotated values (no partial inference).
      // Both this builder and the deployed command-handler entry point
      // (DcbCommandTopicEntryPoint.mjs) route through `DcbTag.deriveEffectiveScope`
      // so the runtime decision query cannot drift from this scope — see
      // docs/analysis/dcb-runtime-scope-annotation-drift.md.
      let effective = Reventless.DcbTag.deriveEffectiveScope(sliceSchemas)
      let effectiveCrossPartitionTagKeys = effective.crossPartitionTagKeys
      let effectiveTagKeysByEventType = effective.tagKeysByEventType

      // A pair puts a cost on slices whose specs did not change: each writer of the
      // pair's event now updates a fence of the reader's. Said once per writer, and
      // as a warning where its transaction already carries other such fences, since
      // each adds an item to a transaction capped at 100.
      effective.crossPartitionPairs->Array.forEach(pair =>
        pair.writers->Array.forEach(writer => {
          let writes = (s: Reventless.DcbScopeInference.sliceShape) => s.sliceName == writer
          let otherPairs =
            effective.crossPartitionPairs->Array.some(
              p =>
                p.writers->Array.includes(writer) &&
                  (p.eventType != pair.eventType || p.key != pair.key),
            )
          let carriesCrossPartition =
            inferenceShapes
            ->Array.find(writes)
            ->Option.mapOr(
              false,
              s =>
                s
                ->Reventless.DcbScopeInference.producedKeys
                ->Array.some(k => effectiveCrossPartitionTagKeys->Array.includes(k)),
            )
          let composite = switch partitionTagOf(writer) {
          | Some(Reventless.DcbTag.Composite(_)) => true
          | _ => false
          }
          let message = `DCB pair (${name}): ${writer} now updates fence ${pair.key} for ${pair.reader}, which reads ${pair.eventType} by ${pair.key} across partitions`
          if otherPairs || carriesCrossPartition || composite {
            log.warn(
              ~comp="Dcb_Builder",
              `${message}; its appends already carry other cross-partition, composite or pair fences, and each adds an item to a transaction capped at 100`,
            )
          } else {
            log.info(~comp="Dcb_Builder", message)
          }
        })
      )

      // A whole read, like a pair, puts a cost on its writers: each append of the kind moves the
      // kind's fence, and conflicts with every reader in flight.
      effective.wholeEventTypes->Array.forEach(eventType =>
        log.info(
          ~comp="Dcb_Builder",
          `DCB whole read (${name}): ${eventType} is read whole by ${inferenceShapes
            ->Array.filter(s =>
              s->Reventless.DcbScopeInference.wholeTypesOf->Array.includes(eventType)
            )
            ->Array.map(s => s.sliceName)
            ->Array.join(
              ", ",
            )}; its writers tag it ${Reventless.DcbTag.kindTagKey}:${eventType} and move that fence`,
        )
      )

      // Warn on composite (multi-tag) decision reads that would silently miss an
      // event carrying extra tags (the tag_composite key is the event's full tag
      // set, so composite reads are exact-match). Non-fatal — today's slices are
      // aligned; the guard catches a tag added to a multi-tag event later.
      Reventless.DcbValidation.validateCompositeReads(
        ~slices=stateChangeSlices->Array.map((module(Sc: StateChangeSlice.T)) => (
          Sc.Spec.name,
          Sc.Spec.commandSchema->S.castToUnknown,
          Sc.Spec.consumedEventSchema->S.castToUnknown,
        )),
        ~producedTagKeys=tagKeysByEventType,
        ~crossPartitionTagKeys=effectiveCrossPartitionTagKeys,
        ~payloadTagKeysBySlice=sliceSchemas
        ->Array.map(slice => (
          slice.name,
          slice
          ->Reventless.DcbTag.sliceShape
          ->Reventless.DcbTag.commandPayloadTagKeys(
            ~partitionTag=partitionTagOf(slice.name),
            ~crossPartitionTagKeys=effectiveCrossPartitionTagKeys,
          ),
        ))
        ->Dict.fromArray,
      )->Array.forEach(w =>
        log.warn(~comp="Dcb_Builder", `DCB composite-read warning (${w.sliceName}): ${w.message}`)
      )

      // An ambiguity is a warning above because a boundary can fall back and
      // lose nothing. Losing a cross-partition key is not that: the decision
      // read for every slice that references another entity silently narrows to
      // its own partition, so it decides against an empty history and rejects a
      // command whose facts are sitting in the log. Nothing downstream fails —
      // the wrong answer *is* the failure — so this is the only place it can be
      // said, and it is said at error level naming the slice to fix.
      if effective.droppedCrossPartitionTagKeys->Array.length > 0 {
        log.error(
          ~comp="Dcb_Builder",
          `DCB scope degraded (${name}): cross-partition reads of [${effective.droppedCrossPartitionTagKeys->Array.join(
              ", ",
            )}] were derived but dropped — an ambiguous slice forced the boundary onto @crossPartition annotations that do not carry them. Slices referencing another entity by these keys will decide against an empty history and reject valid commands. Resolve: ${effective.ambiguities
            ->Array.map(((slice, reason)) => `${slice} (${reason})`)
            ->Array.join(" | ")}`,
        )
      }

      module DcbEventLog = DcbEventLog_Builder.Make(DcbEventLogStorage, DcbEventTopicPublisher)
      let dcbEventLog = DcbEventLog.make(
        ~name,
        ~indexes,
        ~partitionTag,
        ~crossPartitionTagKeys=effectiveCrossPartitionTagKeys,
        ~pairFenceTypes=effective.crossPartitionPairs->Reventless.DcbScopeInference.pairFenceTypes,
        ~opts,
      )

      // Notify platform hook that DCB EventLog was created (AWS extracts table name)
      HooksConfig.hooks.onDcbEventLogCreated->Option.forEach(hook => hook(dcbEventLog->Obj.magic))

      // Create sync CommandTopic for sync StateChangeSlices (and all other DCB slice types)
      module DcbCommandTopicSpec = {
        module Id = Reventless.Id.String
        let name = childName
        @schema
        type command = JSON.t
      }
      module DcbCommandTopic = CommandTopic_Builder.Make(
        DcbCommandTopicSpec,
        DcbCommandTopicChannel,
      )
      let dcbCommandTopic = DcbCommandTopic.make(
        ~name=`${name}Dcb`,
        ~owner={kind: ComponentType.Plugin, name},
        ~opts,
      )

      // Notify platform hook that DCB CommandTopic was created (AWS extracts SQS queue URL)
      HooksConfig.hooks.onDcbCommandTopicCreated->Option.forEach(hook =>
        hook(dcbCommandTopic->Obj.magic)
      )

      let publishJsons =
        dcbCommandTopic
        ->Component.operations
        ->Pulumi.Output.apply(ops => ops.publishJsons)
      // Lets an automation or a translation hear a sync slice's refusal.
      let publishJsonsAndWait =
        dcbCommandTopic
        ->Component.operations
        ->Pulumi.Output.apply(ops => ops.publishJsonsAndWait)

      // Create FIFO CommandTopic for async StateChangeSlices (only if any are configured)
      module DcbCommandTopicSpecAsync = {
        module Id = Reventless.Id.String
        let name = childName ++ "Async"
        @schema
        type command = JSON.t
      }
      module DcbAsyncCommandTopic = CommandTopic_Builder.Make(
        DcbCommandTopicSpecAsync,
        DcbCommandTopicChannelAsync,
      )
      let asyncDcbCommandTopicOpt = if asyncSlices->Array.length > 0 {
        let t = DcbAsyncCommandTopic.make(
          ~name=`${name}DcbAsync`,
          ~owner={kind: ComponentType.Plugin, name},
          ~opts,
        )
        HooksConfig.hooks.onDcbCommandTopicCreated->Option.forEach(hook => hook(t->Obj.magic))
        Some(t)
      } else {
        None
      }

      let stateChangeSlicesOutputs =
        syncSlices
        ->Array.map((module(StateChangeSlice: StateChangeSlice.T)) => {
          let ch = StateChangeSlice.make(
            ~dcbEventLog,
            ~publishJsons,
            ~tagKeysByEventType=effectiveTagKeysByEventType,
            ~crossPartitionTagKeys=effectiveCrossPartitionTagKeys,
            ~crossPartitionPairs=effective.crossPartitionPairs,
            ~partitionTag=?partitionTagOf(StateChangeSlice.Spec.name),
            ~runtime=?componentRuntime->Dict.get(StateChangeSlice.Spec.name),
            ~opts,
          )
          (StateChangeSlice.Spec.name, ch->Component.outputs)
        })
        ->Dict.fromArray

      // Create async slice components using the FIFO CommandTopic's publishJsons
      let asyncStateChangeSlicesOutputs = switch asyncDcbCommandTopicOpt {
      | None => Dict.make()
      | Some(asyncDcbCommandTopic) =>
        let asyncPublishJsons =
          asyncDcbCommandTopic->Component.operations->Pulumi.Output.apply(ops => ops.publishJsons)
        asyncSlices
        ->Array.map((module(StateChangeSlice: StateChangeSlice.T)) => {
          let ch = StateChangeSlice.make(
            ~dcbEventLog,
            ~publishJsons=asyncPublishJsons,
            ~tagKeysByEventType=effectiveTagKeysByEventType,
            ~crossPartitionTagKeys=effectiveCrossPartitionTagKeys,
            ~crossPartitionPairs=effective.crossPartitionPairs,
            ~partitionTag=?partitionTagOf(StateChangeSlice.Spec.name),
            ~runtime=?componentRuntime->Dict.get(StateChangeSlice.Spec.name),
            ~opts,
          )
          (StateChangeSlice.Spec.name, ch->Component.outputs)
        })
        ->Dict.fromArray
      }

      // Phase 1: Register DCB mutation SDL + resolver stubs via platform hook
      switch HooksConfig.hooks.mutationResolverHook {
      | Some(registerResolver) =>
        syncSlices->Array.forEach((module(S: StateChangeSlice.T)) => {
          let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
          if !ApiNoApiHelpers.isNoApi(commandSchema) {
            registerResolver(
              ~kind=Dcb,
              ~fields=Api_Naming.sliceMutationFields(
                ~plugin=apiNamePrefix,
                ~slice=S.Spec.name,
                ~commandSchema,
              )->Array.map(((f, _)) => f),
              ~commandSchema,
              ~authorizationOf=name => S.Spec.authorizationOf(name)->Reventless.Authorization.named,
            )
          }
        })
        asyncSlices->Array.forEach((module(S: StateChangeSlice.T)) => {
          let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
          if !ApiNoApiHelpers.isNoApi(commandSchema) {
            registerResolver(
              ~kind=Dcb,
              ~fields=Api_Naming.sliceMutationFields(
                ~plugin=apiNamePrefix,
                ~slice=S.Spec.name,
                ~commandSchema,
              )->Array.map(((f, _)) => f),
              ~commandSchema,
              ~authorizationOf=name => S.Spec.authorizationOf(name)->Reventless.Authorization.named,
            )
          }
        })
      | None => ()
      }

      // Phase 2: Bind generateCommand to resolver stubs when publishJsons resolves
      // Sync slices use sync CommandTopic ops (publishJsonsAndWait → CommandAccepted/Rejected)
      // Async slices use async CommandTopic ops (publishJsons only → CommandPending)
      switch HooksConfig.hooks.mutationBindHook {
      | Some(bindHandler) =>
        let _ =
          dcbCommandTopic
          ->Component.operations
          ->Pulumi.Output.apply(ops => {
            syncSlices->Array.forEach((module(S: StateChangeSlice.T)) => {
              let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
              if !ApiNoApiHelpers.isNoApi(commandSchema) {
                // One generateCommand backs every constructor's field — the TAG is
                // injected by the resolver per field, so a single binding suffices.
                let generateCommand = CommandGenerator_Callback.makeGenerateCommand(
                  ~publishJsons=ops.publishJsons,
                  ~publishJsonsAndWait=?ops.publishJsonsAndWait,
                  ~serviceName=S.Spec.name,
                  ~commandSchema=S.Spec.commandSchema->Obj.magic,
                  ~componentKind=CommandGenerator_Callback.StateChangeSlice,
                  ~stripIdFromParams=false,
                  ~partitionTag=?partitionTagOf(S.Spec.name),
                )
                Api_Naming.sliceMutationFields(
                  ~plugin=apiNamePrefix,
                  ~slice=S.Spec.name,
                  ~commandSchema,
                )->Array.forEach(
                  ((fieldName, _)) => bindHandler(~field=fieldName, ~generateCommand),
                )
              }
            })
          })
        switch asyncDcbCommandTopicOpt {
        | None => ()
        | Some(asyncDcbCommandTopic) =>
          let _ =
            asyncDcbCommandTopic
            ->Component.operations
            ->Pulumi.Output.apply(asyncOps => {
              asyncSlices->Array.forEach((module(S: StateChangeSlice.T)) => {
                let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
                if !ApiNoApiHelpers.isNoApi(commandSchema) {
                  // One generateCommand backs every constructor's field — the TAG is
                  // injected by the resolver per field, so a single binding suffices.
                  let generateCommand = CommandGenerator_Callback.makeGenerateCommand(
                    ~publishJsons=asyncOps.publishJsons,
                    ~publishJsonsAndWait=?asyncOps.publishJsonsAndWait,
                    ~serviceName=S.Spec.name,
                    ~commandSchema=S.Spec.commandSchema->Obj.magic,
                    ~componentKind=CommandGenerator_Callback.StateChangeSlice,
                    ~stripIdFromParams=false,
                    ~partitionTag=?partitionTagOf(S.Spec.name),
                  )
                  Api_Naming.sliceMutationFields(
                    ~plugin=apiNamePrefix,
                    ~slice=S.Spec.name,
                    ~commandSchema,
                  )->Array.forEach(
                    ((fieldName, _)) => bindHandler(~field=fieldName, ~generateCommand),
                  )
                }
              })
            })
        }
      | None => ()
      }

      // Populate query field names registry for all slice types BEFORE creating them
      stateViewSlices->Array.forEach((module(V: StateViewSlice.T)) => {
        let qn = Api_Naming.queryFieldNamesForStateView(
          ~plugin=name,
          ~viewName=V.Spec.name,
          ~plural=?Api_Naming.declaredPlural(V.Spec.stateSchema->S.castToUnknown),
          ~singular=?Api_Naming.declaredSingular(V.Spec.stateSchema->S.castToUnknown),
        )
        let label = Plugin_Structure.labelFieldsFromStateSchema(
          ~entityName=V.Spec.name,
          V.Spec.stateSchema->S.castToUnknown,
        )
        let qn = {
          ...qn,
          labelField: label.field,
          connectionFilterTypeName: qn.returnTypeName ++ "Filter",
        }
        let qn = switch V.Spec.subIdConfig {
        | Some(_) => {
            ...qn,
            itemsFieldName: qn.singleFieldName ++ "Items",
            itemsFilterTypeName: qn.returnTypeName ++ "ItemsFilter",
          }
        | None => qn
        }
        // Kept by its system and name: two systems may each have a view of one name.
        let key = ReadModelKey.of_(~plugin=Some(name), V.Spec.name)
        Plugin_Helpers.queryFieldNamesRegistry->Dict.set(key, qn)
        Plugin_Helpers.stateSchemaRegistry->Dict.set(key, V.Spec.stateSchema->S.castToUnknown)
      })

      automationSlices->Array.forEach((module(A: AutomationSlice.T)) => {
        let qn = Api_Naming.queryFieldNamesForSliceQueryDb(~plugin=name, ~queryDbName=A.queryDbName)
        Plugin_Helpers.queryFieldNamesRegistry->Dict.set(
          ReadModelKey.of_(~plugin=Some(name), A.queryDbName),
          qn,
        )
        A.schedulesDbName->Option.forEach(queryDbName =>
          Plugin_Helpers.queryFieldNamesRegistry->Dict.set(
            ReadModelKey.of_(~plugin=Some(name), queryDbName),
            Api_Naming.queryFieldNamesForSliceQueryDb(~plugin=name, ~queryDbName),
          )
        )
      })

      outboundTranslationSlices->Array.forEach((module(O: OutboundTranslationSlice.T)) => {
        let qn = Api_Naming.queryFieldNamesForSliceQueryDb(~plugin=name, ~queryDbName=O.queryDbName)
        Plugin_Helpers.queryFieldNamesRegistry->Dict.set(
          ReadModelKey.of_(~plugin=Some(name), O.queryDbName),
          qn,
        )
      })

      inboundTranslationSlices->Array.forEach((module(I: InboundTranslationSlice.T)) =>
        if I.audited {
          let qn = Api_Naming.queryFieldNamesForSliceQueryDb(
            ~plugin=name,
            ~queryDbName=I.queryDbName,
          )
          Plugin_Helpers.queryFieldNamesRegistry->Dict.set(
            ReadModelKey.of_(~plugin=Some(name), I.queryDbName),
            qn,
          )
        }
      )

      // Create StateViewSlices
      let stateViewSlicesOutputs =
        stateViewSlices
        ->Array.map((module(StateViewSlice: StateViewSlice.T)) => {
          let sv = StateViewSlice.make(
            ~dcbEventLog,
            ~runtime=?componentRuntime->Dict.get(StateViewSlice.Spec.name),
            ~opts,
          )
          (StateViewSlice.Spec.name, sv->Component.outputs)
        })
        ->Dict.fromArray

      // Build the full topic dict: aggregate event topics + this plugin's
      // own DCB event topic (keyed by `<pluginName>DcbEventLog` per Plan 03
      // convention). AutomationSlice mappings reference topics by these keys.
      let allEventTopics = aggregateEventTopics->Dict.copy
      allEventTopics->Dict.set(name ++ "DcbEventLog", (dcbEventLog->Component.outputs).eventTopic)

      // Create AutomationSlices
      let automationSlicesOutputs =
        automationSlices
        ->Array.map((module(AutoSlice: AutomationSlice.T)) => {
          let context: Reventless.AutomationSlice.context = {
            environment,
            platformName,
            pluginName: name,
            sliceName: AutoSlice.Spec.name,
          }
          let as_ = AutoSlice.make(
            ~allEventTopics,
            ~publishJsons,
            ~publishJsonsAndWait,
            ~context,
            ~runtime=?componentRuntime->Dict.get(AutoSlice.Spec.name),
            ~opts,
          )
          (AutoSlice.Spec.name, as_->Component.outputs)
        })
        ->Dict.fromArray

      // Create OutboundTranslationSlices
      let outboundTranslationSlicesOutputs =
        outboundTranslationSlices
        ->Array.map((module(OTS: OutboundTranslationSlice.T)) => {
          // Where this slice's inbound command goes. `targetName` naming an
          // Aggregate routes to that aggregate's CommandTopic; anything else —
          // a DCB slice, or no target at all — keeps the plugin's DCB topic,
          // which is what every slice wanted before aggregates were reachable.
          let aggregateTarget = aggregateTarget(
            ~targetName=OTS.Spec.targetName,
            publishToAggregates,
          )
          let targetPublishJsons = publisherFor(
            ~targetName=OTS.Spec.targetName,
            publishToAggregates,
            ~fallback=publishJsons,
          )
          // An aggregate's topic offers no waiting publish here, so only the DCB
          // topic's outcomes are heard.
          let targetPublishJsonsAndWait = switch aggregateTarget {
          | Some(_) => Pulumi.Output.make(None)
          | None => publishJsonsAndWait
          }

          let ots = OTS.make(
            ~dcbEventLog,
            // Same dict the AutomationSlices get, so an outbound slice can
            // name an Aggregate source by its Spec.name.
            ~allEventTopics,
            ~publishJsons=targetPublishJsons,
            ~publishJsonsAndWait=targetPublishJsonsAndWait,
            ~runtime=?componentRuntime->Dict.get(OTS.Spec.name),
            ~opts,
          )
          (OTS.Spec.name, ots->Component.outputs)
        })
        ->Dict.fromArray

      // The slice that declares a command, by constructor name.
      let sliceDeclaring = {
        let byCommand = Dict.make()
        stateChangeSlices->Array.forEach((module(S: StateChangeSlice.T)) =>
          S.Spec.commandSchema
          ->Reventless.DcbTag.extractAllVariantNames
          ->Array.forEach(command =>
            if byCommand->Dict.get(command)->Option.isNone {
              byCommand->Dict.set(command, S.Spec.name)
            }
          )
        )
        command => byCommand->Dict.get(command)
      }

      // Create InboundTranslationSlices
      let inboundTranslationSliceData =
        inboundTranslationSlices->Array.map((module(ITS: InboundTranslationSlice.T)) => {
          // Its commands may go to several slices: each is published as the slice's
          // that declares it, which the one `targetName` cannot say for all of them.
          let retarget = InboundTranslationSlice_Callback.retargeted(~sliceOf=sliceDeclaring, ...)
          let its = ITS.make(
            ~publishJsons=publishJsons->Pulumi.Output.apply(publish =>
              msgs => publish(retarget(msgs))
            ),
            ~publishJsonsAndWait=publishJsonsAndWait->Pulumi.Output.apply(wait =>
              wait->Option.map(wait => msgs => wait(retarget(msgs)))
            ),
            ~runtime=?componentRuntime->Dict.get(ITS.Spec.name),
            ~opts,
          )
          let externalInputSchema = ITS.Spec.externalInputSchema->S.castToUnknown
          // `@noApi` on `externalInput` withholds the mutation; the webhook is
          // then the only door, and a slice with neither could never be reached.
          // An input that is a variant is offered as one mutation per case.
          let doors = InboundTranslationSlice_Callback.exposesMutation(externalInputSchema)
            ? InboundTranslationSlice_Callback.mutationDoors(
                ~plugin=name,
                ~slice=ITS.Spec.name,
                externalInputSchema,
              )
            : []
          InboundTranslationSlice_Callback.checkReachable(
            ~plugin=name,
            ~slice=ITS.Spec.name,
            ~mutation=doors != [],
            ~webhook=ITS.Spec.endpoint->Option.isSome,
          )

          switch HooksConfig.hooks.inboundMutationResolverHook {
          | Some(registerResolver) =>
            let permission = doorPermissionIn(
              pluginStructure,
              ~component=ITS.Spec.name,
              ITS.Spec.commandSchema,
              ITS.Spec.authorizationOf,
            )
            doors->Array.forEach(door =>
              registerResolver(
                ~fieldName=door.fieldName,
                ~externalInputSchema=door.schema,
                ~permission?,
              )
            )
          | None => ()
          }

          switch HooksConfig.hooks.inboundMutationBindReceiveHook {
          | Some(bindReceive) if doors != [] =>
            let _ =
              its
              ->Component.operations
              ->Pulumi.Output.apply(ops =>
                doors->Array.forEach(
                  door =>
                    bindReceive(
                      ~fieldName=door.fieldName,
                      ~receive=(arguments, ~caller=?) =>
                        ops.receive(
                          door->InboundTranslationSlice_Callback.inputOf(arguments),
                          ~caller?,
                        ),
                    ),
                )
              )
          | _ => ()
          }

          (ITS.Spec.name, doors, its, externalInputSchema)
        })

      let inboundTranslationSlicesOutputs =
        inboundTranslationSliceData
        ->Array.map(((specName, _, its, _)) => (specName, its->Component.outputs))
        ->Dict.fromArray

      // Collect InboundTranslationSlice receive functions for composite handler routing,
      // one per mutation: a case's puts its tag back on the arguments it is handed.
      let inboundReceiversOutput =
        inboundTranslationSliceData
        ->Array.map(((_, doors, its, _)) =>
          its
          ->Component.operations
          ->Pulumi.Output.apply(ops =>
            doors->Array.map(
              door => (
                door.fieldName,
                (arguments, ~caller=?, ~door as via=?) =>
                  ops.receive(
                    door->InboundTranslationSlice_Callback.inputOf(arguments),
                    ~caller?,
                    ~door=?via,
                  ),
              ),
            )
          )
        )
        ->Pulumi.Output.all
        ->Pulumi.Output.apply(pairs => pairs->Array.flat->Dict.fromArray)

      // Composite handler: SQS commands (StateChangeSlice) + direct invocations (InboundTranslation)
      // + AppSync direct invocations (CommandGenerator.payload format)
      let dcbHandlerBase = DcbCommandTopic.makeFilteringHandler(dcbCommandTopic)

      // generateCommand for AppSync direct invocations, one per command constructor.
      //
      // Every one of them shares this CommandTopic's publishJsons — the reason a
      // single function used to suffice — and they differ in exactly one argument:
      // the schema. That argument is not only a validator. `makeGenerateCommand`
      // also reads it to find the fields a command marks as its owner, and stamps
      // them with the caller. Handing it the permissive `S.json` (as this did, on
      // the still-true grounds that AppSync has already validated against the SDL)
      // makes that lookup answer "no owner fields" for every command there is — so
      // the write publishes whatever owner the CLIENT sent, silently, and the row
      // is wrong from then on.
      //
      // Per-slice decoding still happens inside `buildSliceHandler`; nothing here
      // re-validates. The schema travels for what it says about ownership.
      let dcbCommandSchemasByTag = {
        let byTag = Dict.make()
        stateChangeSlices->Array.forEach((module(S: StateChangeSlice.T)) => {
          let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
          if !ApiNoApiHelpers.isNoApi(commandSchema) {
            Api_Naming.sliceMutationFields(
              ~plugin=apiNamePrefix,
              ~slice=S.Spec.name,
              ~commandSchema,
            )->Array.forEach(((_, tag)) => {
              // The resolver injects the TAG alone, so two slices claiming one
              // constructor name would make the stamp ambiguous — and the wrong
              // arm of that ambiguity writes a row owned by nobody's decision.
              // Multi-command slices cannot reach here (their mutation fields
              // collide first), which leaves single-command slices, where the
              // field names differ and nothing else would notice.
              switch byTag->Dict.get(tag) {
              | Some(_) =>
                log.error(
                  ~comp="Dcb_Builder",
                  `Two DCB slices in "${name}" both declare the command "${tag}". ` ++
                  "Owner stamping resolves a command by that name alone, so it cannot " ++ "tell them apart. Rename one of the constructors.",
                )
              | None => byTag->Dict.set(tag, (commandSchema, partitionTagOf(S.Spec.name)))
              }
            })
          }
        })
        byTag
      }

      let dcbGenerateCommandOutput =
        dcbCommandTopic
        ->Component.operations
        ->Pulumi.Output.apply(ops => {
          let make = (commandSchema, partitionTag) =>
            CommandGenerator_Callback.makeGenerateCommand(
              ~publishJsons=ops.publishJsons,
              ~publishJsonsAndWait=?ops.publishJsonsAndWait,
              ~serviceName=name,
              ~commandSchema,
              ~componentKind=CommandGenerator_Callback.StateChangeSlice,
              ~stripIdFromParams=false,
              ~partitionTag?,
            )
          let byTag = Dict.make()
          dcbCommandSchemasByTag
          ->Dict.toArray
          ->Array.forEach(((tag, (schema, partitionTag))) =>
            byTag->Dict.set(tag, make(schema, partitionTag))
          )
          // A command no slice claims keeps the permissive generator — what every
          // command got before this change — so nothing that reaches this handler
          // by another route starts failing. It also cannot stamp, which is why
          // the unknown case is logged rather than left to look like a success.
          (byTag, make(S.json->S.castToUnknown, None))
        })

      let dcbHandler =
        (dcbHandlerBase, inboundReceiversOutput, dcbGenerateCommandOutput)
        ->Pulumi.Output.all3
        ->Pulumi.Output.apply(((baseHandler, receivers, (generatorsByTag, generateFallback))) => {
          let composite = (event, ctx) => {
            let raw: dict<JSON.t> = event->Obj.magic
            switch raw->Dict.get("__inboundTranslation") {
            | Some(_) =>
              let invocation: InboundTranslationSlice_Callback.doorInvocation = event->Obj.magic
              switch receivers->Dict.get(invocation.fieldName) {
              | Some(receiveFn) =>
                Effect.promise(async () => {
                  let result = await receiveFn(
                    invocation.arguments,
                    ~caller=InboundTranslationSlice_Callback.doorCaller(invocation.identity),
                  )
                  let response =
                    result
                    ->InboundTranslationSlice_Callback.receiveResultToOutcome
                    ->CommandTopic.commandOutcomeToJson
                  response->Obj.magic
                })
              | None => baseHandler(event, ctx)
              }
            | None =>
              // Check for CommandGenerator.payload format (AppSync direct invocation)
              switch (raw->Dict.get("command"), raw->Dict.get("arguments")) {
              | (Some(JSON.String(_)), Some(_)) =>
                let payload: CommandGenerator.payload = event->Obj.magic
                let generateCommand = switch generatorsByTag->Dict.get(payload.command) {
                | Some(g) => g
                | None =>
                  log.warn(
                    ~comp="Dcb_Builder",
                    `No DCB slice in "${name}" declares the command "${payload.command}", ` ++
                    "so it is dispatched without an owner stamp. Any field the command " ++ "marks as its owner keeps the value the caller sent.",
                  )
                  generateFallback
                }
                generateCommand(payload)->Effect.map(msgId => msgId->Obj.magic)->Obj.magic
              | _ => baseHandler(event, ctx)
              }
            }
          }
          composite->Obj.magic
        })

      // Resources the sync Lambda needs access to. An InboundTranslationSlice
      // exposes its audit table under `queryDb.resources` — its top-level
      // `resources` is empty — and the sync DCB command Lambda is the Route 0
      // target that writes those audit rows. Granting only `outputs.resources`
      // left the Lambda role without `PutItem` on the audit table, so every
      // audit write failed with AccessDenied (swallowed at the write site,
      // surfacing only as a permanently empty audit view). Include the audit
      // table's resources so the role can write it.
      let dcbResources = Array.concat(
        stateChangeSlicesOutputs->Dict.valuesToArray->Array.flatMap(outputs => outputs.resources),
        inboundTranslationSlicesOutputs
        ->Dict.valuesToArray
        ->Array.flatMap(outputs =>
          Array.concat(outputs.resources, outputs.queryDb->Option.mapOr([], db => db.resources))
        ),
      )

      // Resources the async Lambda needs access to
      let asyncDcbResources =
        asyncStateChangeSlicesOutputs
        ->Dict.valuesToArray
        ->Array.flatMap(outputs => outputs.resources)

      let inboundDoors = inboundTranslationSliceData->Array.flatMap(((_, doors, _, _)) => doors)
      let inboundFieldNames = inboundDoors->Array.map(door => door.fieldName)
      let inboundSchemas = inboundDoors->Array.map(door => door.schema)

      // Collect DCB mutation field names + TAGs for AppSync resolver creation
      // (excludes @noApi slices — includes both sync and async)
      // One (fieldName, TAG) pair per API-exposed command constructor. The AWS
      // resolver layer (CommandGeneratorResolvers_AppSync.makeDcb) zips these into
      // one resolver per field, each injecting its own constructor TAG into the
      // Lambda payload — so a multi-command slice's every command is dispatchable.
      let dcbMutationData = stateChangeSlices->Array.flatMap((module(S: StateChangeSlice.T)) => {
        let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
        if ApiNoApiHelpers.isNoApi(commandSchema) {
          []
        } else {
          Api_Naming.sliceMutationFields(~plugin=apiNamePrefix, ~slice=S.Spec.name, ~commandSchema)
        }
      })
      let dcbFieldNames = dcbMutationData->Array.map(((f, _)) => f)
      let dcbTags = dcbMutationData->Array.map(((_, t)) => t)

      let dcbConnectFn = (~runtime) => {
        DcbCommandTopic.connect(~runtime, ~resources=dcbResources, dcbCommandTopic)

        if inboundFieldNames->Array.length > 0 {
          switch HooksConfig.hooks.inboundAppSyncResolverHook {
          | Some(hook) =>
            hook({
              runtime: runtime->Obj.magic,
              fieldNames: inboundFieldNames,
              externalInputSchemas: inboundSchemas,
              opts,
            })
          | None => ()
          }
        }

        if dcbFieldNames->Array.length > 0 {
          switch HooksConfig.hooks.dcbAppSyncResolverHook {
          | Some(hook) =>
            hook({
              runtime: runtime->Obj.magic,
              fieldNames: dcbFieldNames,
              tags: dcbTags,
              onAdminApi,
              opts,
            })
          | None => ()
          }
        }
      }

      // Notify platform hook that all DCB slices are created (AWS calls finish on bundled builders).
      // Pass dcbEventLog so the platform can wait for its operations to resolve before calling finish().
      HooksConfig.hooks.onDcbSlicesCreated->Option.forEach(hook => hook(dcbEventLog->Obj.magic))

      // Per-component runtime overrides (plugin.json `runtime`) for the
      // StateChangeSlices hosted on each shared DCB command Lambda. Only
      // explicit overrides contribute (default 0); the platform folds them
      // with the per-flavor commandHandlerConfig floor. Sync slices land on
      // `<Plugin>DcbCmdHandler`, async on `<Plugin>DcbAsyncCmdHandler`.
      let sliceMemoryFloor = slices =>
        slices->Array.reduce(0, (acc, module(M: StateChangeSlice.T)) =>
          Math.Int.max(
            acc,
            ReventlessInfra.RuntimeHints.resolveMemory(
              componentRuntime->Dict.get(M.Spec.name),
              ~default=0,
            ),
          )
        )
      let sliceTimeoutFloor = slices =>
        slices->Array.reduce(0, (acc, module(M: StateChangeSlice.T)) =>
          Math.Int.max(
            acc,
            ReventlessInfra.RuntimeHints.resolveTimeout(
              componentRuntime->Dict.get(M.Spec.name),
              ~default=0,
            ),
          )
        )

      let dcbRuntimeSetup = () => {
        dcbCommandTopic->RuntimeBuilder.forDcbCommandTopic(
          ~handler=dcbHandler,
          ~connect=dcbConnectFn,
          ~memorySize=sliceMemoryFloor(syncSlices),
          ~timeout=sliceTimeoutFloor(syncSlices),
        )
        // Set up async CommandTopic Lambda if any async slices are configured
        asyncDcbCommandTopicOpt->Option.forEach(asyncDcbCommandTopic => {
          let asyncDcbHandler = DcbAsyncCommandTopic.makeFilteringHandler(asyncDcbCommandTopic)
          let asyncDcbConnectFn = (~runtime) =>
            DcbAsyncCommandTopic.connect(
              ~runtime,
              ~resources=asyncDcbResources,
              asyncDcbCommandTopic,
            )
          asyncDcbCommandTopic->RuntimeBuilder.forDcbCommandTopic(
            ~handler=asyncDcbHandler->Obj.magic,
            ~connect=asyncDcbConnectFn,
            ~memorySize=sliceMemoryFloor(asyncSlices),
            ~timeout=sliceTimeoutFloor(asyncSlices),
          )
        })
      }

      // DCB-specific API schema entries. A state change slice has one field per
      // constructor, each gated by its own rule; an inbound slice has one field,
      // gated by `inboundDoorPermission`, and checks each command in `receive`.
      let mutationEntriesFromSlices =
        stateChangeSlices->Array.filterMap((module(S: StateChangeSlice.T)) => {
          let commandSchema = S.Spec.commandSchema->Reventless.DcbTag.toUnknownSchema
          let fieldSpecs = Api_Naming.sliceMutationFields(
            ~plugin=apiNamePrefix,
            ~slice=S.Spec.name,
            ~commandSchema,
          )
          if ApiNoApiHelpers.isNoApi(commandSchema) || fieldSpecs->Array.length == 0 {
            None
          } else {
            let sliceDef =
              pluginStructure->Option.flatMap(s =>
                s.stateChangeSlices->Array.find(d => d.name == S.Spec.name)
              )
            // One SDL field per constructor, each with its own constructor's args and
            // its own per-constructor authorization rule.
            let fieldPermissions = Dict.make()
            fieldSpecs->Array.forEach(((fieldName, ctor)) =>
              fieldPermissions->Dict.set(
                fieldName,
                S.Spec.authorizationOf(ctor)->Reventless.Authorization.named,
              )
            )
            Some({
              ReventlessInfra.Api.fieldNames: fieldSpecs->Array.map(((f, _)) => f),
              commandSchema,
              fieldPermissions,
              // Slice key fields (e.g. `orderId`) are payload args; there is no
              // separate aggregate `id`. A multi-variant slice command is a sury
              // `Union`, so without this the generator would inject `id: ID!`.
              injectIdArg: false,
              systemCallable: systemCallableComponents->Array.includes(S.Spec.name),
              linkedViews: ?(sliceDef->Option.map(d => d.linkedViews)),
              consistencyRead: ?(sliceDef->Option.flatMap(d => d.consistencyRead)),
            })
          }
        })

      let mutationEntriesFromInboundSlices =
        inboundTranslationSlices
        ->Array.filter((module(ITS: InboundTranslationSlice.T)) =>
          InboundTranslationSlice_Callback.exposesMutation(
            ITS.Spec.externalInputSchema->S.castToUnknown,
          )
        )
        ->Array.map((module(ITS: InboundTranslationSlice.T)) => {
          // One field per case of a variant input, each named for its case, which
          // is how the schema generator finds the case a field's arguments are.
          let fieldNames =
            InboundTranslationSlice_Callback.mutationDoors(
              ~plugin=name,
              ~slice=ITS.Spec.name,
              ITS.Spec.externalInputSchema->S.castToUnknown,
            )->Array.map(door => door.fieldName)
          let fieldPermissions = Dict.make()
          doorPermissionIn(
            pluginStructure,
            ~component=ITS.Spec.name,
            ITS.Spec.commandSchema,
            ITS.Spec.authorizationOf,
          )->Option.forEach(rule =>
            fieldNames->Array.forEach(fieldName => fieldPermissions->Dict.set(fieldName, rule))
          )
          {
            ReventlessInfra.Api.fieldNames,
            commandSchema: ITS.Spec.externalInputSchema->S.castToUnknown,
            fieldPermissions,
            injectIdArg: false,
          }
        })

      let stateViewEntries = stateViewSlices->Array.map((module(V: StateViewSlice.T)) => {
        let qn = Api_Naming.queryFieldNamesForStateView(
          ~plugin=name,
          ~viewName=V.Spec.name,
          ~plural=?Api_Naming.declaredPlural(V.Spec.stateSchema->S.castToUnknown),
          ~singular=?Api_Naming.declaredSingular(V.Spec.stateSchema->S.castToUnknown),
        )
        let subIdField = V.Spec.subIdConfig->Option.map(c => c.subIdField)
        let indexes = V.Spec.config.indexes
        let indexQueries = if indexes->Array.length > 0 {
          Some(indexes)
        } else {
          None
        }
        let resolved = Api_Naming.resolvedFieldsOfConfig(~plugin=name, V.Spec.config)
        let resolvedFields = if resolved->Array.length > 0 {
          Some(resolved)
        } else {
          None
        }
        {
          ReventlessInfra.Api.singleFieldName: qn.singleFieldName,
          listFieldName: qn.listFieldName,
          returnTypeName: qn.returnTypeName,
          stateSchema: V.Spec.stateSchema->Reventless.DcbTag.toUnknownSchema,
          authorization: None,
          // The view listing the invitations is gated by the plugin's table.
          permission: pluginStructure
          ->Option.flatMap(s => Plugin_Structure.admissionDoorRuleOf(s, V.Spec.name))
          ->Option.getOr(V.Spec.authorization->Reventless.Authorization.named),
          systemCallable: systemCallableComponents->Array.includes(V.Spec.name),
          includeIdParam: qn.includeIdParam,
          connectionSpec: true,
          ?subIdField,
          ?indexQueries,
          ?resolvedFields,
        }
      })

      // What the framework keeps for a slice is read by the deployment's operators.
      let operators = Reventless.OwnerScope.operators()

      let automationEntries = automationSlices->Array.map((module(A: AutomationSlice.T)) => {
        let qn = Api_Naming.queryFieldNamesForSliceQueryDb(~plugin=name, ~queryDbName=A.queryDbName)
        {
          ReventlessInfra.Api.singleFieldName: qn.singleFieldName,
          listFieldName: qn.listFieldName,
          returnTypeName: qn.returnTypeName,
          stateSchema: AutomationSlice_Callback.todoRowSchemaFor(
            A.Spec.todoItemSchema,
          )->S.castToUnknown,
          authorization: None,
          permission: operators,
          connectionSpec: true,
        }
      })

      // A scheduled slice's schedules: when it runs, and who set it.
      let scheduleEntries = automationSlices->Array.filterMap((module(A: AutomationSlice.T)) =>
        A.schedulesDbName->Option.map(queryDbName => {
          let qn = Api_Naming.queryFieldNamesForSliceQueryDb(~plugin=name, ~queryDbName)
          {
            ReventlessInfra.Api.singleFieldName: qn.singleFieldName,
            listFieldName: qn.listFieldName,
            returnTypeName: qn.returnTypeName,
            stateSchema: AutomationSlice_Schedules.rowSchema->S.castToUnknown,
            authorization: None,
            permission: operators,
            connectionSpec: true,
          }
        })
      )

      let outboundEntries =
        outboundTranslationSlices->Array.map((module(O: OutboundTranslationSlice.T)) => {
          let qn = Api_Naming.queryFieldNamesForSliceQueryDb(
            ~plugin=name,
            ~queryDbName=O.queryDbName,
          )
          {
            ReventlessInfra.Api.singleFieldName: qn.singleFieldName,
            listFieldName: qn.listFieldName,
            returnTypeName: qn.returnTypeName,
            stateSchema: OutboundTranslationSlice_Callback.todoRowSchemaFor(
              O.Spec.outboundItemSchema,
            )->S.castToUnknown,
            authorization: None,
            permission: operators,
            connectionSpec: true,
          }
        })

      // A door open to visitors keeps no audit log, so it has no fields for one.
      let inboundEntries =
        inboundTranslationSlices->Array.filterMap((module(I: InboundTranslationSlice.T)) =>
          I.audited
            ? {
                let qn = Api_Naming.queryFieldNamesForSliceQueryDb(
                  ~plugin=name,
                  ~queryDbName=I.queryDbName,
                )
                Some({
                  ReventlessInfra.Api.singleFieldName: qn.singleFieldName,
                  listFieldName: qn.listFieldName,
                  returnTypeName: qn.returnTypeName,
                  stateSchema: InboundTranslationSlice_Callback.auditRowSchema->S.castToUnknown,
                  authorization: None,
                  permission: operators,
                  connectionSpec: true,
                })
              }
            : None
        )

      // Every event this plugin's slices produce lands in the one DCB event log,
      // so the log's schema entry is the union of all of them. Taking the first
      // slice's schema as representative left the readers of that entry — the
      // upload claimer's `CLAIM_REF_FIELDS`, MCP's event-history resource —
      // describing one slice and silently blind to the rest.
      let allProducedSchemas =
        stateChangeSlices->Array.map((module(Sc: StateChangeSlice.T)) =>
          Sc.Spec.eventSchema->S.castToUnknown
        )

      // Derive the DCB command topic's queue URL *after* the component's
      // construct has stored its real resources. This reads `Component.outputs`
      // as a synchronous side channel inside a callback gated on a DIFFERENT
      // output (`Component.operations`, which resolves only post-construct) —
      // reading `resources[0].id` at build time instead captured the SQS
      // Queue's not-yet-resolved `.id`, which degenerated to the
      // `{BS_PRIVATE_NESTED_SOME_NONE: 0}` nested-option sentinel and silently
      // broke the Plugin EventCollector's sqs:SendMessage grant (cross-plugin
      // extension → DCB-slice publishes → IAM AccessDenied).
      //
      // CONSUMER CONSTRAINT: because the value comes from that gated
      // side-channel read (not from the `operations` payload itself), it must
      // be resolved with a direct `.apply`, NOT batched through
      // `Pulumi.Output.all`/`all2` — `all` invokes the callback at a different
      // point in the graph where the side-channel read still yields the
      // sentinel (verified on both preview and up). The EC grant builder
      // therefore resolves it per-target. See
      // docs/analysis/ec-publish-to-aggregates-grant-broken.md.
      let dcbCommandTopicQueueUrl =
        dcbCommandTopic
        ->Component.operations
        ->Pulumi.Output.flatMap(_ops => {
          let outputs: CommandTopic.outputs = dcbCommandTopic->Component.outputs->Obj.magic
          switch outputs.resources->Array.get(0) {
          | Some(r) => r.id
          | None => Pulumi.Output.make("")
          }
        })
      {
        dcbEventLogOutputs: dcbEventLog->Component.outputs,
        stateChangeSlicesOutputs: Dict.fromArray(
          Array.concat(
            stateChangeSlicesOutputs->Dict.toArray,
            asyncStateChangeSlicesOutputs->Dict.toArray,
          ),
        ),
        stateViewSlicesOutputs,
        automationSlicesOutputs,
        outboundTranslationSlicesOutputs,
        inboundTranslationSlicesOutputs,
        dcbRuntimeSetup,
        dcbPublishJsons: publishJsons,
        dcbCommandTopicQueueUrl,
        mutationEntries: Array.concat(mutationEntriesFromSlices, mutationEntriesFromInboundSlices),
        queryEntries: stateViewEntries
        ->Array.concat(automationEntries)
        ->Array.concat(scheduleEntries)
        ->Array.concat(outboundEntries)
        ->Array.concat(inboundEntries),
        eventLogEntries: if allProducedSchemas->Array.length > 0 {
          [
            {
              ReventlessInfra.Api.busKey: name ++ "DcbEventLog",
              displayName: name,
              eventSchema: allProducedSchemas->mergedEventSchema,
            },
          ]
        } else {
          []
        },
      }
    } else {
      emptyResult
    }
  }
}
