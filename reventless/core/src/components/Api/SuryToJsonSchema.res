// Shared utility: convert sury S.t<'a> schemas to JSON Schema objects.
// Uses SchemaType as the shared intermediate representation.

let log = Logger.fromEnv()

// ── Helpers ──────────────────────────────────────────────────────────────

let str = JSON.Encode.string

let jsonObject = (entries: array<(string, JSON.t)>): JSON.t =>
  JSON.Encode.object(Dict.fromArray(entries))

// An absent plugin means "the declaring plugin's own", which the key's absence
// says exactly. Writing an empty string instead would make "mine" and "unnamed"
// indistinguishable to every reader.
let withOptionalPlugin = (entries: array<(string, JSON.t)>, plugin: option<string>): array<(
  string,
  JSON.t,
)> =>
  switch plugin {
  | Some(p) => entries->Array.concat([("plugin", JSON.Encode.string(p))])
  | None => entries
  }

// Merge x-reventless-* extension properties from a Reventless.StateAnnotations.stateAnnotationSpec
// into a property schema (a JSON Schema object). Returns the schema unchanged when the field
// has no annotations or when the schema is not a JSON object.
let mergeAnnotations = (
  fieldSchema: JSON.t,
  fieldName: string,
  spec: Reventless.StateAnnotations.stateAnnotationSpec,
): JSON.t =>
  switch fieldSchema->JSON.Decode.object {
  | None => fieldSchema
  | Some(obj) =>
    if spec.ids->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-id", JSON.Encode.bool(true))
    }
    if spec.compositeIds->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-compositeId", JSON.Encode.bool(true))
    }
    if spec.subIds->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-subId", JSON.Encode.bool(true))
    }
    if spec.compositeSubIds->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-compositeSubId", JSON.Encode.bool(true))
    }
    switch spec.indexes->Array.find(((field, _)) => field === fieldName) {
    | Some((_, indexName)) =>
      let value = indexName === "" ? JSON.Encode.bool(true) : JSON.Encode.string(indexName)
      obj->Dict.set("x-reventless-index", value)
    | None => ()
    }
    if spec.hidden->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-hidden", JSON.Encode.bool(true))
    }
    if spec.summary->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-summary", JSON.Encode.bool(true))
    }
    switch spec.groupBy {
    | Some(name) if name === fieldName =>
      obj->Dict.set("x-reventless-group-by", JSON.Encode.bool(true))
    | _ => ()
    }
    switch spec.drillTargets->Array.find(((field, _)) => field === fieldName) {
    | Some((_, sliceName)) =>
      obj->Dict.set("x-reventless-drillTarget", JSON.Encode.string(sliceName))
    | None => ()
    }
    switch spec.drillTargetKeys->Array.find(((field, _)) => field === fieldName) {
    | Some((_, keyPath)) =>
      obj->Dict.set("x-reventless-drillTargetKey", JSON.Encode.string(keyPath))
    | None => ()
    }
    if spec.collapsed->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-collapsed", JSON.Encode.bool(true))
    }
    if spec.scan->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-scan", JSON.Encode.bool(true))
    }
    if spec.scanSort->Array.includes(fieldName) {
      obj->Dict.set("x-reventless-scanSort", JSON.Encode.bool(true))
    }
    switch spec.semantic->Array.find(((field, _)) => field === fieldName) {
    | Some((_, semanticId)) =>
      // The type wins. A typed declaration is better-sourced than an annotation
      // — the compiler checked it and it cannot drift from the field's shape —
      // so an annotation never overwrites one. A field carrying both is the
      // domain saying two things about one value, which is worth hearing about
      // rather than resolving in silence.
      switch obj->Dict.get("x-reventless-semantic") {
      | Some(fromType) =>
        if fromType !== JSON.Encode.string(semanticId) {
          log.warn(
            ~comp="SuryToJsonSchema",
            `field "${fieldName}" declares semantic "${semanticId}" by annotation but its type already carries ${fromType->JSON.stringify}; the type wins`,
          )
        }
      | None => obj->Dict.set("x-reventless-semantic", JSON.Encode.string(semanticId))
      }
    | None => ()
    }
    switch spec.retired {
    | Some(r) if r.field === fieldName =>
      // `x-reventless-retired: {label?, showWhenFalse, values?, value?}`. The
      // label is omitted when empty, the way `x-reventless-metric` omits its own,
      // so a consumer deriving one from the field name can tell "not stated" from
      // "stated as empty". `showWhenFalse` always travels: it is a decision the
      // annotation author made either way, and its default is not the consumer's
      // to pick.
      //
      // `values` follows the same omit-rather-than-write-empty rule, and its
      // absence is what says which form this is: absent ⇒ the row is retired when
      // the field is `true`; present ⇒ retired when the field's value is in the
      // set, and the field is the record's lifecycle.
      //
      // The singular `value` rides alongside for one release, and only where the
      // set has exactly one member — there is no singular reading of two. It
      // exists to close a window, not to support two shapes: a consumer pinned
      // before the set degrades to nothing at all rather than to a missing badge.
      // Enforcement never depended on it — the resolvers exclude retired rows
      // whatever the consumer understands — so the whole of the lag is cosmetic.
      // Drop it once no consumer predating the set can be reached.
      let entries = [("showWhenFalse", JSON.Encode.bool(r.showWhenFalse))]
      let entries = switch r.values {
      | Some(vs) =>
        let entries = Array.concat(
          entries,
          [("values", JSON.Encode.array(vs->Array.map(JSON.Encode.string)))],
        )
        switch vs {
        | [only] => Array.concat(entries, [("value", JSON.Encode.string(only))])
        | _ => entries
        }
      | None => entries
      }
      let entries =
        r.label === "" ? entries : Array.concat([("label", JSON.Encode.string(r.label))], entries)
      // `namedWhenRetired` travels only when true, on the omit-the-default rule
      // the keys above follow: false is what every record said before the opt-in
      // existed, and writing it would put a key on every retirement to say
      // nothing changed.
      let entries = r.namedWhenRetired
        ? Array.concat(entries, [("namedWhenRetired", JSON.Encode.bool(true))])
        : entries
      obj->Dict.set("x-reventless-retired", JSON.Encode.object(Dict.fromArray(entries)))
    | _ => ()
    }
    switch spec.metric->Array.find(((field, _)) => field === fieldName) {
    | Some((_, m)) =>
      // `x-reventless-metric: {aggregate, label}`. Omit an empty label so the
      // UI derives one from the field name.
      let entries = [("aggregate", JSON.Encode.string(m.aggregate))]
      let entries =
        m.label === "" ? entries : Array.concat(entries, [("label", JSON.Encode.string(m.label))])
      obj->Dict.set("x-reventless-metric", JSON.Encode.object(Dict.fromArray(entries)))
    | None => ()
    }
    JSON.Encode.object(obj)
  }

