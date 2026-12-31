type validationError = {
  sliceName: string,
  message: string,
  /** What a finding that stops the start found, as a value; `message` is made from it. */
  refusal?: StartRefusal.refusal,
}

/** A finding that stops the start: its slice, its sentence, and the value both come from. */
let refused = (refusal: StartRefusal.refusal): validationError => {
  sliceName: refusal->StartRefusal.slice->Option.getOr(""),
  message: refusal->StartRefusal.describe,
  refusal,
}

type variantInfo = {
  tagName: string,
  fields: dict<S.t<unknown>>,
  taggedFields: array<string>,
}

// Extract variant info (TAG name, fields, tagged fields) from a single variant schema
let extractVariantInfo = (variantSchema: S.t<unknown>): option<variantInfo> =>
  switch variantSchema {
  | Object({properties}) =>
    DcbTag.variantTagName(properties)->Option.map(tagName => {
      let taggedFields =
        properties
        ->Dict.toArray
        ->Array.filterMap(((fieldName, fieldSchema)) =>
          if DcbTag.isTagged(fieldSchema) {
            Some(fieldName)
          } else {
            None
          }
        )
      {tagName, fields: properties, taggedFields}
    })
  // Payload-less variant — sury compiles a constructor with no payload to
  // String({const}), whether it stands alone (`type t = Foo`) or sits beside
  // payload-carrying constructors in one union (`Foo | Bar(string)`). Matching it
  // here rather than only at the top level is what makes it visible inside a
  // mixed union: the Union branch below filters members through this function, so
  // while this case lived only in `extractAllVariants` every payload-less arm of a
  // mixed union was silently dropped — `NoPriorType | PriorType(string)` extracted
  // as just `[PriorType]`, and a tag-set comparison could not tell it apart from a
  // union that genuinely has only that one arm.
  | String({const: ?Some(name)}) => Some({tagName: name, fields: Dict.make(), taggedFields: []})
  | _ => None
  }

// Extract all variant infos from a schema (handles Union and single variants)
let extractAllVariants = (schema: S.t<unknown>): array<variantInfo> =>
  switch schema {
  | AnyOf({anyOf}) => anyOf->Array.filterMap(extractVariantInfo)
  | _ =>
    switch extractVariantInfo(schema) {
    | Some(info) => [info]
    | None => []
    }
  }

// Check if a variant has no payload fields (only TAG)
let isPayloadLess = (info: variantInfo): bool => info.fields->Dict.toArray->Array.length == 0

// Compare two sury schema types for structural compatibility. Objects and
// unions recurse: previously any (Object, Object) / (Union, Union) pair was
// declared compatible, so nested payload drift (a renamed/retyped nested field,
// a changed variant) passed validation undetected.
let rec schemasAreCompatible = (a: S.t<unknown>, b: S.t<unknown>): bool =>
  switch (a, b) {
  | (String(_), String(_)) => true
  | (Number(_), Number(_)) => true
  | (Boolean(_), Boolean(_)) => true
  | (BigInt(_), BigInt(_)) => true
  | (Array({additionalItems: Schema(aItem)}), Array({additionalItems: Schema(bItem)})) =>
    schemasAreCompatible(aItem, bItem)
  | (Object({properties: aProps}), Object({properties: bProps})) => propsCompatible(aProps, bProps)
  | (AnyOf(_), AnyOf(_)) =>
    // Same set of variant tags, and each shared variant's payload compatible.
    let av = extractAllVariants(a)
    let bv = extractAllVariants(b)
    let at = av->Array.map(v => v.tagName)->Array.toSorted(String.compare)
    let bt = bv->Array.map(v => v.tagName)->Array.toSorted(String.compare)
    at == bt &&
      at->Array.every(tag =>
        switch (av->Array.find(v => v.tagName == tag), bv->Array.find(v => v.tagName == tag)) {
        | (Some(x), Some(y)) => propsCompatible(x.fields, y.fields)
        | _ => false
        }
      )
  | _ => false
  }
// Two property maps are compatible when they carry the same field names and each
// field's schema is compatible.
and propsCompatible = (aProps: dict<S.t<unknown>>, bProps: dict<S.t<unknown>>): bool => {
  let aKeys = aProps->Dict.keysToArray->Array.toSorted(String.compare)
  let bKeys = bProps->Dict.keysToArray->Array.toSorted(String.compare)
  aKeys == bKeys &&
    aKeys->Array.every(k =>
      switch (aProps->Dict.get(k), bProps->Dict.get(k)) {
      | (Some(av), Some(bv)) => schemasAreCompatible(av, bv)
      | _ => false
      }
    )
}

