/** Identifies the service that produced or is addressed by a message. */
@schema
type service = string

/**
The issuing caller, classified for `@owner` enforcement (`OwnerScope.toClaim`).

Written only by the command generator, from the authenticated identity, so a
handler can tell an owner from an operator without seeing the caller's groups.
Absent on every command that did not come through the generator — an
automation's follow-up, an internal dispatch — which a handler reads as the
platform acting for itself.
*/
module CallerClaim = {
  @schema
  type t =
    | Owned({userId: string})
    | Exempt
    | Unidentified
}

/**
Envelope metadata attached to every event and command.

Every message that flows through Reventless carries this metadata so that
audit trails, correlation, distributed tracing, and routing are available
without inspecting the domain payload.

Shared by both `event'<>` and `command'<>` envelopes — fields are kept
generic so they apply equally to commands and events.

@example
```rescript
let meta: Message.meta = {
  service: "CatalogService",
  time: "2024-01-01T00:00:00Z",
  msgId: "msg-abc",
  correlationId: "cmd-xyz",
  user: "alice",
}
```
*/
@schema
type meta = {
  /** Name of the service that created or is addressed by this message. */
  service: service,
  /** ISO-8601 timestamp of when the message was created (producer time). */
  time: string,
  /** Read only: the caller's IP address, which messages written before it left the
      envelope carry. Nothing writes it any more, because an address is personal data
      and an event log cannot forget it. */
  ip?: string,
  /** Identity of the actor who initiated the action. Absent for system-initiated messages. */
  user?: string,
  /** Unique identifier for this message. */
  msgId: string,
  /** Identifier of the root message of the correlation chain. Always present;
      defaults to `msgId` when this is the root. */
  correlationId: string,
  /** Identifier of the *direct* parent message that caused this one. Absent at the chain root. */
  causationId?: string,
  /** W3C Trace Context `traceparent` header value (opaque pass-through).
      Intentionally all-lowercase: matches the HTTP header name, OpenTelemetry SDKs,
      and the CloudEvents distributed-tracing extension. */
  traceparent?: string,
  /** Events only: the version of this event's details, from 1 up; absent means 1.
      Set on the event it describes and never inherited. A command has no version. */
  schemaVersion?: int,
  /** Extensible header bag for cross-cutting context (tenantId, feature flags, etc.).
      Absent when empty — consumers normalise with `->Option.getOr(Dict.make())`. */
  headers?: dict<string>,
  /** Reserved: the class of data the payload holds (personal data, say), for a
      reader that must route or retain it by class without decoding it. Declared
      now so its name is fixed before any message is stored; nothing writes it yet. */
  dataClass?: string,
  /** Reserved: a reference to the key material the payload's sealed fields were
      written under. Declared now for the same reason; nothing writes it yet. */
  keyRef?: string,
  /** Commands only: the caller as the generator classified it. Deliberately not
      inherited by `deriveMeta`, so an event or a follow-up command never carries
      the claim of the command that caused it. */
  callerClaim?: CallerClaim.t,
}

/**
Context passed into command handlers, carrying the aggregate ID and envelope metadata.

Passed as the second argument to `Decision.T.create` and `Decision.T.execute`
so business logic can read the caller identity or propagate correlation IDs.
*/
@schema
type context = {
  id: string,
  meta: meta,
}

/**
A domain event envelope pairing an aggregate ID with the event payload and metadata.

The generic parameters `'id` and `'event` are fixed by each aggregate's `Spec`:
- `'id` comes from `Spec.Id.t`
- `'event` comes from `Spec.event`

@example
```rescript
let ev: Message.event'<string, Category.event> = {
  id: "cat-1",
  meta,
  event: CategoryAdded({categoryId: "cat-1", name: "Electronics"}),
}
```
*/
type event'<'id, 'event> = {
  id: 'id,
  meta: meta,
  event: 'event,
}

/**
Records who changed a resource's status and when.
Useful in audit-trail projections (e.g. "approved by bob at 2024-01-15").
*/
@schema
type statusChange = {
  at: string,
  by: string,
}

/**
A command envelope pairing an aggregate ID with the command payload and metadata.

@example
```rescript
let cmd: Message.command'<string, Category.command> = {
  id: "cat-1",
  meta,
  command: AddCategory({categoryId: "cat-1", name: "Electronics"}),
}
```
*/
type command'<'id, 'command> = {
  id: 'id,
  meta: meta,
  command: 'command,
}

