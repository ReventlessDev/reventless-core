// AutomationSlice builder — creates the TODO list QueryDb, EventCollector,
// and wires the event handler (Phase 1 + Phase 2) plus exposes processPending.
//
// Plan 04: subscribes to events from any combination of Aggregate EventTopics
// and DCB EventLog topics declared by the slice's `Mappings.mappings`. The
// caller passes `~allEventTopics` (the plugin-wide topic dict) — the slice
// filters down to topics matching its mappings' source names.
//
// Follows the StateViewSlice_Builder pattern for adapter injection.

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
  // The platform's schedules of a slice, for the runtime this builder's operations run on.
  Schedules: {
    let platformFor: (~slice: string) => ReventlessInfra.AutomationSlice.platformSchedules
  },
  // What the platform provisioned: the key a work item carrying personal data is
  // fingerprinted with. A thunk, as on the outbound builder, so a platform
  // resolves it when the runtime exists.
  Capabilities: {
    let capabilities: unit => Reventless.Capabilities.t
  },
  // How the platform reads a view's rows for an automation that works through one,
  // asked once the slice is built, in its plugin's attribution. `None` where this
  // builder's operations do not run.
  Rows: {
    let readerFor: (~slice: string) => option<AutomationSlice_Callback.readRows>
    // Every row of one of the slice's own stores, for a runtime that starts over rows
    // an earlier one left; asked while the slice is built, like `readerFor`.
    let storedRows: (~store: string) => option<unit => array<JSON.t>>
  },
) => {
  let finish = EventCollectorRuntimeBuilder.finish
  module Make = (
    Spec: Reventless.AutomationSlice.Spec,
    Automation: Reventless.AutomationSlice.Automation with module Spec := Spec,
  ): (AutomationSlice.T with module Spec = Spec) => {
    module Spec = Spec
    module Automation = Automation
    type component = AutomationSlice.component

    module Callback = AutomationSlice_Callback.Make(Spec, Automation)

    let queryDbName = Spec.name ++ "Todo"

    // Names of all sources this slice subscribes to (deduplicated). Multiple
    // mappings can share a source name (e.g., two mappings reading the same
    // Aggregate's events for different reasons).
    let mappedSources =
      Automation.mappings
      ->Array.map((module(M: Automation.Mapping)) => M.sourceName)
      ->Belt.Set.String.fromArray
      ->Belt.Set.String.toArray

    // The event-topic sources; `Clock` is delivered by the slice's schedules, not a topic.
    let sourceNames = mappedSources->Array.filter(name => name != Reventless.Clock.name)
    let readsClock = mappedSources->Array.includes(Reventless.Clock.name)

    // QueryDb for TODO list — stores todoRow keyed by string ID
    module TodoQueryDbSpec = {
      module Id = Reventless.Id.String
      let name = queryDbName
      let moduleUrl: string = %raw(`import.meta.url`)
      type state = AutomationSlice_Callback.todoRow
      let stateSchema = AutomationSlice_Callback.todoRowSchema
      let config = Reventless.ReadModel.config()
      let subIdConfig: option<Reventless.ReadModel.subIdConfig<state>> = None
      type role = Reventless.Role.name
      let authorization: Reventless.Authorization.rule<role> = Reventless.OwnerScope.operators()
      let visibility: Reventless.Visibility.t = Public
    }

    module SpecificQueryDb = QueryDb_Builder.Make(TodoQueryDbSpec, QueryDbStorage, QueryDbResolvers)

    // The schedules store: a row per key, made only for a slice that maps the Clock.
    let schedulesStoreName = Spec.name ++ "Schedule"
    let schedulesDbName = readsClock ? Some(schedulesStoreName) : None
    module SchedulesQueryDbSpec = {
      module Id = Reventless.Id.String
      let name = schedulesStoreName
      let moduleUrl: string = %raw(`import.meta.url`)
      type state = AutomationSlice_Schedules.row
      let stateSchema = AutomationSlice_Schedules.rowSchema
      let config = Reventless.ReadModel.config()
      let subIdConfig: option<Reventless.ReadModel.subIdConfig<state>> = None
      type role = Reventless.Role.name
      let authorization: Reventless.Authorization.rule<role> = Reventless.OwnerScope.operators()
      let visibility: Reventless.Visibility.t = Public
    }
    module SchedulesQueryDb = QueryDb_Builder.Make(
      SchedulesQueryDbSpec,
      QueryDbStorage,
      QueryDbResolvers,
    )

    // Written whole, and a key the rows no longer hold is deleted.
    let syncSchedules = async (
      ops: option<SchedulesQueryDb.operations>,
      ~stored: ref<array<string>>,
    ) =>
      switch ops {
      | Some(ops) =>
        let keys = Callback.schedules->Dict.keysToArray
        for i in 0 to keys->Array.length - 1 {
          let key = keys->Array.getUnsafe(i)
          let _ = await ops.save(
            key->Reventless.Id.String.makeFromString,
            Callback.schedules->Dict.getUnsafe(key),
            QueryDb.Overwrite,
            None,
          )
        }
        let gone = stored.contents->Array.filter(key => !(keys->Array.includes(key)))
        for i in 0 to gone->Array.length - 1 {
          let _ = await ops.delete(
            gone->Array.getUnsafe(i)->Reventless.Id.String.makeFromString,
            None,
          )
        }
        stored := keys
      | None => ()
      }
    module SpecificEventCollector = EventCollector_Builder.Make(
      RuntimeEnvironment,
      EventCollectorChannel,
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
      ~allEventTopics: EventTopic.allOutputs,
      ~publishJsons,
      ~publishJsonsAndWait: Pulumi.Output.t<option<CommandTopic.publishJsonsAndWait>>,
      ~context: Reventless.AutomationSlice.context,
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
        ~owner={kind: ComponentType.AutomationSlice, name: Spec.name},
        ~opts,
      )

      // Fail-fast: every Mapping.sourceName must resolve to a topic in
      // `allEventTopics`. Catches Aggregate-name typos and DCB-source-name
      // typos (e.g. "FooDcb" instead of "FooDcbEventLog"). Without this check
      // `EventTopic.filter` silently drops the unknown source, the
      // EventCollector subscribes to nothing, and the slice runs on no events
      // — which surfaces as "TODO list never populates" much later.
      sourceNames->Array.forEach(sourceName =>
        if !(allEventTopics->Dict.has(sourceName)) {
          let availableNames =
            allEventTopics->Dict.keysToArray->Array.toSorted(String.compare)->Array.join(", ")
          JsError.throwWithMessage(
            `AutomationSlice "${Spec.name}" has a Mapping with sourceName "${sourceName}", ` ++
            `but no EventTopic with that key exists in allEventTopics. ` ++
            `Available source names: [${availableNames}]. ` ++
            `Check Mapping.Make's first arg matches an Aggregate Spec.name or a DCB ` ++ `source name (typically "<pluginName>DcbEventLog").`,
          )
        }
      )

      // A `Clock` mapping receives ticks only from a declared schedule, or from one an
      // event sets through another mapping's `reschedule`.
      if readsClock && Spec.schedule->Option.isNone && sourceNames->Array.length == 0 {
        JsError.throwWithMessage(
          `AutomationSlice "${Spec.name}" maps the Clock source but declares no schedule ` ++
          `and reads no event that could set one, so no tick will ever reach it. ` ++ `Declare \`let schedule\` on its spec.`,
        )
      }

      let schedulesDb = readsClock
        ? Some(
            SchedulesQueryDb.make(
              ~api=Api.api(),
              ~apiRole=Api.apiRole(),
              ~owner={kind: ComponentType.AutomationSlice, name: Spec.name},
              ~opts,
            ),
          )
        : None
      let schedulesOps: Pulumi.Output.t<option<SchedulesQueryDb.operations>> = switch schedulesDb {
      | Some(db) => db->Component.operations->Pulumi.Output.apply(ops => Some(ops))
      | None => Pulumi.Output.make(None)
      }
      let platform = Schedules.platformFor(~slice=Spec.name)
      let readRows = Automation.worksThrough->Option.flatMap(_ => Rows.readerFor(~slice=Spec.name))
      let storedSchedules = ref([])

      // The to-do list and the schedules live in memory and are written to their
      // stores, so what an earlier runtime left is read back before anything else
      // happens here: an event for an item already stored must find it, and a
      // reconcile must know the times events set.
      let storedItemRows = Rows.storedRows(~store=queryDbName)
      let storedScheduleRows = schedulesDbName->Option.flatMap(store => Rows.storedRows(~store))
      let restored = ref(false)
      let restoreOnce = () =>
        if !restored.contents {
          restored := true
          storedItemRows->Option.forEach(read => {
            let count = Callback.restoreItems(read())
            if count > 0 {
              EffectLogger.logInfo(
                ~comp=`AutomationSlice(${Spec.name})`,
                `read back ${count->Int.toString} unfinished item(s)`,
              )->Effect.runSync
            }
          })
          storedScheduleRows->Option.forEach(read => {
            Callback.restoreSchedules(read())
            storedSchedules := Callback.schedules->Dict.keysToArray
          })
        }

      // Filter to only the topics this slice consumes from.
      let sourceSet = sourceNames->Belt.Set.String.fromArray
      let eventTopics = allEventTopics->EventTopic.filter(sourceSet)

      // Build the EventCollector inside an Output.all2 so both `queryDbOps`
      // and `publishJsonsFn` are captured in the same closure. The
      // jsonEventsHandler then has direct access to `publishJsonsFn` —
      // avoids racing a side-effect-only `publishJsons.apply` against the
      // first event arrival (which silently dropped Phase 2 in the previous
      // shape).
      let eventCollector =
        (queryDb->Component.operations, publishJsons, schedulesOps, publishJsonsAndWait)
        ->Pulumi.Output.all4
        ->Pulumi.Output.apply(((queryDbOps, publishJsonsFn, schedulesOps, publishJsonsAndWait)) => {
          let ec = SpecificEventCollector.make(
            ~name=Spec.name,
            ~eventTopics,
            ~owner={kind: ComponentType.AutomationSlice, name: Spec.name},
            ~opts,
          )

          let jsonEventsHandler: EventCollector.jsonEventsHandler = stream =>
            stream
            ->Stream.runCollect
            ->Effect.flatMap(jsons =>
              Effect.promise(
                async () => {
                  restoreOnce()
                  // Phase 1: per-source decode + collect/resolve, threaded with context
                  await Callback.phase1(jsons, context, ~capabilities=Capabilities.capabilities())
                  // Sync the post-phase-1 TODO state so consumers awaiting the
                  // originating publishEvent observe Pending rows immediately.
                  await syncToQueryDb(queryDbOps)
                  // The schedule rows are stored first, then the platform follows them.
                  switch Callback.takeScheduleChanges() {
                  | [] => ()
                  | changes =>
                    await syncSchedules(schedulesOps, ~stored=storedSchedules)
                    await AutomationSlice_Schedules.tell(platform, changes)
                  }
                  // Phase 2 must NOT be awaited here. Phase 2 publishes commands
                  // whose downstream events get fanned out by the bus to all
                  // subscribers of this same topic — including this very fiber.
                  // Awaiting would self-deadlock: the bus's allDone for the
                  // inner event needs this fiber to dequeue it, but the fiber
                  // is still inside this handler. Detaching mirrors the
                  // fire-and-forget shape LocalBus already uses for
                  // cross-plugin EP→Extension routing.
                  let _ =
                    Callback.phase2(publishJsonsFn, ~publishJsonsAndWait?, ~readRows?)
                    ->Promise.then(() => syncToQueryDb(queryDbOps))
                    ->Promise.catch(
                      exn => {
                        let errMsg =
                          exn
                          ->JsExn.fromException
                          ->Option.flatMap(JsExn.message)
                          ->Option.getOr("unknown")
                        EffectLogger.logError(
                          ~comp=`AutomationSlice(${Spec.name})`,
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
          queryDb->Component.operations,
          schedulesOps,
          publishJsonsAndWait,
        )
        ->Pulumi.Output.all5
        ->Pulumi.Output.apply(((
          ecOps,
          publishJsonsFn,
          queryDbOps,
          schedulesOps,
          publishJsonsAndWait,
        )) => {
          let processPending = async () => {
            restoreOnce()
            await Callback.phase2(publishJsonsFn, ~publishJsonsAndWait?, ~readRows?)
            await syncToQueryDb(queryDbOps)
          }
          let reconcileSchedules = async () => {
            restoreOnce()
            if readsClock {
              await AutomationSlice_Schedules.reconcile(
                Callback.schedules,
                platform,
                ~declaredTime=Spec.schedule,
                ~now=Date.now(),
              )
              await syncSchedules(schedulesOps, ~stored=storedSchedules)
            }
          }
          let ops: AutomationSlice.operations = {
            enqueueEvent: ecOps.enqueueEvent,
            // As the AWS sweep does: the rows phase 2 moved are written back.
            processPending,
            tick: async (~key, ~at) => {
              restoreOnce()
              await Callback.phase1(
                [AutomationSlice_Callback.tickEvent(~key, ~at)],
                context,
                ~capabilities=Capabilities.capabilities(),
              )
              await syncToQueryDb(queryDbOps)
              // A once-only schedule's row went when it fired, and a Clock mapping
              // may change schedules too.
              await syncSchedules(schedulesOps, ~stored=storedSchedules)
              await AutomationSlice_Schedules.tell(platform, Callback.takeScheduleChanges())
              await processPending()
            },
            reconcileSchedules,
            rebuildSchedules: async events => {
              restoreOnce()
              Callback.rebuildSchedules(events)
              await reconcileSchedules()
            },
          }
          ops
        }),
      )

      // Outputs.resources are aggregated from all subscribed event topics.
      let aggregatedResources =
        eventTopics
        ->Dict.valuesToArray
        ->Array.flatMap((t: EventTopic.outputs) => t.resources)
      let outputs: AutomationSlice.outputs = {
        resources: aggregatedResources,
        queryDb: queryDb->Component.outputs,
        schedulesDb: ?(schedulesDb->Option.map(db => db->Component.outputs)),
      }
      self->Component.setOutputs(outputs)
    }

    let make = (
      ~allEventTopics,
      ~publishJsons,
      ~publishJsonsAndWait=Pulumi.Output.make(None),
      ~context,
      ~runtime=?,
      ~opts=?,
    ): AutomationSlice.component =>
      Component.make(
        ~componentType=AutomationSlice.componentType->ComponentType.toString,
        ~name=Spec.name,
        ~construct=construct(
          ~allEventTopics,
          ~publishJsons,
          ~publishJsonsAndWait,
          ~context,
          ~runtime,
          ...
        ),
        ~opts,
      )
  }
}
