// Capture the framework's Projection module before the functor arg shadows it.
module FrameworkProjection = Projection

module type T = {
  module Spec: Reventless.StateViewSlice.Spec
  module Projection: Reventless.StateViewSlice.Projection with module Spec := Spec
  type queryDbOperations

  let eventsHandler: (
    queryDbOperations,
    array<ReventlessInfra.DcbEventLog.rawSequencedEvent>,
  ) => promise<unit>
}

module Make = (
  Spec: Reventless.StateViewSlice.Spec,
  Projection: Reventless.StateViewSlice.Projection with module Spec := Spec,
): (T with module Spec = Spec and module Projection := Projection) => {
  module Spec = Spec
  module Projection = Projection

  type queryDbOperations = QueryDb.operations<string, Spec.state>

  let comp = `StateViewSlice(${Spec.name})`
  let decoder = Reventless.DcbDecode.makeDecoder(
    Spec.consumedEventSchema,
    ~versions=Reventless.EventVersions.current,
  )

  // Each row the events change is logged, and handed to whoever listens.
  let onChange = ViewChange.reporter(~comp, ~view=Spec.name, ~stateToJson=state =>
    Reventless.Semantic.readingRecorded(() => state->Reventless.Util_Sury.toJson(Spec.stateSchema))
  )

  let eventsHandler = async (
    queryDbOps: queryDbOperations,
    rawEvents: array<ReventlessInfra.DcbEventLog.rawSequencedEvent>,
  ) => {
    // The keys this batch's sealed fields name, before anything decodes it.
    let datas = rawEvents->Array.map(raw => raw.data)
    if Reventless.Pii.needsPrepare(datas) {
      await Reventless.Pii.prepareOrThrow(datas)
    }
    let count = rawEvents->Array.length->Int.toString
    let idx = ref(0)
    let allActions = []
    let events = rawEvents->Array.filterMap(raw => {
      let decoded = decoder.decode(
        ~eventType=raw.eventType,
        ~data=raw.data->JSON.Decode.object->Option.getOr(Dict.make()),
        ~version=raw.meta.schemaVersion,
        ~source=Reventless.EventVersions.sourceOf(raw.meta.service),
      )
      switch decoded {
      | Some(event) =>
        idx := idx.contents + 1
        let id = raw.tags->Array.get(0)->Option.map(tag => tag.value)->Option.getOr("?")
        let actions =
          Projection.project({event, meta: raw.meta, recordedAt: raw.recordedAt})->Array.map(
            Reventless.Projection.mapActionId(
              _,
              ~to_=Spec.Id.toString,
              ~from=Spec.Id.makeFromString,
            ),
          )
        let actionsStr = LogFormat.actionNames(actions)
        let tag = raw.tags->Array.get(0)
        EffectLogger.logInfo(
          ~comp,
          ~ids=EffectLogger.idsOf(
            raw.meta,
            ~entityId=?tag->Option.map(t => t.value),
            ~entityType=?tag->Option.map(t => t.key),
          ),
          // With its event type: marked fields are withheld by variant.
          ~detail=Message.combineMessage(
            raw.eventType,
            raw.data->JSON.Decode.object->Option.getOr(Dict.make()),
          ),
          `handling event ${idx.contents->Int.toString}/${count}: ${LogFormat.bold(
              raw.eventType,
            )}(${id}) ${actionsStr}`,
        )->Effect.runSync
        // The event each action came from, kept for the change it makes: the
        // entity is the event's first tag.
        let sources = [
          ViewChange.sourceOf(
            ~meta=raw.meta,
            ~entityId=?raw.tags->Array.get(0)->Option.map(tag => tag.value),
            ~entityType=?raw.tags->Array.get(0)->Option.map(tag => tag.key),
            (),
          ),
        ]
        allActions->Array.pushMany(
          actions->Array.map(action => {
            FrameworkProjection.action: action->FrameworkProjection.rewriteAction(
              ~at=raw.meta.time,
              Spec.stateSchema,
            ),
            sources,
          }),
        )
        Some(event)
      | None => None
      }
    })
    let skipped = rawEvents->Array.length - events->Array.length
    if skipped > 0 {
      EffectLogger.logWarn(
        ~comp,
        `skipped=${skipped->Int.toString} events (decode mismatch)`,
      )->Effect.runSync
    }
    await FrameworkProjection.handleSourcedActions(
      ~comp,
      ~onChange,
      allActions,
      queryDbOps,
      Spec.subIdConfig,
    )
  }
}