// ── SchemaType → JSON Schema ─────────────────────────────────────────────

// Whether a field's own type says it may be absent. Read through a semantic,
// which wraps the shape rather than replacing it — an optional storage ref is
// `Semantic(storageRef, Nullable(string))`.
//
// This is the half of "is it required" that `optional` cannot answer, and vice
// versa. See `objectRefToJsonSchema`, which uses both.
let rec isNullableType = (st: SchemaType.schemaType): bool =>
  switch st {
  | Nullable(_) => true
  | Semantic(_, inner) => isNullableType(inner)
  | _ => false
  }

// The GraphQL **input** type name an object is declared under, written onto the
// object's own JSON Schema wherever it occurs.
//
// A client that assembles a mutation must name its variables' types, and for a
// *top-level* argument `x-reventless-graphql-type` already publishes the rendered
// reference (`[Ordering_PlaceOrderLineItems!]!`, wrappers and all). That one is
// keyed by argument name and so stops at the first level; this one travels with
// the object, which is what a reader reaching an element schema inside a list has.
//
// The name is taken from the `ObjectRef` the SDL emitter names the type from, so
// there is one source and the two cannot drift — but only when the caller rooted
// the walk at the same prefix the emitter uses. That is what `inputNames` gates:
// a schema walked from an unknown root would publish a name the SDL never
// declares, and a plausible wrong name is worse than none.
let withGraphqlInput = (schema: JSON.t, name: string): JSON.t =>
  switch schema->JSON.Decode.object {
  | None => schema
  | Some(obj) =>
    obj->Dict.set("x-reventless-graphql-input", str(name))
    JSON.Encode.object(obj)
  }