/**
A serialized command envelope used when routing commands across service boundaries.

`commandJson` holds the raw JSON payload encoded by sury. The optional `delay`
field specifies a delivery delay in seconds (used by the scheduler).

@example
```rescript
let queued: Message.commandJson = {
  id: "cat-1",
  meta,
  commandJson: json,
  delay: Some(5),
}
```
*/
@schema
type commandJson = {
  id: string,
  meta: meta,
  commandJson: JSON.t,
  delay?: int,
}

// ── Schema-migration-on-read ──────────────────────────────────────────────────
// Nested `@schema` types (notably `pluginDefinition`/`pluginStructure`) gain fields
// over time — `kind`, `chapter`, `events`, `extensionPoints`, `apiExposed`, … A field
// that is not optional is *present-required on decode*, so ONE message persisted before
// it was added SuryError-bricks decode. For an aggregate that rehydrates from its own
// event log (the Plugin lifecycle aggregate), that single event then freezes EVERY later
// heartbeat/redetect/connect on that instance — a silent lifecycle freeze with no error
// surfaced near the operator.
//
// We heal on read. Strict decode stays the fast path (unchanged for every current
// message); only when it throws do we schema-guide the raw JSON and retry once. The fill
// walks the target sury schema and inserts, for any absent field, the value that field's
// schema expects: `null` for a `T | null` union (→ `None`), nothing at all for an
// `option` (a union admitting `undefined` — also `None`), `[]` for a missing array, the
// first variant of a mandatory enum (`kind` → `Domain`), a filled `{}` for a missing
// nested object, and a zero value for a missing scalar. The `undefined` arm mirrors the
// `null` one and must precede the enum/object guesses below it: an absent `option<enum>`
// would otherwise heal to that enum's first variant and an absent `option<record>` to a
// filled `{}`, turning `None` into a `Some` of an invented value. It descends only into values
// actually present, matches tagged-union members by their `TAG` const, is purely additive
// (clones via a JSON round-trip; never re-encodes through the schema), is idempotent on
// valid data, and falls back to the ORIGINAL error when the fill doesn't resolve the
// failure — so genuine corruption still surfaces.
// See docs/plans/done/platform-infrastructure-in-plugin-list.md (durable fix option 2).
//
// The scalar arm is the odd one out and is deliberately noisy. Every other fill is
// *derived* — the schema states what an absent value means, and the fill supplies exactly
// that. A scalar has no such statement, so `""` / `0` / `false` is a value this code
// invented: right for a descriptive field added later, wrong for a field that carries
// meaning. It also widens what can be masked, since a genuinely truncated payload now
// decodes where it used to throw. Every scalar fill is therefore reported to the caller
// and logged, so healing stays findable instead of becoming the silent default. Without
// it, a required-scalar addition freezes an aggregate outright — see
// docs/analysis/plugin-definition-schema-evolution-wedge.md.
//
// `bigint` is excluded on purpose: it has no JSON representation, so any value invented
// here would fail the retry anyway and mask the real error path.
//
// `scalarFills` is an out-parameter: the walker pushes `path := value` for each scalar it
// invented.
let fillMissingDefaults: (
  S.t<'a>,
  JSON.t,
  array<string>,
) => JSON.t = %raw(`function(schema, json, scalarFills){
  function isSchema(x){ return x && typeof x === "object" && typeof x.type === "string"; }
  function firstConst(anyOf){ var m=(anyOf||[]).find(function(s){return s.const!==undefined;}); return m ? m.const : undefined; }
  // Which object-typed member of an anyOf a plain (untagged) object value belongs to.
  // Scored by how many of the value's own keys the member declares, so an untagged
  // either-or codec resolves by shape: an offload field is a sentinel-keyed reference
  // object OR the inline value, and healing an inline payload against the reference
  // member would invent a reference with an empty key that then decodes cleanly —
  // corruption, not an error. Ties keep the earliest member, which is the declared
  // preference order; a value sharing no key with any member is a tie at zero and
  // picks the first, the same guess this made before scoring existed.
  function bestObjectMember(members, value){
    var keys=Object.keys(value), best, bestScore=-1;
    for(var i=0;i<members.length;i++){
      var s=members[i];
      if(s.type!=="object") continue;
      var props=s.properties||{}, score=0;
      for(var k=0;k<keys.length;k++){ if(Object.prototype.hasOwnProperty.call(props,keys[k])) score++; }
      if(score>bestScore){ bestScore=score; best=s; }
    }
    return best;
  }
  function scalarDefault(schema){
    if(schema.const!==undefined) return schema.const;
    switch(schema.type){
      case "string": return "";
      case "number": return 0;
      case "boolean": return false;
      default: return undefined;
    }
  }
  function fill(schema, value, path){
    if(!isSchema(schema)) return value;
    switch(schema.type){
      case "object": {
        if(value===undefined){ value={}; }
        else if(value===null || typeof value!=="object" || Array.isArray(value)) return value;
        var props=schema.properties||{};
        var names=Object.keys(props);
        for(var i=0;i<names.length;i++){ var n=names[i]; value[n]=fill(props[n], value[n], path+"."+n); }
        return value;
      }
      case "array": {
        if(Array.isArray(value)){ var el=schema.additionalItems; return isSchema(el) ? value.map(function(v,ix){return fill(el,v,path+"["+ix+"]");}) : value; }
        if(value===undefined) return [];
        return value;
      }
      case "anyOf": {
        var has=schema.has||{};
        if(value===undefined){
          if(has.null) return null;
          if(has.undefined) return undefined;
          var c=firstConst(schema.anyOf); if(c!==undefined) return c;
          var obj=(schema.anyOf||[]).find(function(s){return s.type==="object";}); if(obj) return fill(obj,{},path);
          return undefined;
        }
        if(value===null) return null;
        var members=schema.anyOf||[];
        if(Array.isArray(value)){ var a=members.find(function(s){return s.type==="array";}); return a ? fill(a,value,path) : value; }
        if(typeof value==="object"){
          var m=members.find(function(s){return s.type==="object" && s.properties && s.properties.TAG && s.properties.TAG.const===value.TAG;});
          if(!m) m=bestObjectMember(members, value);
          return m ? fill(m,value,path) : value;
        }
        return value;
      }
      default: {
        if(value!==undefined) return value;
        var d=scalarDefault(schema);
        if(d===undefined) return value;
        scalarFills.push(path + " := " + JSON.stringify(d));
        return d;
      }
    }
  }
  // Clone via JSON round-trip (json is already pure JSON) so the caller's value is never mutated.
  return fill(schema, JSON.parse(JSON.stringify(json)), "");
}`)

