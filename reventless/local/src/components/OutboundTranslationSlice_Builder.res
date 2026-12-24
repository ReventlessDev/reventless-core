// In-memory OutboundTranslationSlice builder.
// Wires in-memory adapters and delegates to the core ReventlessCore.OutboundTranslationSlice_Builder;
// each slice it makes joins the local sweep.

module Make = (Bus: LocalBus.T) => {
  module RuntimeEnvironment = LocalRuntimeEnvironment
  module EventCollectorChannel = LocalEventCollectorChannel.Make(Bus)
  module EventCollectorRuntimeBuilder = LocalEventCollectorRuntime_Builder.Make(
    Bus,
    EventCollectorChannel,
  )
  module QueryDbStorage = LocalQueryDbStorage.Make(Bus)
  module QueryDbResolvers = QueryDbResolvers_GraphQL.Make(Bus)

  // InMemory api/apiRole are both unit
  module Api = {
    let api = () => ()
    let apiRole = () => ()
  }

  module CoreMaker = ReventlessCore.OutboundTranslationSlice_Builder.Make(
    RuntimeEnvironment,
    QueryDbStorage,
    QueryDbResolvers,
    EventCollectorChannel,
    EventCollectorRuntimeBuilder,
    Api,
    LocalCapabilities,
    LocalAutomationRows.Make(Bus),
  )

  module Make = (
    Spec: Reventless.OutboundTranslationSlice.Spec,
    Translation: Reventless.OutboundTranslationSlice.Translation with module Spec := Spec,
  ) => {
    module Inner = CoreMaker.Make(Spec, Translation)
    module Spec = Spec
    module Translation = Translation
    type component = Inner.component
    let queryDbName = Inner.queryDbName
    let make = (
      ~dcbEventLog,
      ~allEventTopics=?,
      ~publishJsons,
      ~publishJsonsAndWait=?,
      ~runtime=?,
      ~opts=?,
    ) => {
      let component = Inner.make(
        ~dcbEventLog,
        ~allEventTopics?,
        ~publishJsons,
        ~publishJsonsAndWait?,
        ~runtime?,
        ~opts?,
      )
      let name = ReventlessCore.ReadModelKey.current(Spec.name)
      // Not awaited: an outside service that never answers must not hold up the
      // deadlines the same sweep serves.
      LocalAutomationSweep.register(~name, async () => {
        let ops = await component->ReventlessCore.Component.operations->TestRunner.resolve
        let _ = ops.translatePending()->Promise.catch(exn => {
          ReventlessCore.EffectLogger.logError(
            ~comp=`OutboundTranslationSlice(${Spec.name})`,
            `sweep failed: ${exn
              ->JsExn.fromException
              ->Option.flatMap(JsExn.message)
              ->Option.getOr("unknown")}`,
          )->Effect.runSync
          Promise.resolve()
        })
      })
      component
    }
    // Re-expose operations for test resolution
    let operations: component => Pulumi.Output.t<
      ReventlessCore.OutboundTranslationSlice.operations,
    > = ReventlessCore.Component.operations
  }
}