let rec fromSchemaType = (~inputNames: bool=false, st: SchemaType.schemaType): JSON.t =>
  switch st {
  | ScalarString => jsonObject([("type", str("string"))])
  | ScalarNumber => jsonObject([("type", str("number"))])
  | ScalarInt => jsonObject([("type", str("integer"))])
  | ScalarBoolean => jsonObject([("type", str("boolean"))])
  | ScalarBigInt => jsonObject([("type", str("integer"))])
  // An identity is any string: `Id.Make.makeFromString` takes one, and so does the API.
  // Claiming `format: uuid` made every generated form refuse an id it had not minted.
  | EntityId => jsonObject([("type", str("string"))])
  | DateTime => jsonObject([("type", str("string")), ("format", str("date-time"))])
  | CalendarDate => jsonObject([("type", str("string")), ("format", str("date"))])
  | Nullable(inner) =>
    let innerSchema = fromSchemaType(~inputNames, inner)
    jsonObject([("oneOf", JSON.Encode.array([innerSchema, jsonObject([("type", str("null"))])]))])
  | ArrayOf(item) =>
    jsonObject([("type", str("array")), ("items", fromSchemaType(~inputNames, item))])
  | ObjectRef(name, fields) =>
    let base = objectRefToJsonSchema(~inputNames, fields)
    inputNames ? base->withGraphqlInput(name) : base
  | Enum(_, values) =>
    jsonObject([
      ("type", str("string")),
      ("enum", JSON.Encode.array(values->Array.map(JSON.Encode.string))),
    ])
  // A semantic composite is one named type wherever it appears, and GraphQL
  // forbids one name serving as both an object and an input — so in input
  // position it is the `Input`-suffixed name that exists in the SDL, which is
  // the one a client can paste into a variable declaration. Positionally-named
  // objects take no suffix, so the `ObjectRef` branch above already published
  // the right string for them.
  | Semantic(sem, inner) =>
    let base = fromSchemaType(~inputNames, inner)
    let base = switch (inputNames, SchemaType.canonicalName(sem.id), inner) {
    | (true, Some(name), ObjectRef(_, _)) => base->withGraphqlInput(name ++ "Input")
    | _ => base
    }
    // Money's amount is what people say, at every edge that reads this schema.
    let base = Reventless.Money.isMoney(sem) ? base->withAmountSaid : base
    base->withSemantic(sem)
  // JSON Schema's own keyword, not an `x-reventless-` extension: the vocabulary
  // already has a word for this one, so any client reads it.
  | Defaulted(value, inner) =>
    switch fromSchemaType(~inputNames, inner)->JSON.Decode.object {
    | Some(obj) =>
      obj->Dict.set("default", value)
      JSON.Encode.object(obj)
    | None => fromSchemaType(~inputNames, inner)
    }
  // A union has no input form — see the fragment generator, which emits `String`
  // and says so — hence no name to publish on either arm.
  // A union is `oneOf` its arms, each an object carrying the `TAG` const it is
  // discriminated by. The discriminator is what tells a union apart from a
  // nullable object, which is also a `oneOf` of objects — a reader that misses
  // it selects one arm's fields as though they were the field's own and produces
  // a query that looks plausible and is invalid.
  | TaggedUnion(name, arms) =>
    let members = arms->Array.map(((tag, armType)) => armToJsonSchema(~inputNames, ~tag, armType))
    jsonObject([("oneOf", JSON.Encode.array(members)), ("x-reventless-union", str(name))])
  | Unknown => jsonObject([("type", str("string"))])
  }

// One arm. `TAG` is declared rather than filtered out — the raw value on the
// wire and in the live change channel carries it, and it is the only thing in
// the payload that says which arm this is. The GraphQL member type name rides
// alongside so a reader mapping a raw payload to a selection does not have to
// re-derive the naming rule in a second repo.
and armToJsonSchema = (
  ~inputNames: bool=false,
  ~tag: string,
  armType: SchemaType.schemaType,
): JSON.t =>
  switch armType {
  | ObjectRef(memberName, fields) =>
    let base = objectRefToJsonSchema(~inputNames, fields)
    switch base->JSON.Decode.object {
    | Some(obj) =>
      switch obj->Dict.get("properties")->Option.flatMap(JSON.Decode.object) {
      | Some(props) =>
        props->Dict.set("TAG", jsonObject([("type", str("string")), ("const", str(tag))]))
      | None => ()
      }
      let required = switch obj->Dict.get("required")->Option.flatMap(JSON.Decode.array) {
      | Some(existing) => Array.concat([str("TAG")], existing)
      | None => [str("TAG")]
      }
      obj->Dict.set("required", JSON.Encode.array(required))
      obj->Dict.set("x-reventless-union-member", str(memberName))
      JSON.Encode.object(obj)
    | None => base
    }
  | other => fromSchemaType(~inputNames, other)
  }

