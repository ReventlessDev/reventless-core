// OutboundTranslationSlice builder — creates the TODO list QueryDb, EventCollector,
// and wires the event handler (Phase 1 + Phase 2) plus exposes translatePending.
//
// Follows the AutomationSlice_Builder pattern for adapter injection.

module Make = (
  RuntimeEnvironment: Runtime.Environment,
  QueryDbStorage: QueryDb_Adapter.Storage,
  QueryDbResolvers: QueryDb_Adapter.Resolvers
    with type api = QueryDbStorage.api
    and type role = QueryDbStorage.role,
  EventCollectorChannel: EventCollector_Adapter.Channel
    with type runtimeParts = RuntimeEnvironment.parts,
  EventCollectorRuntimeBuilder: EventCollectorRuntime_Builder.T
    with module EventCollectorChannel = EventCollectorChannel,
  Api: {
    let api: unit => QueryDbStorage.api
    let apiRole: unit => QueryDbStorage.role
  },
  // What the platform provisioned, for `translate` to reach. A thunk like
  // `Api.api` rather than a value, so a platform can resolve it when the runtime
  // exists rather than when this functor is applied.
  //
  // A functor parameter, not a mutable slot: the platform that omits it does not
  // compile, which is the property D9 chose injection for. This supplies the
  // in-process path; the Lambda entry point supplies its own, because there the
  // callback is driven by a bundled shell rather than by this builder.
  Capabilities: {
    let capabilities: unit => Reventless.Capabilities.t
  },
  // Every row of the slice's own store, for a runtime that starts over rows an earlier
  // one left, asked while the slice is built. `None` where this builder's operations do
  // not run.
  Rows: {
    let storedRows: (~store: string) => option<unit => array<JSON.t>>
  },
) => {
  let finish = EventCollectorRuntimeBuilder.finish
  module Make = (
    Spec: Reventless.OutboundTranslationSlice.Spec,
    Translation: Reventless.OutboundTranslationSlice.Translation with module Spec := Spec,
  ): OutboundTranslationSlice.T => {
    module Spec = Spec
    module Translation = Translation
    type component = OutboundTranslationSlice.component

    module Callback = OutboundTranslationSlice_Callback.Make(Spec, Translation)

    let queryDbName = Spec.name ++ "Todo"

    // QueryDb for TODO list — stores todoRow keyed by string ID
    module TodoQueryDbSpec = {
      module Id = Reventless.Id.String
      let name = queryDbName
      let moduleUrl: string = %raw(`import.meta.url`)
      type state = OutboundTranslationSlice_Callback.todoRow
      let stateSchema = OutboundTranslationSlice_Callback.todoRowSchema
      let config = Reventless.ReadModel.config()
      let subIdConfig: option<Reventless.ReadModel.subIdConfig<state>> = None
      type role = Reventless.Role.name
      let authorization: Reventless.Authorization.rule<role> = Reventless.OwnerScope.operators()
      let visibility: Reventless.Visibility.t = Public
    }

    module SpecificQueryDb = QueryDb_Builder.Make(TodoQueryDbSpec, QueryDbStorage, QueryDbResolvers)
    module SpecificEventCollector = EventCollector_Builder.Make(
      RuntimeEnvironment,
      EventCollectorChannel,
    )

    let decoder = Reventless.DcbDecode.makeDecoder(
      Spec.consumedEventSchema,
      ~versions=Reventless.EventVersions.current,
    )

    let syncToQueryDb = async (queryDbOps: SpecificQueryDb.operations) => {
      let items = Callback.todoItems->Dict.toArray
      let _ = await items->Array.reduce(Promise.resolve(), async (prev, (id, row)) => {
        let _ = await prev
        let _ = await queryDbOps.save(
          id->Reventless.Id.String.makeFromString,
          row,
          QueryDb.Overwrite,
          None,
        )
      })
    }

    let construct = (
      ~dcbEventLog: DcbEventLog.component,
      ~allEventTopics: EventTopic.allOutputs,
      ~publishJsons,
      ~publishJsonsAndWait: Pulumi.Output.t<option<CommandTopic.publishJsonsAndWait>>,
      ~runtime,
      self,
      _name,
    ) => {
      let opts = {Pulumi.ComponentResource.parent: self->Component.toPulumiResource}
      let memorySize = ReventlessInfra.RuntimeHints.resolveMemory(runtime, ~default=1024)
      let timeout = ReventlessInfra.RuntimeHints.resolveTimeout(runtime, ~default=30)

      let queryDb = SpecificQueryDb.make(
        ~api=Api.api(),
        ~apiRole=Api.apiRole(),
        ~owner={kind: ComponentType.OutboundTranslationSlice, name: Spec.name},
        ~opts,
      )

      let dcbEventTopicOutputs: EventTopic.outputs = (dcbEventLog->Component.outputs).eventTopic
      // Key the topic by the source-name convention AutomationSlice and
      // Dcb_Builder use (`<pluginName>DcbEventLog`) rather than by this slice's
      // own name. No backend routes on the key — local subscribes on
      // `resource.name`, AWS reads `Dict.valuesToArray` — but channel specs are
      // merged with `Dict.assign`, so slice-specific keys make one topic appear
      // once per slice instead of collapsing to a single entry.
      let dcbEventLogName =
        (dcbEventLog->Component.toPulumiResource).name->Option.getOr("") ++ "DcbEventLog"

      // Everything this slice could subscribe to: the plugin-wide dict the
      // caller passed, plus its own DCB log — which is always reachable whether
      // or not a dict was supplied, so the `[]` default works in tests and
      // fixtures that construct a slice with nothing else around it.
      let availableTopics = allEventTopics->Dict.copy
      availableTopics->Dict.set(dcbEventLogName, dcbEventTopicOutputs)

      let sourceNames = switch Spec.sourceNames {
      | [] => [dcbEventLogName]
      | declared => declared
      }

      // Fail-fast, mirroring AutomationSlice_Builder: an unknown source name
      // would otherwise be dropped by `EventTopic.filter`, leaving the collector
      // subscribed to nothing. That surfaces much later as "the TODO list never
      // populates", with nothing pointing at the typo that caused it.
      sourceNames->Array.forEach(sourceName =>
        if !(availableTopics->Dict.has(sourceName)) {
          let availableNames =
            availableTopics->Dict.keysToArray->Array.toSorted(String.compare)->Array.join(", ")
          JsError.throwWithMessage(
            `OutboundTranslationSlice "${Spec.name}" declares sourceName "${sourceName}", ` ++
            `but no EventTopic with that key exists. ` ++
            `Available source names: [${availableNames}]. ` ++
            `A source is an Aggregate Spec.name or a DCB source name ` ++ `(typically "<pluginName>DcbEventLog"); \`[]\` means this plugin's own DCB log.`,
          )
        }
      )

      let eventTopics = availableTopics->EventTopic.filter(sourceNames->Belt.Set.String.fromArray)

      // The to-do list lives in memory and is written to its store, so what an earlier
      // runtime left is read back before anything else happens here.
      let storedItemRows = Rows.storedRows(~store=queryDbName)
      let restored = ref(false)
      let restoreOnce = () =>
        if !restored.contents {
          restored := true
          storedItemRows->Option.forEach(read => {
            let count = Callback.restoreItems(read())
            if count > 0 {
              EffectLogger.logInfo(
                ~comp=`OutboundTranslationSlice(${Spec.name})`,
                `read back ${count->Int.toString} unfinished item(s)`,
              )->Effect.runSync
            }
          })
        }

      // Stored before the call goes out, so a runtime that starts after this one stopped
      // mid-call finds the row `Processing` and waits for its claim to run out.
      let claimIn = (
        queryDbOps: SpecificQueryDb.operations,
      ): OutboundTranslationSlice_Callback.claim =>
        async (id, row) => {
          let _ = await queryDbOps.save(
            id->Reventless.Id.String.makeFromString,
            row,
            QueryDb.Overwrite,
            None,
          )
          true
        }

      // Build the EventCollector inside an Output.all2 so both `queryDbOps` and
      // `publishJsonsFn` are captured in the same closure. The jsonEventsHandler
      // then has direct access to `publishJsonsFn` — avoids racing a
      // side-effect-only `publishJsons.apply` against the first event arrival
      // (which silently dropped Phase 2 in the AutomationSlice's previous shape).
      let eventCollector =
        (queryDb->Component.operations, publishJsons, publishJsonsAndWait)
        ->Pulumi.Output.all3
        ->Pulumi.Output.apply(((queryDbOps, publishJsonsFn, publishJsonsAndWait)) => {
          let ec = SpecificEventCollector.make(
            ~name=Spec.name,
            ~eventTopics,
            ~owner={kind: ComponentType.OutboundTranslationSlice, name: Spec.name},
            ~opts,
          )

          let jsonEventsHandler: EventCollector.jsonEventsHandler = stream =>
            stream
            ->Stream.mapEffect(json =>
              Effect.sync(
                () => {
                  // Events arrive as `{id, meta, event}` envelopes (see
                  // Message.composeEventJson'). The decoder works on the inner
                  // `event` payload — TAG + fields at the top level — not the
                  // wrapper. Splitting the wrapper yields eventType "Unknown",
                  // which DcbDecode drops without warning.
                  let envelope = json->JSON.Decode.object
                  let rawEvent =
                    envelope->Option.flatMap(d => d->Dict.get("event"))->Option.getOr(json)
                  // The entity the event was published for. An Aggregate's event
                  // payload does not repeat its own id, so without carrying this
                  // out of the envelope `collect` cannot name the subject of the
                  // outbound item it creates.
                  let sourceId =
                    envelope
                    ->Option.flatMap(d => d->Dict.get("id"))
                    ->Option.flatMap(JSON.Decode.string)
                    ->Option.getOr("")
                  let (eventType, dataDict) = rawEvent->Message.splitMessage
                  let meta = Message.metaOfEnvelope(envelope)
                  switch decoder.decode(
                    ~eventType,
                    ~data=dataDict,
                    ~version=meta->Option.flatMap(m => m.schemaVersion),
                    ~source=Reventless.EventVersions.sourceOf(
                      meta->Option.mapOr("", m => m.service),
                    ),
                  ) {
                  | Some(event) => [(sourceId, event, meta)]
                  | None => []
                  }
                },
              )
            )
            ->Stream.flatMap(events => Stream.fromIterable(events))
            ->Stream.runCollect
            ->Effect.flatMap(eventsArr =>
              Effect.promise(
                async () => {
                  restoreOnce()
                  // Phase 1: collect outbound items
                  await Callback.phase1(
                    eventsArr->Array.map(((sourceId, event, _)) => (sourceId, event)),
                    ~metas=eventsArr->Array.map(((_, _, meta)) => meta),
                    ~capabilities=Capabilities.capabilities(),
                  )
                  // Sync the post-phase-1 TODO state so consumers awaiting the
                  // originating publishEvent observe Pending rows immediately.
                  await syncToQueryDb(queryDbOps)
                  // Phase 2 must NOT be awaited here. If a translation publishes
                  // an inbound command whose downstream events fan back to this
                  // same topic, awaiting would self-deadlock the bus — same
                  // shape as AutomationSlice. Detach it; errors are logged.
                  let _ =
                    Callback.phase2(
                      publishJsonsFn,
                      ~capabilities=Capabilities.capabilities(),
                      ~publishJsonsAndWait?,
                      ~claim=claimIn(queryDbOps),
                    )
                    ->Promise.then(() => syncToQueryDb(queryDbOps))
                    ->Promise.catch(
                      exn => {
                        let errMsg =
                          exn
                          ->JsExn.fromException
                          ->Option.flatMap(JsExn.message)
                          ->Option.getOr("unknown")
                        EffectLogger.logError(
                          ~comp=`OutboundTranslationSlice(${Spec.name})`,
                          `detached phase 2 error: ${errMsg}`,
                        )->Effect.runSync
                        Promise.resolve()
                      },
                    )
                },
              )
            )

          let handler = SpecificEventCollector.makeHandler(~eventCollector=ec, ~jsonEventsHandler)
          let resources = (queryDb->Component.outputs).resources
          ec->EventCollectorRuntimeBuilder.forEventCollector(
            ~handler,
            ~eventTopics,
            ~resources,
            ~memorySize,
            ~timeout,
          )
          ec
        })

      self->Component.setOperations(
        (
          eventCollector->Pulumi.Output.flatMap(ec => ec->Component.operations),
          publishJsons,
          publishJsonsAndWait,
          queryDb->Component.operations,
        )
        ->Pulumi.Output.all4
        ->Pulumi.Output.apply(((ecOps, publishJsonsFn, publishJsonsAndWait, queryDbOps)) => {
          let ops: OutboundTranslationSlice.operations = {
            enqueueEvent: ecOps.enqueueEvent,
            // As the AWS sweep does: the rows phase 2 moved are written back.
            translatePending: async () => {
              restoreOnce()
              await Callback.phase2(
                publishJsonsFn,
                ~capabilities=Capabilities.capabilities(),
                ~publishJsonsAndWait?,
                ~claim=claimIn(queryDbOps),
              )
              await syncToQueryDb(queryDbOps)
            },
          }
          ops
        }),
      )

      // Aggregated across every subscribed topic, as AutomationSlice does — with
      // more than one source, the DCB log's resources alone are an undercount.
      let aggregatedResources =
        eventTopics->Dict.valuesToArray->Array.flatMap((t: EventTopic.outputs) => t.resources)
      let outputs: OutboundTranslationSlice.outputs = {
        resources: aggregatedResources,
        queryDb: queryDb->Component.outputs,
      }
      self->Component.setOutputs(outputs)
    }

    let make = (
      ~dcbEventLog,
      // Defaulted so every existing call site — fixtures included — keeps
      // compiling; a slice with no declared sources needs nothing but its own
      // DCB log, which `construct` adds regardless.
      ~allEventTopics=Dict.make(),
      ~publishJsons,
      ~publishJsonsAndWait=Pulumi.Output.make(None),
      ~runtime=?,
      ~opts=?,
    ): OutboundTranslationSlice.component =>
      Component.make(
        ~componentType=OutboundTranslationSlice.componentType->ComponentType.toString,
        ~name=Spec.name,
        ~construct=construct(
          ~dcbEventLog,
          ~allEventTopics,
          ~publishJsons,
          ~publishJsonsAndWait,
          ~runtime,
          ...
        ),
        ~opts,
      )
  }
}