// The schema inside an optional field's (`f?: T`), which sury writes as a union
// that admits `undefined`; `None` for a field that is required.
let optionalInner = (schema: S.t<unknown>): option<S.t<unknown>> =>
  switch schema {
  | AnyOf({anyOf})
    if anyOf->Array.some(m =>
      switch m {
      | Undefined(_) => true
      | _ => false
      }
    ) =>
    switch anyOf->Array.filter(m =>
      switch m {
      | Undefined(_) => false
      | _ => true
      }
    ) {
    | [inner] => Some(inner)
    | _ => None
    }
  | _ => None
  }

// Get a human-readable type name for a schema
let schemaTypeName = (schema: S.t<unknown>): string =>
  switch schema {
  | String(_) => "string"
  | Number(_) => "float"
  | Boolean(_) => "bool"
  | BigInt(_) => "bigint"
  | Array(_) => "array"
  | Object(_) => "object"
  | AnyOf(_) => "union"
  | Never(_) => "never"
  | Unknown(_) => "unknown"
  | Ref(_) => "ref"
  | _ => "unknown"
  }

// One level deeper than `schemaTypeName`, for the mismatch messages.
//
// `schemaTypeName` alone makes an incompatibility unreadable whenever both sides
// share a top-level kind: `schemasAreCompatible` rejects two unions on their
// variant tags or a variant's payload, but both stringify to "union", so the
// message read "consumes X as union but producer declares it as union" and named
// nothing a reader could act on. Listing the members turns that into the actual
// difference — e.g. `union[string | unknown]` against
// `union[NoPriorType | PriorType]`, which names the drift outright.
//
// A union of *tagged* variants is described by its tag names; one whose members
// carry no TAG (what `option<t>` compiles to) falls back to the member kinds,
// since that is all there is to say about it.
let describeSchema = (schema: S.t<unknown>): string =>
  switch schema {
  | AnyOf({anyOf}) =>
    let tags = extractAllVariants(schema)->Array.map(v => v.tagName)
    let members = tags->Array.length > 0 ? tags : anyOf->Array.map(schemaTypeName)
    `union[${members->Array.join(" | ")}]`
  | Object({properties}) =>
    `object{${properties->Dict.keysToArray->Array.toSorted(String.compare)->Array.join(", ")}}`
  | Array({additionalItems: Schema(item)}) => `array<${schemaTypeName(item)}>`
  | _ => schemaTypeName(schema)
  }

type producerEntry = {
  sliceName: string,
  variant: variantInfo,
}

let dedupeKeys = (keys: array<string>): array<string> => {
  let seen = Set.make()
  keys->Array.filter(k =>
    if seen->Set.has(k) {
      false
    } else {
      seen->Set.add(k)
      true
    }
  )
}