// Attach a type-carried semantic to a field's JSON Schema.
//
// This is the type path's emission point, and it is deliberately *not*
// `mergeAnnotations`: that one is fed by the PPX-collected annotation spec,
// which the PPX only ever collects on read-model `state` records. This walk is
// schema-shape-driven and runs over every schema, commands and events included —
// which is where a declaration like a storage ref has to live, since that is
// where the value is first accepted.
//
// Both paths write the same `x-reventless-semantic` key, on purpose: one wire
// format, whatever the source. The payload rides in sibling keys so a reader
// that knows only the bare string still reads it correctly.
and withAmountSaid = (fieldSchema: JSON.t): JSON.t =>
  switch fieldSchema->JSON.Decode.object {
  | Some(obj) =>
    switch obj->Dict.get("properties") {
    | Some(Object(properties)) =>
      switch properties->Dict.get("amount") {
      | Some(Object(amount)) =>
        let amount = amount->Dict.copy
        amount->Dict.set("description", str(Reventless.Money.amountDescription))
        let properties = properties->Dict.copy
        properties->Dict.set("amount", JSON.Object(amount))
        let obj = obj->Dict.copy
        obj->Dict.set("properties", JSON.Object(properties))
        JSON.Object(obj)
      | _ => fieldSchema
      }
    | _ => fieldSchema
    }
  | None => fieldSchema
  }

and withSemantic = (fieldSchema: JSON.t, sem: Reventless.Semantic.t): JSON.t =>
  switch fieldSchema->JSON.Decode.object {
  | None => fieldSchema
  | Some(obj) =>
    obj->Dict.set("x-reventless-semantic", str(sem.id))
    // The `type` discriminator is what lets a reader tell a type-carried
    // semantic from an annotated one, and rank it above the annotation
    // accordingly: the compiler checked this one, and it cannot drift from the
    // field's shape.
    obj->Dict.set("x-reventless-semantic-source", str("type"))

    // About a person by its type, whichever field holds it.
    if sem.nature == Some(Personal) {
      obj->Dict.set("x-reventless-personal", JSON.Encode.bool(true))
    }
    // Rules written as data, as JSON Schema's own keywords where it has them.
    sem.rules
    ->Option.getOr([])
    ->Reventless.ValueRule.toJsonSchema
    ->Array.forEach(((key, value)) => obj->Dict.set(key, value))
    switch sem.payload {
    | Plain => ()
    | ReferenceTo({entity, ?plugin, ?identity}) =>
      let pairs = withOptionalPlugin([("entity", str(entity))], plugin)
      let pairs = switch identity {
      | Some(key) => Array.concat(pairs, [("identity", str(key))])
      | None => pairs
      }
      obj->Dict.set("x-reventless-semantic-target", jsonObject(pairs))
    | IdentityOf({key}) =>
      obj->Dict.set("x-reventless-semantic-target", jsonObject([("key", str(key))]))
    | StoredIn({?plugin, store}) =>
      // An absent plugin means "this plugin's own store" — omit the key rather
      // than writing an empty string, so a reader never has to tell those apart.
      obj->Dict.set(
        "x-reventless-semantic-target",
        jsonObject(withOptionalPlugin([("store", str(store))], plugin)),
      )
    | MemberOf({?plugin, ?view, field, ?content}) =>
      // Same channel as the two above, and `view` and `content` are omitted on
      // the same terms as `plugin`: absent means the collection is on the row
      // this field is already part of, and that the member's kind is the
      // reader's own to work out.
      let optional = (pairs, key, value) =>
        switch value {
        | Some(v) => Array.concat(pairs, [(key, str(v))])
        | None => pairs
        }
      obj->Dict.set(
        "x-reventless-semantic-target",
        jsonObject(
          withOptionalPlugin([("field", str(field))], plugin)
          ->optional("view", view)
          ->optional("content", content),
        ),
      )
    // Its own key, not `-target`: a unit is not something the value points at.
    // The quantity's units and factors are listed once in the plugin's structure.
    | InUnit({quantity, unit}) | PerUnit({quantity, unit}) =>
      obj->Dict.set(
        "x-reventless-semantic-unit",
        jsonObject([("quantity", str(quantity)), ("unit", str(unit))]),
      )
    }
    JSON.Encode.object(obj)
  }

