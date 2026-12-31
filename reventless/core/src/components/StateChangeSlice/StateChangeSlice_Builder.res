let log = Logger.fromEnv()

module Make = (
  Spec: Reventless.StateChangeSlice.Spec,
  Decision: Reventless.StateChangeSlice.Decision with module Spec := Spec,
): StateChangeSlice.T => {
  module Spec = Spec
  module Decision = Decision
  let isAsync = false
  type component = StateChangeSlice.component
  module Callback = StateChangeSlice_Callback.Make(Spec, Decision)

  let makeJsonHandler = (
    ~tagKeysByEventType,
    ~crossPartitionTagKeys,
    ~crossPartitionPairs,
    ~partitionTag,
    dcbEventLogOps: DcbEventLog.operations,
  ) => {
    let handler: CommandTopic.jsonCommandsHandler = stream => {
      // Commands that do not fit this code, refused beside the ones it handles.
      let refused = []
      let decodedStream =
        stream
        ->Stream.mapEffect(({ReventlessInfra.CommandTopic.reference: reference, command: json}) =>
          Effect.sync(() =>
            switch json->Message.decodeCommand'(Reventless.Id.String.schema, Spec.commandSchema) {
            | command' => Some({ReventlessInfra.CommandTopic.reference, command: command'})
            | exception Message.UnfitCommand({commandType, reason, byRule}) =>
              let detail = Message.unfitMessage(~commandType, ~reason)
              log.error(~comp=`StateChangeSlice(${Spec.name})`, `refused: ${detail}`)
              refused->Array.push(
                CommandTopic_Helpers.refuseUnfit(
                  ~component=Spec.name,
                  json,
                  ~reference,
                  ~detail,
                  ~byRule,
                ),
              )
              None
            | exception err =>
              let commandStr = json->LogFormat.jsonForLog
              log.error(
                ~comp=`StateChangeSlice(${Spec.name})`,
                ~data=err->JSON.stringifyAny->Option.getOr("")->JSON.Encode.string,
                `Couldn't decode command ${commandStr}`,
              )
              None
            }
          )
        )
        ->Stream.flatMap(opt =>
          switch opt {
          | Some(v) => Stream.fromIterable([v])
          | None => Stream.empty
          }
        )
      Callback.handleCommands(
        ~tagKeysByEventType,
        ~crossPartitionTagKeys,
        ~crossPartitionPairs,
        ~partitionTag?,
        dcbEventLogOps,
        decodedStream,
      )->Effect.map(results => results->Array.concat(refused))
    }
    handler
  }

  let construct = (
    ~dcbEventLog: DcbEventLog.component,
    ~publishJsons: Pulumi.Output.t<CommandTopic.publishJsons>,
    ~tagKeysByEventType,
    ~crossPartitionTagKeys,
    ~crossPartitionPairs,
    ~partitionTag,
    self,
    _name,
  ) => {
    let commandSchema: S.t<unknown> = Spec.commandSchema->S.castToUnknown
    let commandTypeNames = CommandTopic.extractTypeNamesFromSchema(commandSchema)

    let _ =
      dcbEventLog
      ->Component.operations
      ->Pulumi.Output.apply(dcbEventLogOps => {
        let jsonHandler = makeJsonHandler(
          ~tagKeysByEventType,
          ~crossPartitionTagKeys,
          ~crossPartitionPairs,
          ~partitionTag,
          dcbEventLogOps,
        )
        CommandTopic.registerHandler(
          ~schema=commandSchema,
          ~handler=jsonHandler,
          ~typeNames=commandTypeNames,
        )
      })

    self->Component.setOperations(
      publishJsons->Pulumi.Output.apply(publishJsons => {
        let ops: StateChangeSlice.operations = {publishJsons: publishJsons}
        ops
      }),
    )
    let outputs: StateChangeSlice.outputs = {
      resources: (dcbEventLog->Component.outputs).resources,
    }
    self->Component.setOutputs(outputs)
  }

  // A StateChangeSlice registers its handler on the plugin's shared DCB command
  // topic Lambda, so it has no per-slice runtime environment. The per-component
  // hint is folded into that shared Lambda's size in the plugin/DCB runtime
  // builder (keyed by `Spec.name` from `componentRuntime`), not here — so the
  // slice builder accepts the hint for composition-surface parity and discards it.
  let make = (
    ~dcbEventLog,
    ~publishJsons,
    ~tagKeysByEventType=Dict.make(),
    ~crossPartitionTagKeys=[],
    ~crossPartitionPairs=[],
    ~partitionTag=?,
    ~runtime as _=?,
    ~opts=?,
  ): StateChangeSlice.component =>
    Component.make(
      ~componentType=StateChangeSlice.componentType->ComponentType.toString,
      ~name=Spec.name,
      ~construct=construct(
        ~dcbEventLog,
        ~publishJsons,
        ~tagKeysByEventType,
        ~crossPartitionTagKeys,
        ~crossPartitionPairs,
        ~partitionTag,
        ...
      ),
      ~opts,
    )
}