// Strict parse with a single schema-migration-on-read retry (see fillMissingDefaults).
let parseJsonTolerant = (json, schema) =>
  switch json->Util_Sury.fromJson(schema) {
  | value => value
  | exception firstErr =>
    let scalarFills = []
    switch fillMissingDefaults(schema, json, scalarFills)->Util_Sury.fromJson(schema) {
    | value =>
      // Only the invented values are worth a line. A heal that used nothing but
      // schema-derived defaults is the mechanism working as designed.
      if scalarFills->Array.length > 0 {
        Console.warn(
          `[reventless] decoded a stored message by inventing ${scalarFills
            ->Array.length
            ->Int.toString} missing scalar field(s): ${scalarFills->Array.join(
              ", ",
            )}. A required scalar was added to a persisted type after this message was ` ++ `written; the value above is fabricated, not recovered. Prefer an optional field.`,
        )
      }
      value
    | exception _ => throw(firstErr)
    }
  }

/**
Decode a JSON value into `'a` using a sury schema.

Strict decode is the fast path; on failure it applies a single schema-migration-on-read
retry (see `fillMissingDefaults`) so a message persisted before a nested `@schema` field
existed still decodes instead of bricking. Re-throws the original error if the fill does
not resolve the failure.

@example
```rescript
let event = json->Message.decode(Category.eventSchema)
```
*/
let decode = (json, schema: S.t<'a>) => json->parseJsonTolerant(schema)

/** A recorded event whose details do not fit the type that reads them. Names the
    event type and what did not fit, never a value. */
exception UnreadableEvent({
  eventType: string,
  reason: string,
})

/** A recorded event stamped with a version newer than this code: newer code wrote it.
    No part skips it; the delivery is tried again, and the newer code reads it. */
exception NewerEvent({
  eventType: string,
  version: int,
  current: int,
})

/** The message of an `UnreadableEvent`, for a log line or a refusal. */
let unreadableMessage = (~eventType, ~reason) => `cannot read a stored ${eventType}: ${reason}`

/** Extract the variant constructor name from a sury-encoded variant JSON. */
let variantNameOfJson = json =>
  switch json {
  | JSON.String(str) => str
  | Object(dict) =>
    switch dict->Dict.get("TAG") {
    | Some(String(tag)) => tag
    | _ => "unknown"
    }
  | _ => "unknown"
  }

// The framework's own records, whose types gain fields while their logs live on (the
// plugin registry's), are healed on read. An app's event details are not: a value the
// event does not hold is never invented for it.
let healedSchemas: WeakSet.t<S.t<unknown>> = WeakSet.make()

/** Heal the recorded events of this schema on read (`fillMissingDefaults`). For the
    framework's own records only. */
let healOnRead = (schema: S.t<'a>) => {
  let _ = healedSchemas->WeakSet.add(schema->S.castToUnknown)
}

let healsOnRead = (schema: S.t<'a>) => healedSchemas->WeakSet.has(schema->S.castToUnknown)

let unreadable = (exn, ~eventType) => UnreadableEvent({
  eventType,
  reason: exn->Util_Sury.exnMessage,
})

/** `decode` for a recorded event: its shape is checked, but no value type's
    rule (`Semantic.readingRecorded`), so a rule tightened after the event was
    written still reads it. Strict unless the schema heals on read: a stored event
    that does not fit raises `UnreadableEvent`. */
let decodeEventDetails = (json, schema: S.t<'a>) =>
  Semantic.readingRecorded(() =>
    if healsOnRead(schema) {
      json->parseJsonTolerant(schema)
    } else {
      switch json->Util_Sury.fromJson(schema) {
      | value => value
      | exception exn => throw(exn->unreadable(~eventType=json->variantNameOfJson))
      }
    }
  )

/** An envelope parsed with `envelopeSchema`, its own missing fields healed as
    `parseJsonTolerant` heals them and its payload, under the key `payload`, not:
    raises the parse error when the payload does not fit. */
let parseHealedEnvelope = (json, envelopeSchema: S.t<'a>, ~payload: string): 'a =>
  switch json->Util_Sury.fromJson(envelopeSchema) {
  | value => value
  | exception firstErr =>
    // An envelope without its payload is refused, never given an invented one.
    switch (
      fillMissingDefaults(envelopeSchema, json, []),
      json->JSON.Decode.object->Option.flatMap(obj => obj->Dict.get(payload)),
    ) {
    | (Object(obj), Some(inner)) =>
      obj->Dict.set(payload, inner)
      JSON.Object(obj)->Util_Sury.fromJson(envelopeSchema)
    | _ => throw(firstErr)
    }
  }

/** The variant name of an envelope's payload, `"unknown"` where it has none. */
let payloadName = (json, ~payload) =>
  json
  ->JSON.Decode.object
  ->Option.flatMap(obj => obj->Dict.get(payload))
  ->Option.mapOr("unknown", variantNameOfJson)

/** An event envelope (`{id, meta, event}`) parsed with `envelopeSchema`: the envelope
    healed, the event's details only where `eventSchema` heals on read. Otherwise
    details that do not fit raise `UnreadableEvent`. */
let parseRecordedEnvelope = (json, envelopeSchema: S.t<'a>, eventSchema: S.t<'e>): 'a =>
  if healsOnRead(eventSchema) {
    json->parseJsonTolerant(envelopeSchema)
  } else {
    switch json->parseHealedEnvelope(envelopeSchema, ~payload="event") {
    | value => value
    | exception exn => throw(exn->unreadable(~eventType=json->payloadName(~payload="event")))
    }
  }

/** A recorded event (its variant JSON) in the current shape, through its type's old
    versions: an event at the current version is returned as it is. A version newer
    than the code raises `NewerEvent`; one without an upcast, or one the upcast does
    not take, raises `UnreadableEvent`. */
let upcastEvent = (
  json: JSON.t,
  ~versions: unit => EventVersions.table,
  ~source: EventVersions.source,
  ~version: option<int>,
): JSON.t => {
  let eventType = json->variantNameOfJson
  switch versions()->EventVersions.read(~source, ~eventType, ~version, json) {
  | Ok(current) => current
  | Error(Newer({eventType, version, current})) => throw(NewerEvent({eventType, version, current}))
  | Error(e) => throw(UnreadableEvent({eventType, reason: e->EventVersions.errorMessage}))
  }
}

/** A stored event's details (its variant JSON), through its old versions
    (`upcastEvent`), as `decodeEventDetails` reads them. */
let decodeEvent = (
  json,
  schema: S.t<'a>,
  ~versions: unit => EventVersions.table,
  ~source: EventVersions.source,
  ~version: option<int>,
) => json->upcastEvent(~versions, ~source, ~version)->decodeEventDetails(schema)

/**
Encode a value to JSON using a sury schema.

@example
```rescript
let json = event->Message.encode(Category.eventSchema)
```
*/
let encode = (value, schema: S.t<'a>) => value->Util_Sury.toJson(schema)

/** Raised by adapters when an incoming event JSON cannot be matched to a known event variant. */
exception InvalidEvent(JSON.t)

let toEventSchema' = (idSchema, eventSchema) =>
  S.object(s => {
    id: s.field("id", idSchema),
    meta: s.field("meta", metaSchema),
    event: s.field("event", eventSchema),
  })

/** An event envelope with its event's sealed personal fields opened, with the keys
    the batch prepared (`Pii.prepare`). Untouched when nothing in it is sealed. */
let openEnvelope = (json: JSON.t, eventSchema: S.t<'e>): JSON.t =>
  switch json {
  | Object(obj) =>
    switch obj->Dict.get("event") {
    | Some(event) =>
      let opened = Pii.openEventNow(eventSchema, event)
      if opened === event {
        json
      } else {
        let out = obj->Dict.copy
        out->Dict.set("event", opened)
        JSON.Object(out)
      }
    | None => json
    }
  | _ => json
  }

/** The version an event envelope was stamped with, from its `meta.schemaVersion`. */
let envelopeVersion = (json: JSON.t): option<int> =>
  json
  ->JSON.Decode.object
  ->Option.flatMap(o => o->Dict.get("meta"))
  ->Option.flatMap(JSON.Decode.object)
  ->Option.flatMap(m => m->Dict.get("schemaVersion"))
  ->Option.flatMap(JSON.Decode.float)
  ->Option.map(Float.toInt)

/** A stored event envelope with its event in the current shape: sealed fields opened by
    the stored version's schema, which knows the old names, then upcast. */
let upcastEnvelope = (
  json: JSON.t,
  eventSchema: S.t<'e>,
  ~versions: unit => EventVersions.table,
  ~source: EventVersions.source,
): JSON.t =>
  switch json {
  | Object(obj) =>
    switch obj->Dict.get("event") {
    | Some(event) =>
      let version = json->envelopeVersion
      let stored =
        versions()->EventVersions.schemaOf(
          ~source,
          ~eventType=event->variantNameOfJson,
          ~version,
          eventSchema,
        )
      let opened = Pii.openEventNow(stored, event)
      let current = opened->upcastEvent(~versions, ~source, ~version)
      if current === event {
        json
      } else {
        let out = obj->Dict.copy
        out->Dict.set("event", current)
        JSON.Object(out)
      }
    | None => json
    }
  | _ => json
  }

/** Decode a raw event JSON envelope into a typed `event'<'id, 'event>`, as
    `parseRecordedEnvelope` reads it. */
let decodeEvent' = (json, idSchema, eventSchema, ~versions, ~source) =>
  Semantic.readingRecorded(() =>
    json
    ->upcastEnvelope(eventSchema, ~versions, ~source)
    ->openEnvelope(eventSchema)
    ->parseRecordedEnvelope(toEventSchema'(idSchema, eventSchema), eventSchema)
  )

/** Compose a raw event JSON envelope from id, meta, and event JSON. */
let composeEventJson' = (id, meta, eventJson) =>
  [
    ("id", id->JSON.Encode.string),
    ("meta", meta->Util_Sury.toJson(metaSchema)),
    ("event", eventJson),
  ]
  ->Dict.fromArray
  ->JSON.Encode.object