// `optional` names the fields that may be absent; everything else is required.
// It comes from the sury schema (`SchemaType.optionalFieldNames`) rather than
// from the IR, which cannot answer for a reference or a DCB-tagged field — both
// classify as `EntityId` before the nullable wrapper is ever examined.
//
// Defaulting to "all required" mattered nowhere while only read-model state came
// through here: nothing validates a read schema. A command schema is the input
// of a form, and a field listed as required is one the form refuses to submit
// without — which turned `imageUrl?` into a picture every product had to have.
//
// `owners` arrives the same way `optional` does — a list of field names read off
// the sury schema by the caller — rather than as a case in the IR. The IR is
// shape-driven, and ownership is not a shape: it says which principal a record
// belongs to, leaving the field a plain string either way. Threading it here
// also keeps it available on command variants, which carry no annotation spec
// for `mergeAnnotations` to read.
// `sensitive` rides here on the same reasoning as `owners`, and is read the same
// way — off the sury schema by the caller. What it marks is a field whose value
// must not be rendered into content somebody receives, which is a property of
// the domain model rather than of the field's shape.
// `inputNames` says which side of the wire this schema describes. It changes only
// the name a semantic composite is published under — `MoneyInput` where a command
// takes one, `Money` where a view returns one — because GraphQL forbids one name
// serving as both. Emitting the input name on a view would name a type that need
// not exist in the SDL at all.
and objectRefToJsonSchema = (
  ~annotations: option<Reventless.StateAnnotations.stateAnnotationSpec>=?,
  ~optional: array<string>=[],
  ~owners: array<string>=[],
  ~issued: array<string>=[],
  ~origins: array<(string, Reventless.RequestOrigin.fact)>=[],
  ~sensitive: array<string>=[],
  ~pii: array<(string, Reventless.Pii.marker)>=[],
  ~inputNames: bool=false,
  fields: dict<SchemaType.schemaType>,
): JSON.t => {
  let props = Dict.make()
  let required: array<string> = []
  // `@internal` fields are dropped rather than annotated. A marker would be the
  // right answer for a field that is on the surface and merely unwanted (that is
  // `@hidden`); this one is not on the surface at all, so there is nothing for a
  // consumer to describe and an entry here would advertise a field the SDL does
  // not declare — which is precisely the mismatch that made read-model queries
  // reference fields the server rejects.
  //
  // This is the single point for every JSON-Schema consumer: `readSideDef.schema`,
  // the MCP generator and the manifest all derive through this walk.
  let internal = annotations->Option.flatMap(spec => spec.internal)->Option.getOr([])
  fields
  ->Dict.toArray
  ->Array.filter(((fieldName, _)) => !(internal->Array.includes(fieldName)))
  ->Array.forEach(((fieldName, fieldType)) => {
    let baseSchema = fromSchemaType(~inputNames, fieldType)
    let withAnnotations = switch annotations {
    | Some(spec) => mergeAnnotations(baseSchema, fieldName, spec)
    | None => baseSchema
    }
    let withAnnotations = if owners->Array.includes(fieldName) {
      switch withAnnotations->JSON.Decode.object {
      | Some(obj) =>
        obj->Dict.set("x-reventless-owner", JSON.Encode.bool(true))
        JSON.Encode.object(obj)
      | None => withAnnotations
      }
    } else {
      withAnnotations
    }
    // A value the platform makes: a form asks nothing for it and shows it once made.
    let withAnnotations = switch (
      issued->Array.includes(fieldName),
      withAnnotations->JSON.Decode.object,
    ) {
    | (true, Some(obj)) =>
      obj->Dict.set("x-reventless-issued", JSON.Encode.bool(true))
      JSON.Encode.object(obj)
    | _ => withAnnotations
    }
    // Where the request came from: the platform fills it, so a form asks nothing for it.
    let origin = origins->Array.find(((name, _)) => name == fieldName)
    let withAnnotations = switch (origin, withAnnotations->JSON.Decode.object) {
    | (Some((_, fact)), Some(obj)) =>
      obj->Dict.set(
        "x-reventless-request-origin",
        JSON.Encode.string(Reventless.RequestOrigin.factName(fact)),
      )
      JSON.Encode.object(obj)
    | _ => withAnnotations
    }
    // Last, so it can read the semantic both earlier paths may have written. A
    // field whose semantic is a way of reaching a particular person is sensitive
    // whether or not anybody marked it — the annotation is for the values a type
    // cannot betray.
    let withAnnotations = switch withAnnotations->JSON.Decode.object {
    | Some(obj) =>
      let bySemantic =
        obj
        ->Dict.get("x-reventless-semantic")
        ->Option.flatMap(JSON.Decode.string)
        ->Option.mapOr(false, Reventless.Sensitive.impliedBySemantic)
      if sensitive->Array.includes(fieldName) || bySemantic {
        obj->Dict.set("x-reventless-sensitive", JSON.Encode.bool(true))
      }
      JSON.Encode.object(obj)
    | None => withAnnotations
    }
    // `@pii`: whose data the field holds, so a tool can list the personal data an
    // app keeps and a reader can route it without decoding it.
    let withAnnotations = switch (
      pii->Array.find(((name, _)) => name == fieldName),
      withAnnotations->JSON.Decode.object,
    ) {
    | (Some((_, {subject, forgettable})), Some(obj)) =>
      obj->Dict.set(
        "x-reventless-pii",
        Dict.fromArray([
          ("subject", JSON.Encode.string(subject)),
          ("forgettable", JSON.Encode.bool(forgettable)),
        ])->JSON.Encode.object,
      )
      JSON.Encode.object(obj)
    | _ => withAnnotations
    }
    props->Dict.set(fieldName, withAnnotations)

    // Optional two ways, because neither source answers alone. `optional` is
    // read off the sury schema and is the only thing that can speak for a
    // reference or a tagged field, which classify as `EntityId` before their
    // nullable wrapper is ever examined. But it is computed for the schema
    // handed to `deriveObjectSchema` and there is no equivalent one level in,
    // so a nested record's own optional field had nothing saying so and came
    // out *required* — a generated form refusing to submit without a field the
    // domain never asked for, which is the failure the note above describes,
    // one level down. The field's own type answers there.
    if (
      !(optional->Array.includes(fieldName)) &&
      !(issued->Array.includes(fieldName)) &&
      origin->Option.isNone &&
      !isNullableType(fieldType)
    ) {
      required->Array.push(fieldName)
    }
  })
  let entries: array<(string, JSON.t)> = [
    ("type", str("object")),
    ("properties", JSON.Encode.object(props)),
  ]
  if required->Array.length > 0 {
    entries->Array.push(("required", JSON.Encode.array(required->Array.map(JSON.Encode.string))))
  }
  jsonObject(entries)
}

