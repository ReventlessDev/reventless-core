let componentType = ComponentType.CommandGenerator

/**
Resolver-supplied arguments for a command invocation.

The `id` field is the envelope id for the produced command message:
- For **Aggregates**, it is required — the resolver populates it from the
  GraphQL `id: ID!` argument injected into the mutation SDL.
- For **DCB StateChangeSlices**, it is optional. When the resolver does not
  supply one, `makeGenerateCommand` takes the envelope id from the command's
  value of the handling slice's partition key — the key `Dcb_Builder` derives
  for storage and the fence — so envelope id and slice partition key share one
  source of truth.
*/
type arguments = {id: string}
// `ip` is what a resolver written before the caller's address left the envelope
// still sends; nothing reads it, so it never reaches a message.
type meta = {ip?: array<string>, user: string, info: string}
// What the transport read off the request, for the fields `RequestOrigin` marks:
// `language` is the kit's `x-reventless-language` header, `acceptLanguage` the browser's.
type origin = {
  sourceAddress?: string,
  userAgent?: string,
  language?: string,
  acceptLanguage?: string,
}
type payload = {
  command: string,
  arguments: arguments,
  meta: meta,
  identity: Reventless.Identity.t,
  origin?: origin,
}
external asPayload: 'a => payload = "%identity"
type event = {meta?: meta}
external asEvent: 'a => event = "%identity"

let metaInfo = event => (event->asEvent).meta->Option.map(({info}) => info)

type commandGenerator = payload => Effect.t<CommandTopic.commandOutcome, unit, unit>
type effectEventHandler<'context> = Runtime.effectInvocationHandler<
  payload,
  'context,
  CommandTopic.commandOutcome,
  unit,
>

type publishJsons = CommandTopic.publishJsons

type t
type outputs = ReventlessInfra.CommandGenerator.outputs
type component = Component.t<t, outputs, unit>

module type T = {
  type api
  type runtimeParts
  let connect: (
    ~api: api,
    ~resources: array<ReventlessInfra.Adapter.resource>,
    ~runtime: Runtime.environment<runtimeParts>,
    component,
  ) => unit

  let makeHandler: (
    ~publishJsons: publishJsons,
    ~publishJsonsAndWait: option<CommandTopic.publishJsonsAndWait>,
  ) => Pulumi.Output.t<effectEventHandler<'context>>

  let make: (~name: string, ~opts: Pulumi.ComponentResource.options=?) => component
}