/**
Warns when a slice issues a **composite** (multi-tag) decision read for an event
type whose *produced* tag set is a strict superset of the query's tags.

The `tag_composite` GSI key is built from **all** of an event's tags, so a
composite query matches only events tagged *exactly* its query set. An event that
also carries an extra tag is therefore silently missed by the composite read,
while its per-tag fences still move (Issue 5). This commonly bites when a tag is
later added to a multi-tag event without updating the reading slice.

Only all-scalar multi-tag commands build composite reads: a command carrying a
tagged array reads via per-element OR (single-tag) clauses, which cannot hit the
exact-match trap. Neither does a query with a cross-partition key among its
tags: `DcbTag.buildQueryFromCommand` then gives every tag its own single-tag
clause. Returns one `validationError` (warning) per offending
(slice, consumed type) pair.

@param slices `(sliceName, commandSchema, consumedEventSchema)` per consumer.
@param producedTagKeys event type → its produced tag-key set (from the event-log schema).
@param payloadTagKeysBySlice slice → the command keys its query leaves out
(`DcbTag.commandPayloadTagKeys`), which take no part in a composite read.
@param crossPartitionTagKeys the boundary's cross-partition keys, the same list the
decision query is built with.
*/
let validateCompositeReads = (
  ~slices: array<(string, S.t<unknown>, S.t<unknown>)>,
  ~producedTagKeys: dict<array<string>>,
  ~payloadTagKeysBySlice: dict<array<string>>=Dict.make(),
  ~crossPartitionTagKeys: array<string>=[],
): array<validationError> => {
  let warnings: array<validationError> = []
  slices->Array.forEach(((sliceName, commandSchema, consumedSchema)) =>
    if !DcbTag.hasTaggedArrayFields(commandSchema) {
      let commandTagKeysByVariant = DcbTag.extractTagKeysByEventType(commandSchema)
      let consumedTypes = DcbTag.extractVariantNames(consumedSchema)
      let payload = payloadTagKeysBySlice->Dict.get(sliceName)->Option.getOr([])
      commandTagKeysByVariant
      ->Dict.valuesToArray
      ->Array.forEach(cmdKeys => {
        let querySet = dedupeKeys(cmdKeys)->Array.filter(k => !(payload->Array.includes(k)))
        let fansOut = querySet->Array.some(k => crossPartitionTagKeys->Array.includes(k))
        if querySet->Array.length >= 2 && !fansOut {
          consumedTypes->Array.forEach(
            consumedType =>
              switch producedTagKeys->Dict.get(consumedType) {
              | None => ()
              | Some(producedKeys) =>
                let producedSet = dedupeKeys(producedKeys)
                let isSuperset = querySet->Array.every(k => producedSet->Array.includes(k))
                if isSuperset && producedSet->Array.length > querySet->Array.length {
                  let extra = producedSet->Array.filter(k => !(querySet->Array.includes(k)))
                  let _ = warnings->Array.push({
                    sliceName,
                    message: `composite read on tags [${querySet->Array.join(
                        ", ",
                      )}] will silently miss '${consumedType}', which also carries [${extra->Array.join(
                        ", ",
                      )}] — the tag_composite key includes ALL of an event's tags, so a composite query matches only events tagged exactly [${querySet->Array.join(
                        ", ",
                      )}]. Align the event's tag set with the query, or read '${consumedType}' via a single-tag clause.`,
                  })
                }
              },
          )
        }
      })
    }
  )
  warnings
}

