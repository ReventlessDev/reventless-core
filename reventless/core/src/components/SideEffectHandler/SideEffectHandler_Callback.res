module type Spec = {
  let sideEffects: array<module(Reventless.SideEffect.T)>
  let queryEngine: Reventless.QueryEngine.operations
}

module type T = {
  let handleJsonEvents: EventCollector.jsonEventsHandler
}

module Make = (Spec: Spec): T => {
  // Pair each registered SideEffect with the variant TAGs declared by its
  // Source.eventSchema. Used to pre-filter incoming envelopes — sibling
  // variants on the same source that the SideEffect does not declare are
  // silently skipped instead of producing decode-failure noise.
  let sideEffectsWithTags =
    Spec.sideEffects->Array.map((module(SideEffect: Reventless.SideEffect.T)) => (
      module(SideEffect: Reventless.SideEffect.T),
      Reventless.DcbTag.extractAllVariantNames(SideEffect.Source.eventSchema),
    ))

  // Matches an incoming event JSON to a registered SideEffect module by comparing
  // the event's meta.service against each SideEffect.Source.name.
  let findSideEffect = (sideEffectsWithTags, eventJson') =>
    eventJson'
    ->JSON.Decode.object
    ->Option.flatMap(eventObj' => {
      let metaJson = eventObj'->Dict.get("meta")
      switch metaJson->Option.map(meta => meta->Reventless.Util_Sury.fromJson(Message.metaSchema)) {
      | Some(eventMeta) =>
        let entry =
          sideEffectsWithTags->Array.find(((module(SideEffect: Reventless.SideEffect.T), _)) =>
            SideEffect.Source.name == eventMeta.service
          )
        switch entry {
        | None => None
        | Some((sideEffect, acceptedTags)) =>
          // Pre-filter by TAG: skip silently when the variant is not declared.
          let tag =
            eventObj'
            ->Dict.get("event")
            ->Option.map(Message.variantNameOfJson)
            ->Option.getOr("unknown")
          if !(acceptedTags->Array.includes(tag)) {
            None
          } else {
            Some((eventObj', eventMeta, sideEffect))
          }
        }
      | exception err =>
        let errMsg =
          err->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("unknown")
        EffectLogger.logError(
          ~comp="SideEffects",
          `map: Couldn't decode meta: ${errMsg}`,
        )->Effect.runSync
        None
      | _ =>
        EffectLogger.logError(~comp="SideEffects", "map: Invalid JSON object")->Effect.runSync
        None
      }
    })

  // EventCollector handler — for each event, finds the matching SideEffect module,
  // decodes the event id+payload, and calls SideEffect.execute.
  // Decode and execution errors are logged and swallowed (side effects are fire-and-forget),
  // except an event newer than the code, which fails the delivery.
  let handleJsonEvents: EventCollector.jsonEventsHandler = stream =>
    stream
    ->Stream.mapEffect(eventJson' =>
      switch sideEffectsWithTags->findSideEffect(eventJson') {
      | Some((eventObj, eventMeta, sideEffect)) =>
        module SideEffect = unpack(sideEffect)
        let sourceName = SideEffect.Source.name
        EffectLogger.logInfo(
          ~comp="SideEffectHandler",
          ~ids=EffectLogger.idsOf(eventMeta),
          `eventsHandler: handling event from source ${sourceName}: ${LogFormat.event'JsonToLogMessage(
              eventJson',
            )}`,
        )->Effect.zipRight(
          Effect.sync(() =>
            try {
              let idDecoded =
                eventObj
                ->Dict.get("id")
                ->Option.map(id => id->Message.decode(SideEffect.Source.Id.schema))
              let eventDecoded =
                eventObj
                ->Dict.get("event")
                ->Option.map(
                  json =>
                    json->Message.decodeEvent(
                      SideEffect.Source.eventSchema,
                      ~versions=Reventless.EventVersions.current,
                      ~source=Reventless.EventVersions.sourceOf(SideEffect.Source.name),
                      ~version=JSON.Object(eventObj)->Message.envelopeVersion,
                    ),
                )
              Ok((idDecoded, eventDecoded))
            } catch {
            // Written by newer code: the delivery fails and is tried again once that
            // code is here, rather than the event being dropped.
            | Message.NewerEvent(_) as newer => throw(newer)
            | err =>
              Error(
                `SideEffectHandler.eventHandler: Couldn't decode event: ${eventJson'->LogFormat.jsonForLog} ${err->Message.describeExn}`,
              )
            }
          )->Effect.flatMap(decoded =>
            switch decoded {
            | Error(errMsg) => EffectLogger.logError(~comp="SideEffectHandler", errMsg)
            | Ok((Some(eventId), Some(event))) =>
              Effect.tryPromise(
                ~catch=err => {
                  let errMsg = Util.Error.messageFromUnknown(err, "unknown")
                  `SideEffect: Error while processing: ${errMsg}`
                },
                () => SideEffect.execute(eventId, eventMeta, event, Spec.queryEngine),
              )->Effect.catchAll(errMsg => EffectLogger.logError(~comp="SideEffectHandler", errMsg))
            | _ =>
              EffectLogger.logError(
                ~comp="SideEffectHandler",
                ~ids=EffectLogger.idsOf(eventMeta),
                `eventHandler: Invalid event ${eventJson'->LogFormat.jsonForLog}`,
              )
            }
          ),
        )
      | None => Effect.succeed()
      }
    )
    ->Stream.runDrain
}
