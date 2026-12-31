// Decodes raw stored events against a consumed event schema.
// Supports the full spectrum of consumed events:
//   - Payload-less variants (match by TAG only, bypass sury)
//   - Partial projections (sury parse with field subset)
//   - Full shape (sury parse as-is)

// Build a lookup of TAG name -> variant kind (payloadLess or withFields)
// from a consumed event schema. Cached per schema for performance.

type variantKind =
  | PayloadLess
  | WithFields

let buildVariantLookup = (schema: S.t<unknown>): dict<variantKind> => {
  let lookup = Dict.make()
  switch schema {
  | AnyOf({anyOf}) =>
    anyOf->Array.forEach(variantSchema =>
      switch variantSchema {
      | Object({properties}) =>
        switch DcbTag.variantTagName(properties) {
        | Some(name) =>
          let kind = if properties->Dict.keysToArray->Array.length == 0 {
            PayloadLess
          } else {
            WithFields
          }
          lookup->Dict.set(name, kind)
        | None => ()
        }
      | String({const: ?Some(name)}) =>
        // sury represents payload-less variants in some cases as bare String({const})
        lookup->Dict.set(name, PayloadLess)
      | _ => ()
      }
    )
  | Object({properties}) =>
    // Single-variant schema with fields
    switch DcbTag.variantTagName(properties) {
    | Some(name) => lookup->Dict.set(name, WithFields)
    | None => ()
    }
  | String({const: ?Some(name)}) =>
    // Single payload-less variant — sury compiles `type t = Foo` to String({const: "Foo"})
    lookup->Dict.set(name, PayloadLess)
  | _ => ()
  }
  lookup
}

type decoder<'event> = {
  lookup: dict<variantKind>,
  schema: S.t<'event>,
  constructors: dict<'event>,
}

external unsafeCast: 'a => 'b = "%identity"

// Build a map of TAG name -> constructed payload-less variant value
// by encoding each payload-less variant through sury and storing the result.
// This is done once per schema, not per event.
let buildPayloadLessConstructors = (schema: S.t<'event>, lookup: dict<variantKind>): dict<
  'event,
> => {
  let constructors = Dict.make()
  // For payload-less variants, we need to figure out what ReScript value
  // corresponds to each TAG name. sury's schema for a union with payload-less
  // variants encodes them as bare strings. So `| ItemCreated` serializes to
  // JSON string "ItemCreated". We can use Util_Sury.fromJson with the string.
  lookup
  ->Dict.toArray
  ->Array.forEach(((tagName, kind)) =>
    switch kind {
    | PayloadLess =>
      try {
        let value = JSON.String(tagName)->Util_Sury.fromJson(schema)
        constructors->Dict.set(tagName, value)
      } catch {
      | _ => ()
      }
    | WithFields => ()
    }
  )
  constructors
}

type makeDecoderResult<'event> = {
  /** A view's read: `None` for a type it does not consume, and for one it cannot
      read, with a warning, so one event does not block a projection. An event newer
      than the code raises `Message.NewerEvent`: no part skips it. */
  decode: (
    ~eventType: string,
    ~data: dict<JSON.t>,
    ~version: option<int>,
    ~source: EventVersions.source,
  ) => option<'event>,
  /** A decision's read: `None` for a type it does not consume; a consumed event that
      does not fit raises `Message.UnreadableEvent`, one newer than the code
      `Message.NewerEvent`. */
  read: (
    ~eventType: string,
    ~data: dict<JSON.t>,
    ~version: option<int>,
    ~source: EventVersions.source,
  ) => option<'event>,
  eventTypes: array<string>,
}

/** A decoder for a consumed event schema. Stored events of an old version are brought
    to the current shape through `versions` (`EventVersions`) before they are read; the
    stored version is given on every read, from the event's `meta.schemaVersion`. */
let makeDecoder = (schema: S.t<'event>, ~versions: unit => EventVersions.table): makeDecoderResult<
  'event,
> => {
  let unknownSchema: S.t<unknown> = unsafeCast(schema)
  let lookup = buildVariantLookup(unknownSchema)
  let constructors = buildPayloadLessConstructors(schema, lookup)
  let eventTypes = lookup->Dict.keysToArray

  let read = (~eventType: string, ~data: dict<JSON.t>, ~version, ~source): option<'event> =>
    switch lookup->Dict.get(eventType) {
    | None => None
    | Some(PayloadLess) =>
      // Only its existence is read; a newer one still stops the read.
      switch versions()->EventVersions.oldVersion(~source, ~eventType, ~version) {
      | Error(Newer({version, current})) => throw(Message.NewerEvent({eventType, version, current}))
      | _ => constructors->Dict.get(eventType)
      }
    | Some(WithFields) =>
      // Opened before the parse and outside its `catch`, by the stored version's
      // schema: a sealed field whose key is not at hand must fail the read, never be
      // dropped as drift.
      let stored = versions()->EventVersions.schemaOf(~source, ~eventType, ~version, schema)
      let data = switch Pii.openDataNow(stored, ~eventType, data) {
      | Ok(opened) => opened
      | Error(e) => JsError.throwWithMessage(`cannot open ${eventType}: ${Pii.errorMessage(e)}`)
      }
      // Reconstruct the variant JSON for sury parsing: with TAG, or the bare name where
      // the stored version had no details.
      let stored = if (
        data->Dict.keysToArray->Array.length == 0 &&
          !DcbTag.isVariantPayloadBearing(stored, eventType)
      ) {
        JSON.String(eventType)
      } else {
        let jsonDict = data->Dict.copy
        jsonDict->Dict.set("TAG", JSON.String(eventType))
        JSON.Object(jsonDict)
      }
      let current = stored->Message.upcastEvent(~versions, ~source, ~version)
      // A recorded event: its shape is checked, not a value type's rule.
      switch Semantic.readingRecorded(() => current->Util_Sury.fromJson(schema)) {
      | event => Some(event)
      | exception exn => throw(exn->Message.unreadable(~eventType))
      }
    }

  let decode = (~eventType: string, ~data: dict<JSON.t>, ~version, ~source): option<'event> =>
    switch read(~eventType, ~data, ~version, ~source) {
    | event => event
    | exception Message.UnreadableEvent({reason}) =>
      Console.warn(`DcbDecode: skipped ${Message.unreadableMessage(~eventType, ~reason)}`)
      None
    }

  {decode, read, eventTypes}
}