let validateProducedAndConsumed = (
  ~produced: array<(string, S.t<unknown>)>,
  ~consumed: array<(string, S.t<unknown>)>,
): result<unit, array<validationError>> => {
  let errors: array<validationError> = []

  // Build a map of TAG name -> array of (sliceName, variantInfo) for produced events
  let producerMap: dict<array<producerEntry>> = Dict.make()
  produced->Array.forEach(((sliceName, schema)) => {
    let variants = extractAllVariants(schema)
    variants->Array.forEach(variant => {
      let existing = producerMap->Dict.get(variant.tagName)->Option.getOr([])
      producerMap->Dict.set(variant.tagName, existing->Array.concat([{sliceName, variant}]))
    })
  })

  // Rule 1: Payload equivalence across producers
  // All producers of the same TAG must have identical fields, types, and tag annotations
  producerMap
  ->Dict.toArray
  ->Array.forEach(((tagName, entries)) => {
    if entries->Array.length > 1 {
      let first = entries->Array.getUnsafe(0)
      let firstFields = first.variant.fields->Dict.keysToArray->Array.toSorted(String.compare)
      let firstTagged = first.variant.taggedFields->Array.toSorted(String.compare)

      entries->Array.forEachWithIndex((entry, idx) => {
        if idx > 0 {
          let entryFields = entry.variant.fields->Dict.keysToArray->Array.toSorted(String.compare)
          let entryTagged = entry.variant.taggedFields->Array.toSorted(String.compare)

          // Check field names match
          if (
            firstFields->Array.length != entryFields->Array.length ||
              firstFields->Array.some(f => !(entryFields->Array.includes(f)))
          ) {
            let missingInEntry = firstFields->Array.filter(f => !(entryFields->Array.includes(f)))
            let extraInEntry = entryFields->Array.filter(f => !(firstFields->Array.includes(f)))
            let parts = []
            if missingInEntry->Array.length > 0 {
              let _ =
                parts->Array.push(
                  `'${first.sliceName}' has fields [${missingInEntry->Array.join(
                      ", ",
                    )}] which '${entry.sliceName}' is missing`,
                )
            }
            if extraInEntry->Array.length > 0 {
              let _ =
                parts->Array.push(
                  `'${entry.sliceName}' has fields [${extraInEntry->Array.join(
                      ", ",
                    )}] which '${first.sliceName}' is missing`,
                )
            }
            let _ = errors->Array.push({
              sliceName: entry.sliceName,
              message: `Producers '${first.sliceName}' and '${entry.sliceName}' both produce '${tagName}' but with different fields: ${parts->Array.join(
                  "; ",
                )}`,
            })
          } else {
            // Fields match by name — check types are compatible
            firstFields->Array.forEach(
              fieldName => {
                let firstSchema = first.variant.fields->Dict.getUnsafe(fieldName)
                let entrySchema = entry.variant.fields->Dict.getUnsafe(fieldName)
                if !schemasAreCompatible(firstSchema, entrySchema) {
                  let _ = errors->Array.push({
                    sliceName: entry.sliceName,
                    message: `Producers '${first.sliceName}' and '${entry.sliceName}' both produce '${tagName}' but field '${fieldName}' has type '${schemaTypeName(
                        firstSchema,
                      )}' in '${first.sliceName}' and '${schemaTypeName(
                        entrySchema,
                      )}' in '${entry.sliceName}'`,
                  })
                }
              },
            )
          }

          // Check tag annotations match
          if (
            firstTagged->Array.length != entryTagged->Array.length ||
              firstTagged->Array.some(f => !(entryTagged->Array.includes(f)))
          ) {
            let untaggedInEntry = firstTagged->Array.filter(f => !(entryTagged->Array.includes(f)))
            let untaggedInFirst = entryTagged->Array.filter(f => !(firstTagged->Array.includes(f)))
            let parts = []
            if untaggedInEntry->Array.length > 0 {
              let _ =
                parts->Array.push(
                  `[${untaggedInEntry->Array.join(
                      ", ",
                    )}] tagged in '${first.sliceName}' but not in '${entry.sliceName}'`,
                )
            }
            if untaggedInFirst->Array.length > 0 {
              let _ =
                parts->Array.push(
                  `[${untaggedInFirst->Array.join(
                      ", ",
                    )}] tagged in '${entry.sliceName}' but not in '${first.sliceName}'`,
                )
            }
            let _ = errors->Array.push({
              sliceName: entry.sliceName,
              message: `Producers '${first.sliceName}' and '${entry.sliceName}' both produce '${tagName}' but tag annotations differ: ${parts->Array.join(
                  "; ",
                )}`,
            })
          }
        }
      })
    }
  })

  // Rule 2: Every consumed event has a producer
  // Rule 3: Consumed fields exist in produced shape (payload-less always valid)
  // Rule 4: Type compatibility
  consumed->Array.forEach(((sliceName, schema)) => {
    let variants = extractAllVariants(schema)
    variants->Array.forEach(variant => {
      switch producerMap->Dict.get(variant.tagName) {
      | None =>
        let _ = errors->Array.push({
          sliceName,
          message: `Slice '${sliceName}' consumes '${variant.tagName}' but no slice produces it`,
        })
      | Some(producers) =>
        // Use first producer as the authoritative shape (Rule 1 ensures they're all identical)
        let producer = producers->Array.getUnsafe(0)

        // Skip field checks for payload-less consumed variants
        if !isPayloadLess(variant) {
          variant.fields
          ->Dict.toArray
          ->Array.forEach(
            ((fieldName, consumedFieldSchema)) => {
              switch producer.variant.fields->Dict.get(fieldName) {
              | None =>
                let _ = errors->Array.push({
                  sliceName,
                  message: `Slice '${sliceName}' consumes '${variant.tagName}.${fieldName}' (${schemaTypeName(
                      consumedFieldSchema,
                    )}) but produced '${variant.tagName}' has no field '${fieldName}'`,
                })
              | Some(producedFieldSchema) =>
                // A field the producer makes optional is absent from older events, so a
                // reader that requires it could not read them. A reader may make a
                // required field optional.
                switch (optionalInner(producedFieldSchema), optionalInner(consumedFieldSchema)) {
                | (Some(_), None) =>
                  let _ = errors->Array.push({
                    sliceName,
                    message: `Slice '${sliceName}' requires '${variant.tagName}.${fieldName}', which producer '${producer.sliceName}' makes optional: events stored without it could not be read. Make it optional in the consumedEvent`,
                  })
                | (None, Some(inner)) if schemasAreCompatible(inner, producedFieldSchema) => ()
                | _ =>
                  if !schemasAreCompatible(consumedFieldSchema, producedFieldSchema) {
                    let _ = errors->Array.push({
                      sliceName,
                      message: `Slice '${sliceName}' consumes '${variant.tagName}.${fieldName}' as ${describeSchema(
                          consumedFieldSchema,
                        )} but producer '${producer.sliceName}' declares it as ${describeSchema(
                          producedFieldSchema,
                        )}`,
                    })
                  }
                }
              }
            },
          )
        }
      }
    })
  })

  // Each finding stops the start.
  if errors->Array.length > 0 {
    Error(
      errors->Array.map(e => {
        ...e,
        refusal: StartRefusal.EventShapeMismatch({slice: e.sliceName, detail: e.message}),
      }),
    )
  } else {
    Ok()
  }
}

