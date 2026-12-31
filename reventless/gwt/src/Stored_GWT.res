// A stored event of an old version, as raw JSON, read as the runtime reads it: through
// the versions the plugin's `Plugin.res` registered, into the current type. A scenario
// gives it where it gives events, so an app tests its upcasts where they run.

/** `json` (the event as it was stored, `{"TAG": …}`) at `version`, in the current type of
    `schema`. Fails the scenario as the runtime would: an event newer than the code, or
    one its versions file does not describe, throws. */
let event = (
  schema: S.t<'event>,
  ~source: Reventless.EventVersions.source,
  ~version: int,
  json: string,
): 'event =>
  json
  ->JSON.parseOrThrow
  ->Reventless.Message.decodeEvent(
    schema,
    ~versions=Reventless.EventVersions.current,
    ~source,
    ~version=Some(version),
  )
