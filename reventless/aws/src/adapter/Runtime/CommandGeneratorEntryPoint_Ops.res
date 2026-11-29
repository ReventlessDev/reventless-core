// Typed cold-start core shared by the two command-path entry-point shells
// (AggregateEntryPoint.mjs, DcbCommandTopicEntryPoint.mjs).
//
// Both shells build their AppSync CommandGenerator handler by calling the
// compiled `CommandGenerator_Callback.makeGenerateCommand` positionally — a call
// their comments flagged as fragile: omitting the trailing `stripIdFromParams`
// shifts every argument left, sending the schema object through the `serviceName`
// slot and throwing "Cannot convert object to primitive value" at the first log
// line. This wrapper pins that correspondence: the arg order, the
// `commandComponentKind` variant, and an explicit (non-defaulted)
// `stripIdFromParams` are all compiler-checked against the framework signature,
// so a signature change is a build error rather than a silent runtime shift.
//
// The shell still calls this positionally from JS, but the wrapper's OWN call
// into the framework is typed — this file is the stable contract the shells pin
// to, far less likely to drift than the framework internal.

let makeCommandGenerator = (
  ~publishJsons,
  ~publishJsonsAndWait: option<_>,
  ~serviceName,
  ~commandSchema,
  ~componentKind: ReventlessCore.CommandGenerator_Callback.commandComponentKind,
  ~stripIdFromParams: bool,
  ~partitionTag: option<Reventless.DcbTag.derivedPartitionTag>=?,
): ReventlessCore.CommandGenerator.commandGenerator =>
  ReventlessCore.CommandGenerator_Callback.makeGenerateCommand(
    ~publishJsons,
    ~publishJsonsAndWait?,
    ~serviceName,
    ~commandSchema,
    ~componentKind,
    ~stripIdFromParams,
    ~partitionTag?,
  )

/** The key the command resolvers' response reads a refusal under; the same
    as `AppSync_Resolver_Functions.refusedResultKey`, kept here so a Lambda does
    not load the resolver code. */
let refusedResultKey = "__reventlessRefused"

/** What a shell answers AppSync with when a value type refused a field of the
    command: the message, `BAD_USER_INPUT`, the field and the rule, for the
    resolver to make the field error. A Lambda error carries only a message and
    a type, so the refusal is a result. `None` for any other failure, which
    the shell throws as before. */
let refusedResult = (e: exn): option<dict<JSON.t>> =>
  if ReventlessCore.Plugin_ResolverError.isCallerFault(e) {
    ReventlessCore.Plugin_ResolverError.refusedOf(e)->Option.map(({field, rule}) => {
      let message =
        e->JsExn.fromException->Option.flatMap(JsExn.message)->Option.getOr("invalid command")
      let refused = dict{
        "message": JSON.Encode.string(message),
        "type": JSON.Encode.string("BAD_USER_INPUT"),
        "field": JSON.Encode.string(field),
        "rule": JSON.Encode.string(rule),
      }
      Dict.fromArray([(refusedResultKey, JSON.Encode.object(refused))])
    })
  } else {
    None
  }