/**
Validates that DCB tag *scope* (`PartitionScoped` default vs `@crossPartition`)
agrees across every produced event type that carries a given tag key.

The scope is a property of the tag *key*: read routing and — decisively — the
consistency fence are driven by one global per-key flag (the fence is bumped by
*writers*, so a key cannot be cross-partition for one producer and
partition-scoped for another without making the fence ambiguous). This returns
one warning per producer that carries a key some *other* producer declared
`@crossPartition` but this one left partition-scoped.

@param producers `(sliceName, producedEventSchema)` per producing slice.
*/
let validateCrossPartitionScope = (~producers: array<(string, S.t<unknown>)>): array<
  validationError,
> => {
  let perProducer = producers->Array.map(((name, schema)) => {
    let cpSet = Set.make()
    DcbTag.extractCrossPartitionTagKeys(schema)->Array.forEach(k => cpSet->Set.add(k))
    let carried = Set.make()
    DcbTag.extractTagKeysByEventType(schema)
    ->Dict.valuesToArray
    ->Array.forEach(ks => ks->Array.forEach(k => carried->Set.add(k)))
    (name, cpSet, carried)
  })

  let globalCp = Set.make()
  perProducer->Array.forEach(((_, cpSet, _)) =>
    cpSet->Set.values->Array.fromIterator->Array.forEach(k => globalCp->Set.add(k))
  )

  let warnings: array<validationError> = []
  perProducer->Array.forEach(((name, cpSet, carried)) =>
    carried
    ->Set.values
    ->Array.fromIterator
    ->Array.toSorted((a, b) => String.compare(a, b))
    ->Array.forEach(k =>
      if globalCp->Set.has(k) && !(cpSet->Set.has(k)) {
        let _ = warnings->Array.push({
          sliceName: name,
          message: `tag '${k}' is declared @crossPartition by another producer but is partition-scoped here — DCB tag scope must agree across every event type that carries the tag (read-scope and fence-scope follow one global per-key flag). Add @crossPartition to '${k}' here, or remove it from the other producer.`,
        })
      }
    )
  )
  warnings
}

/** Result of validating annotations against the inferred scope. */
type scopeInferenceIssues = {
  /** Annotations that conflict with inference — likely bugs (warn/error). */
  contradictions: array<validationError>,
  /** Annotations inference already derives — safe to delete (info). */
  redundancies: array<validationError>,
  /** Annotations that decide against inference where the slice's chapter backs them —
      kept, and reported so the decision stays visible (info). */
  overrides: array<validationError>,
}

/**
Validates explicit `@crossPartition` annotations against the *inferred* scope,
now that inference drives the decision-query wiring. Two cases per annotated key:

- **Contradiction** — the key is marked `@crossPartition` on a slice that inference
  resolves as that slice's *own partition*. A slice's own identity is never a
  cross-partition read; the annotation is wrong and (were it to drive the wiring)
  would fan the partition into a spurious secondary read. Surface loudly.
- **Redundant** — the key is marked `@crossPartition` and inference *also* derives
  it as cross-partition from the slice graph. Harmless, but the annotation can be
  dropped — that is the whole point of inference.

@param annotations `(sliceName, @crossPartition keys on the slice's produced event)`.
*/
let validateScopeVsInference = (
  ~annotations: array<(string, array<string>)>,
  ~inferred: DcbScopeInference.derived,
): scopeInferenceIssues => {
  let contradictions: array<validationError> = []
  let redundancies: array<validationError> = []
  annotations->Array.forEach(((name, cpKeys)) =>
    cpKeys->Array.forEach(k =>
      if inferred.partitionBySlice->Dict.get(name) == Some(k) {
        let _ = contradictions->Array.push({
          sliceName: name,
          message: `tag '${k}' is marked @crossPartition but inference resolves it as this slice's own partition key — a slice's own identity is never a cross-partition read. Remove the annotation.`,
        })
      } else if inferred.crossPartitionTagKeys->Array.includes(k) {
        let _ = redundancies->Array.push({
          sliceName: name,
          message: `tag '${k}' is marked @crossPartition but the framework already infers it as a cross-partition read from the slice graph — the annotation is redundant and can be removed.`,
        })
      }
    )
  )
  {contradictions, redundancies, overrides: []}
}