// ── What a trail offers ──────────────────────────────────────────────────

let trailKey = "x-reventless-trail"

/** What a trail's property says about it: the lifecycle field its entries name,
    the API field its derived dates read as, and the states whose dates the
    server filters and sorts by (absent: none; empty: the lifecycle index alone). */
type trailOffer = {
  trailField: string,
  lifecycle: string,
  entered: string,
  index?: array<string>,
}

// Written on the trail's property, since the derived field and the opt-in are
// not properties a reader could find otherwise.
let withTrailOffer = (objSchema: JSON.t, schema: S.t<unknown>): JSON.t =>
  switch (SchemaType.trailEntered(~typeName="", schema), Reventless.Lifecycle.fieldName(schema)) {
  | (Some({trailField, field}), Some(lifecycle)) =>
    let property =
      objSchema
      ->JSON.Decode.object
      ->Option.flatMap(obj => obj->Dict.get("properties"))
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(props => props->Dict.get(trailField))
      ->Option.flatMap(JSON.Decode.object)
    switch property {
    | Some(prop) =>
      let entries = [("lifecycle", str(lifecycle)), ("entered", str(field))]
      switch Reventless.StateAnnotations.getSpec(schema)->Option.flatMap(spec => spec.trailIndex) {
      | Some(states) => entries->Array.push(("index", JSON.Encode.array(states->Array.map(str))))
      | None => ()
      }
      prop->Dict.set(trailKey, jsonObject(entries))
    | None => ()
    }
    objSchema
  | _ => objSchema
  }

