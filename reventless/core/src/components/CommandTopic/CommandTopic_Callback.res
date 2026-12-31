module type Ops = {
  module Spec: ReventlessInfra.CommandTopic.T
  let commandsHandler: CommandTopic.commandsHandler<Message.command'<Spec.Id.t, Spec.command>>
}

module type T = {
  let handleJsonCommands: CommandTopic.jsonCommandsHandler
}

module Make = (Spec: ReventlessInfra.CommandTopic.T, Ops: Ops with module Spec = Spec): T => {
  let comp = `CommandTopic(${Spec.name})`

  let handleJsonCommands: CommandTopic.jsonCommandsHandler = stream => {
    // Commands that do not fit this code, refused beside the ones it handles.
    let refused = []
    stream
    ->Stream.mapEffect(({ReventlessInfra.CommandTopic.reference: reference, command: json}) =>
      Effect.sync(() =>
        switch json->Message.decodeCommand'(Spec.Id.schema, Spec.commandSchema) {
        | command' => Some({ReventlessInfra.CommandTopic.reference, command: command'})
        | exception Message.UnfitCommand({commandType, reason, byRule}) =>
          let detail = Message.unfitMessage(~commandType, ~reason)
          EffectLogger.logError(~comp, `refused: ${detail}`)->Effect.runSync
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
          // The command as it may be logged: a command that failed to decode is
          // exactly one whose fields the schema could not vouch for.
          let commandStr = json->Reventless.LogRedaction.redactJson->JSON.stringify
          let errMsg = err->Reventless.Util_Sury.exnMessage
          EffectLogger.logError(~comp, `decode failed: ${commandStr} err=${errMsg}`)->Effect.runSync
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
    ->Ops.commandsHandler
    ->Effect.map(results => results->Array.concat(refused))
  }
}