/**
Checks each `@partitionTag` against what inference derives with that hint removed.

- **Contradiction** — inference resolves the slice to a different key, or the
  hint names a key the slice only reads as a reference to another entity. Storage,
  fence and read scope would all follow the wrong key.
- **Redundant** — inference reaches the same key unaided; the annotation can go.
- **Override** — inference disagrees, but the slice's chapter backs the hint: every
  id-carrying event written in the chapter carries the hinted key and not every one
  carries the key inference chose, and every foreign
  event the slice reads by that key is written by a slice partitioned by it. Rule 1
  cannot tell an own key read back off a sibling's events from a reference
  (`ShipOrder` writing `{orderId, carrierBookingId}` and reading `OrderPlaced` has
  `AddProduct`'s shape exactly), and the hint is how the author says which. The
  chapter is what separates the two: every event under `Order/` carries `orderId`,
  while a `@partitionTag categoryId` on `AddProduct` disagrees with `Product/`.

An arm the slice marks `@crossPartition` by the hinted key is read across
partitions, so it backs the hint wherever its writers store it. An unmarked one
stored under another key is never found by the slice's read: a contradiction even
where inference has no partition to offer, and the message names the marker.

A hint that names a key the slice's events do not carry is not checked here:
inference ignores it, and the boundary derivation reports the slice instead.
*/
let validatePartitionHintsVsInference = (
  ~shapes: array<DcbScopeInference.sliceShape>,
): scopeInferenceIssues => {
  let contradictions: array<validationError> = []
  let redundancies: array<validationError> = []
  let overrides: array<validationError> = []
  let chapterKeys = DcbScopeInference.chapterKeys(shapes)
  let producersOf = eventType =>
    shapes->Array.filter(p => p.produced->Array.some(e => e.eventType == eventType))
  // The chapter backs the hint, and what the slice reads by that key is its own
  // entity: each foreign arm carrying it comes from a slice partitioned by it.
  // Backing means telling the keys apart: a chapter whose events all carry both the
  // hinted key and inference's (one slice, one event with both ids) says nothing
  // about which one the slice is about, so it backs neither.
  // An arm marked `@crossPartition` by the hinted key is read across partitions, so
  // where its writers store it does not matter.
  let marks = (e: DcbScopeInference.eventShape, hint) =>
    e->DcbScopeInference.markedKeys->Array.includes(hint)
  let chapterAgrees = (s: DcbScopeInference.sliceShape, hint, inferred) =>
    s.chapter
    ->Option.flatMap(c => chapterKeys->Dict.get(c))
    ->Option.mapOr(false, keys =>
      keys->Array.includes(hint) && !(inferred->Array.some(k => keys->Array.includes(k)))
    )
  let backedByChapter = (s: DcbScopeInference.sliceShape, hint, inferred, partitionBySlice) => {
    let own = s.produced->Array.map(e => e.eventType)
    let readsOwnEntity =
      s
      ->DcbScopeInference.partitionArms
      ->Array.filter(e =>
        !(own->Array.includes(e.eventType)) &&
        e->DcbScopeInference.keysOfEvent->Array.includes(hint)
      )
      ->Array.every(e =>
        marks(e, hint) ||
        switch producersOf(e.eventType) {
        | [] => false
        | producers =>
          producers->Array.every(p => partitionBySlice->Dict.get(p.sliceName) == Some(hint))
        }
      )
    chapterAgrees(s, hint, inferred) && readsOwnEntity
  }
  // The arms a read by `hint` would miss: stored under another key and not marked.
  let unreachable = (s, hint, partitionBySlice) =>
    s
    ->DcbScopeInference.armsStoredElsewhere(shapes, ~key=hint, ~partitionBySlice)
    ->Array.filter(e => !marks(e, hint))
    ->Array.map(e => e.eventType)
  let overridden = (s: DcbScopeInference.sliceShape, hint, inference) =>
    overrides->Array.push({
      sliceName: s.sliceName,
      message: `@partitionTag ${hint} decides the partition against inference (${inference}): every event in chapter ${s.chapter->Option.getOr(
          "",
        )} carries ${hint}, and what the slice reads by it is written by slices partitioned by ${hint}.`,
    })
  shapes->Array.forEach(s =>
    switch s.partitionHint {
    | Some(hint) if DcbScopeInference.producedKeys(s)->Array.includes(hint) =>
      // "Without the annotation" has to mean without everything the annotation
      // brought. A field that is an identity only because it carries the tag
      // (`byTag`) stops being one when the tag goes, so dropping only the hint
      // would ask whether inference reaches a key it can no longer see — and
      // answer yes, reporting a load-bearing annotation as removable.
      let withoutTag = (e: DcbScopeInference.eventShape) => {
        ...e,
        idFields: e.idFields->Array.filter(f => f.byTag != Some(true)),
      }
      // A hint naming an identity that exists only because of the annotation is
      // **necessary**, and fits neither verdict this check was built to give.
      // Called redundant it would be removed and the key would vanish; called
      // contradictory it would be "corrected" to whatever name-shaped field
      // happens to sit beside it — which is the author's choice overruled, not a
      // mistake found. Both readings come from assuming the field is an identity
      // either way, which is true only when the name says so.
      let declaredByTag =
        s.produced->Array.some(e =>
          e.idFields->Array.some(f => f.name == hint && f.byTag == Some(true))
        )
      let unaided = DcbScopeInference.resolvePartitions(
        shapes->Array.map(o =>
          o.sliceName == s.sliceName
            ? {
                ...o,
                partitionHint: None,
                produced: o.produced->Array.map(withoutTag),
                consumed: o.consumed->Array.map(withoutTag),
              }
            : o
        ),
      )
      if declaredByTag {
        ()
      } else {
        switch unaided.partitionBySlice->Dict.get(s.sliceName) {
        | Some(inferred) if inferred == hint =>
          redundancies->Array.push({
            sliceName: s.sliceName,
            message: `@partitionTag ${hint} is what inference derives without it — the annotation is redundant and can be removed.`,
          })
        | Some(inferred) if backedByChapter(s, hint, [inferred], unaided.partitionBySlice) =>
          overridden(s, hint, `it derives ${inferred}`)
        | Some(inferred) =>
          let arms = switch unreachable(s, hint, unaided.partitionBySlice) {
          | arms if arms != [] && chapterAgrees(s, hint, [inferred]) => arms
          | _ => []
          }
          contradictions->Array.push(
            refused(
              PartitionContradiction({
                slice: s.sliceName,
                named: hint,
                inference: Derives(inferred),
                arms,
              }),
            ),
          )
        | None =>
          let candidates = unaided.candidatesBySlice->Dict.get(s.sliceName)->Option.getOr([])
          // No candidate at all: inference has no answer for the hint to contradict,
          // and its ambiguity asks for exactly this annotation. The hint still has to
          // name a key every event the slice writes carries.
          let decidesUnresolved =
            candidates == [] && DcbScopeInference.sharedProducedKeys(s)->Array.includes(hint)
          let missed = unreachable(s, hint, unaided.partitionBySlice)
          if decidesUnresolved && missed != [] {
            contradictions->Array.push(
              refused(PartitionUnreachable({slice: s.sliceName, named: hint, missed})),
            )
          } else if candidates->Array.includes(hint) || decidesUnresolved {
            ()
          } else if backedByChapter(s, hint, candidates, unaided.partitionBySlice) {
            overridden(s, hint, `candidates: ${candidates->Array.join(", ")}`)
          } else {
            let arms = switch unreachable(s, hint, unaided.partitionBySlice) {
            | arms if arms != [] && chapterAgrees(s, hint, candidates) => arms
            | _ => []
            }
            contradictions->Array.push(
              refused(
                PartitionContradiction({
                  slice: s.sliceName,
                  named: hint,
                  inference: Candidates(candidates),
                  arms,
                }),
              ),
            )
          }
        }
      }
    | _ => ()
    }
  )
  {contradictions, redundancies, overrides}
}