/** The offer an emitted object schema carries, read back off its trail property. */
let trailOffer = (objSchema: JSON.t): option<trailOffer> =>
  objSchema
  ->JSON.Decode.object
  ->Option.flatMap(obj => obj->Dict.get("properties"))
  ->Option.flatMap(JSON.Decode.object)
  ->Option.flatMap(props =>
    props
    ->Dict.toArray
    ->Array.findMap(((trailField, prop)) =>
      prop
      ->JSON.Decode.object
      ->Option.flatMap(p => p->Dict.get(trailKey))
      ->Option.flatMap(JSON.Decode.object)
      ->Option.flatMap(
        offer =>
          switch (
            offer->Dict.get("lifecycle")->Option.flatMap(JSON.Decode.string),
            offer->Dict.get("entered")->Option.flatMap(JSON.Decode.string),
          ) {
          | (Some(lifecycle), Some(entered)) =>
            Some({
              trailField,
              lifecycle,
              entered,
              index: ?(
                offer
                ->Dict.get("index")
                ->Option.flatMap(JSON.Decode.array)
                ->Option.map(states => states->Array.filterMap(JSON.Decode.string))
              ),
            })
          | _ => None
          },
      )
    )
  )

/** The names a server filters by range and sorts by for an offer: each indexed
    state's dates and count, and the current state's entry. None without `index`. */
let trailQueryNames = (offer: trailOffer): array<string> =>
  switch offer.index {
  | Some(states) =>
    states
    ->Array.flatMap(state => Reventless.Lifecycle.Trail.queryNames(state)->Array.map(q => q.name))
    ->Array.concat([Reventless.Lifecycle.Trail.enteredCurrentName])
  | None => []
  }

// ── Public API (sury → JSON Schema via SchemaType) ───────────────────────

// `typeName` roots the walk where the SDL emitter roots its own — the mutation
// field name for a command — so the nested type names this publishes are the
// ones the SDL declares. It is only consulted when `inputNames` asks for those
// names; every other caller leaves both alone and gets today's schema exactly.
let deriveObjectSchema = (
  ~inputNames: bool=false,
  ~typeName: string="",
  schema: S.t<unknown>,
): JSON.t =>
  switch SchemaType.fromSuryObject(~typeName, schema) {
  | Some(fields) =>
    let annotations = Reventless.StateAnnotations.getSpec(schema)
    let objSchema =
      objectRefToJsonSchema(
        ~annotations?,
        ~optional=SchemaType.optionalFieldNames(schema),
        ~owners=Reventless.Owner.fieldNames(schema),
        ~issued=Reventless.ReferenceCode.fieldNames(schema),
        ~origins=Reventless.RequestOrigin.fieldsOf(schema),
        ~sensitive=Reventless.Sensitive.fieldNames(schema),
        ~pii=Reventless.Pii.fieldsOf(schema),
        ~inputNames,
        fields,
      )->withTrailOffer(schema)
    // Surface component-level hints on the top-level object schema.
    // Visibility is omitted entirely for the default `Public` (None) so schemas
    // stay compact; live is emitted only when declared — an absent key means
    // the consumer's own default applies.
    switch annotations {
    | Some({visibility, live}) if visibility->Option.isSome || live->Option.isSome =>
      switch objSchema->JSON.Decode.object {
      | Some(obj) =>
        switch visibility {
        | Some(name) => obj->Dict.set("x-reventless-visibility", JSON.Encode.string(name))
        | None => ()
        }
        switch live {
        | Some(b) => obj->Dict.set("x-reventless-live", JSON.Encode.bool(b))
        | None => ()
        }
        JSON.Encode.object(obj)
      | None => objSchema
      }
    | _ => objSchema
    }
  | None => jsonObject([("type", str("object"))])
  }

let toJsonSchema = (schema: S.t<unknown>): JSON.t =>
  fromSchemaType(SchemaType.fromSury(~parentName="", ~fieldName="", schema))