/**
Finds `@noDcbTag` on command fields whose key the slice's query leaves out anyway
(rule 4 of `DcbScopeInference`). Such a reference is payload without the
annotation, so the annotation can go.

The PPX consumes the attribute, so the caller reads the suppressed fields off the
source. A field the shape does not know (a name that is no identity) is skipped.

@param suppressedBySlice slice → the command fields written `@noDcbTag`.
@param payloadTagKeysBySlice slice → `DcbTag.commandPayloadTagKeys`.
*/
let validateCommandTagSuppressions = (
  ~shapes: array<DcbScopeInference.sliceShape>,
  ~suppressedBySlice: dict<array<string>>,
  ~payloadTagKeysBySlice: dict<array<string>>,
): array<validationError> =>
  shapes->Array.flatMap(s => {
    let payload = payloadTagKeysBySlice->Dict.get(s.sliceName)->Option.getOr([])
    suppressedBySlice
    ->Dict.get(s.sliceName)
    ->Option.getOr([])
    ->Array.filterMap(field =>
      s.command
      ->Array.find(f => f.name == field)
      ->Option.map(DcbScopeInference.tagKeyOf)
      ->Option.flatMap(
        key =>
          payload->Array.includes(key)
            ? Some({
                sliceName: s.sliceName,
                message: `@noDcbTag ${field} is what inference derives without it — ${s.sliceName} decides nothing by ${key}, so it stays out of the query anyway. The annotation is redundant and can be removed.`,
              })
            : None,
      )
    )
  })

/**
Checks each `@crossPartition` a slice writes on a consumed arm it does not produce.

- **Contradiction** — the marked key is not the slice's partition. A slice reads
  another entity's key across partitions by the slice graph, or by `@crossPartition`
  on the event that writes it; a marker on one consumed arm cannot say it.
- **Redundant** — the slice reads the arm by its partition anyway: every writer
  stores the event under that key, or the boundary already reads the key across
  partitions.

A slice whose partition did not resolve is skipped; the derivation reports it.
*/
let validateCrossPartitionArms = (
  ~shapes: array<DcbScopeInference.sliceShape>,
  ~inferred: DcbScopeInference.derived,
): scopeInferenceIssues => {
  let contradictions: array<validationError> = []
  let redundancies: array<validationError> = []
  shapes->Array.forEach(s =>
    inferred.partitionBySlice
    ->Dict.get(s.sliceName)
    ->Option.forEach(partition => {
      let stored =
        s
        ->DcbScopeInference.armsStoredElsewhere(
          shapes,
          ~key=partition,
          ~partitionBySlice=inferred.partitionBySlice,
        )
        ->Array.map(e => e.eventType)
      s
      ->DcbScopeInference.foreignArms
      ->Array.forEach(
        e =>
          e
          ->DcbScopeInference.markedKeys
          ->Array.forEach(
            k =>
              if k != partition {
                contradictions->Array.push(
                  refused(
                    ScopeContradiction({
                      slice: s.sliceName,
                      eventType: e.eventType,
                      marked: k,
                      partition,
                    }),
                  ),
                )
              } else if inferred.crossPartitionTagKeys->Array.includes(k) {
                redundancies->Array.push({
                  sliceName: s.sliceName,
                  message: `${e.eventType} marks ${k} @crossPartition, which the boundary already reads across partitions — the marker is redundant and can be removed.`,
                })
              } else if !(stored->Array.includes(e.eventType)) {
                redundancies->Array.push({
                  sliceName: s.sliceName,
                  message: `${e.eventType} marks ${k} @crossPartition, but its writers store it under ${k}, so ${s.sliceName} reads it in its own partition — the marker is redundant and can be removed.`,
                })
              },
          ),
      )
    })
  )
  {contradictions, redundancies, overrides: []}
}

/**
Checks each type a slice reads whole (`@readWhole`) has a writer among the boundary's slices. Only
a slice's append tags an event by its kind, so a type written elsewhere (an aggregate, another
boundary) never carries the tag, and the whole read finds none of it. Each finding stops the start.
*/
let validateWholeReads = (~shapes: array<DcbScopeInference.sliceShape>): array<validationError> =>
  shapes->Array.flatMap(s =>
    s
    ->DcbScopeInference.wholeTypesOf
    ->Array.filterMap(eventType =>
      shapes->DcbScopeInference.producersOf(eventType) == []
        ? Some(refused(WholeReadUnwritten({slice: s.sliceName, eventType})))
        : None
    )
  )
