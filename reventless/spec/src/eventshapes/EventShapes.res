/***
The stored shape of each event type of a plugin's logs, as its `event-shapes.json`
records it, and whether events stored under one shape are read by code of another.

A shape is what is stored: the field names after any pin (`@as`), their types and
whether they may be absent, read off the sury schema. Beside it: the event type's
version, its tag keys and its partition key, which the JSON alone does not show, and
the shapes of its old versions. Comparing two records says what a change does to
events a deployment holds; it never looks at a value.
*/

// ── Shapes ──────────────────────────────────────────────────────────────────

let str = JSON.Encode.string
let obj = (entries: array<(string, JSON.t)>) => entries->Dict.fromArray->JSON.Encode.object

external numberFormatName: S.numberFormat => string = "%identity"

/** A schema as stored, in a canonical form: sorted fields, no titles or
    descriptions, no rule a value type adds. */
let rec describe = (schema: S.t<unknown>): JSON.t =>
  // On this schema only: an optional field's marker sits on the member inside the wrapper.
  switch Pii.markerOf(schema) {
  | Some(_) => obj([("pii", describePlain(schema))])
  | None => describePlain(schema)
  }
and describePlain = (schema: S.t<unknown>): JSON.t =>
  switch schema {
  | String({const}) => obj([("const", str(const))])
  | String(_) => str("string")
  | Number({const}) => obj([("const", JSON.Encode.float(const))])
  | Number({format}) => str(format->numberFormatName == "int32" ? "int" : "number")
  | Number(_) => str("number")
  | Boolean({const}) => obj([("const", JSON.Encode.bool(const))])
  | Boolean(_) => str("boolean")
  | BigInt(_) => str("bigint")
  | Null(_) => str("null")
  | Undefined(_) => str("undefined")
  | NaN(_) => str("nan")
  | Unknown(_) => str("unknown")
  | Never(_) => str("never")
  | Symbol(_) | Function(_) | Instance(_) => str("other")
  | Ref({ref}) => obj([("ref", str(ref))])
  | Array({additionalItems: Schema(item)}) => obj([("array", describe(item))])
  | Array({items}) => obj([("tuple", items->Array.map(describe)->JSON.Encode.array)])
  | Object({properties, additionalItems: Schema(value)})
    if properties->Dict.keysToArray->Array.length == 0 =>
    obj([("dict", describe(value))])
  | Object({properties}) => obj([("object", fields(properties))])
  | AnyOf({anyOf}) =>
    let isUndefined = (m: S.t<unknown>) =>
      switch m {
      | Undefined(_) => true
      | _ => false
      }
    let isNull = (m: S.t<unknown>) =>
      switch m {
      | Null(_) => true
      | _ => false
      }
    let rest = anyOf->Array.filter(m => !isUndefined(m) && !isNull(m))
    let inner = switch rest {
    | [single] => describe(single)
    | many => obj([("anyOf", many->Array.map(describe)->JSON.Encode.array)])
    }
    let inner = anyOf->Array.some(isNull) ? obj([("nullable", inner)]) : inner
    anyOf->Array.some(isUndefined) ? obj([("optional", inner)]) : inner
  }
and fields = (properties: dict<S.t<unknown>>): JSON.t =>
  properties
  ->Dict.toArray
  ->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
  ->Array.map(((name, field)) => (name, describe(field)))
  ->obj

/** Each case of an event type, by its stored name, with the shape of its details
    (`"none"` for a case without details). The compiler refuses two cases, or two
    fields, under one stored name. */
let cases = (eventSchema: S.t<unknown>): array<(string, JSON.t)> => {
  let caseOf = (arm: S.t<unknown>) =>
    switch arm {
    | Object({properties}) =>
      switch properties->Dict.get("TAG") {
      | Some(String({const: name})) =>
        let details = properties->Dict.toArray->Array.filter(((k, _)) => k != "TAG")
        Some((name, obj([("object", details->Dict.fromArray->fields)])))
      | _ => None
      }
    | String({const: name}) => Some((name, str("none")))
    | _ => None
    }
  switch eventSchema {
  | AnyOf({anyOf}) => anyOf->Array.filterMap(caseOf)
  | arm => arm->caseOf->Option.mapOr([], c => [c])
  }
}

// ── The record ──────────────────────────────────────────────────────────────

/** One event type as a log stores it. */
@schema
type eventShape = {
  version: int,
  shape: JSON.t,
  tagKeys: array<string>,
  partition?: string,
  /** The shapes of its old versions, by number. */
  old?: dict<JSON.t>,
  /** Raised when an upcast is corrected: what was read through it before is not trusted. */
  corrected?: int,
}

/** A plugin's logs: the slices' shared log, and one per aggregate (`aggregate:<Name>`). */
@schema
type file = {
  /** Built on a framework that reads versions, so a stamped event is not misread. */
  readsVersions: bool,
  logs: dict<dict<eventShape>>,
  /** Versions given up on purpose, as `ProductAdded (slices): 2 to 3`: no upcast leads from
      them any more, and only a deployment that is not production may have stored them. */
  givenUp?: array<string>,
}

/** The line that gives up versions `from` to `to_` of an event type in a log. */
let givenUpLine = (~log, ~eventType, ~from, ~to_) =>
  `${eventType} (${log}): ${from->Int.toString} to ${to_->Int.toString}`

/** Whether `version` of an event type was given up on purpose. */
let isGivenUp = (file: file, ~log, ~eventType, ~version) =>
  file.givenUp
  ->Option.getOr([])
  ->Array.some(line =>
    switch line->String.split(": ") {
    | [head, range] if head == `${eventType} (${log})` =>
      switch range->String.split(" to ")->Array.map(n => Int.fromString(n)) {
      | [Some(from), Some(to_)] => version >= from && version <= to_
      | _ => false
      }
    | _ => false
    }
  )

let slicesLog = "slices"
let aggregateLog = (name: string) => `aggregate:${name}`

let sortedDict = (entries: array<(string, 'a)>): dict<'a> =>
  entries->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))->Dict.fromArray

let unique = (xs: array<string>): array<string> =>
  xs->Array.reduce([], (acc, x) => acc->Array.includes(x) ? acc : acc->Array.concat([x]))

/** What one event type's versions say: its current version, the shapes of the old
    ones, and its `corrected` number. A type without old versions is version 1. */
type versions = {current: int, old: dict<JSON.t>, corrected?: int}

let shapeOf = (
  ~versions: option<versions>,
  ~tagKeys: array<string>,
  ~partition: option<string>,
  shape: JSON.t,
): eventShape => {
  version: versions->Option.mapOr(1, v => v.current),
  shape,
  tagKeys: tagKeys->unique->Array.toSorted(String.compare),
  ?partition,
  old: ?(versions->Option.flatMap(v => v.old->Dict.keysToArray == [] ? None : Some(v.old))),
  corrected: ?(
    versions->Option.flatMap(v => v.corrected->Option.flatMap(c => c > 0 ? Some(c) : None))
  ),
}

/** What a plugin's lists of old versions say, as `ofPlugin` asks for it. */
let versionsFrom = (lists: array<EventVersions.t>) =>
  (~log: string, ~eventType: string): option<versions> =>
    lists
    ->Array.find(l => EventVersions.logKey(l.source) == log && l.eventType == eventType)
    ->Option.map(l => {
      current: l.current,
      old: l.versions
      ->Array.filterMap(v =>
        v.schema
        ->cases
        ->Array.find(((name, _)) => name == eventType)
        ->Option.map(((_, shape)) => (v.number->Int.toString, shape))
      )
      ->Dict.fromArray,
      corrected: l.corrected,
    })

/** The record for a plugin: its slices' log and its aggregates'. `versionsOf` answers
    for a log and an event type. */
let ofPlugin = (
  ~slices: array<DcbTag.sliceSchemas>,
  ~aggregates: array<(string, S.t<unknown>)>,
  ~versionsOf: (~log: string, ~eventType: string) => option<versions>=(
    ~log as _,
    ~eventType as _,
  ) => None,
): file => {
  let slicesLogShapes = switch slices {
  | [] => []
  | _ =>
    // The tags stored events carry, as their schemas annotate them.
    let tagKeys =
      slices
      ->Array.map(s => s.eventSchema->DcbTag.extractTagKeysByEventType)
      ->DcbTag.mergeTagKeysByEventType
    let partitions = DcbScopeInference.resolvePartitions(
      slices->Array.map(DcbTag.sliceShape),
    ).partitionBySlice
    let byType: dict<(JSON.t, array<string>)> = Dict.make()
    slices->Array.forEach(s =>
      s.eventSchema
      ->cases
      ->Array.forEach(((eventType, shape)) => {
        let writers = byType->Dict.get(eventType)->Option.mapOr([], ((_, w)) => w)
        let partition = partitions->Dict.get(s.name)->Option.mapOr([], p => [p])
        byType->Dict.set(eventType, (shape, writers->Array.concat(partition)->unique))
      })
    )
    [
      (
        slicesLog,
        byType
        ->Dict.toArray
        ->Array.map(((eventType, (shape, partitions))) => (
          eventType,
          shapeOf(
            ~versions=versionsOf(~log=slicesLog, ~eventType),
            ~tagKeys=tagKeys->Dict.get(eventType)->Option.getOr([]),
            ~partition=switch partitions->Array.toSorted(String.compare) {
            | [] => None
            | keys => Some(keys->Array.join(","))
            },
            shape,
          ),
        ))
        ->sortedDict,
      ),
    ]
  }
  let aggregateLogs = aggregates->Array.map(((name, eventSchema)) => {
    let log = aggregateLog(name)
    (
      log,
      eventSchema
      ->cases
      ->Array.map(((eventType, shape)) => (
        eventType,
        shapeOf(~versions=versionsOf(~log, ~eventType), ~tagKeys=[], ~partition=None, shape),
      ))
      ->sortedDict,
    )
  })
  {readsVersions: true, logs: slicesLogShapes->Array.concat(aggregateLogs)->sortedDict}
}

/** The record as the file holds it: two-space JSON, keys in a stable order. */
let print = (file: file): string => file->Util_Sury.toJsonString(fileSchema, ~space=2) ++ "\n"

let parse = (text: string): result<file, string> =>
  switch text->Util_Sury.fromJsonString(fileSchema) {
  | file => Ok(file)
  | exception exn => Error(exn->Util_Sury.exnMessage)
  }

// ── Findings ─────────────────────────────────────────────────────────────────

let field = (json: JSON.t, key: string): option<JSON.t> =>
  json->JSON.Decode.object->Option.flatMap(d => d->Dict.get(key))

/** Whether two shapes are the same. Not `==`, which takes an object's `TAG` for a
    variant's tag and finds two equal shapes of a case with fields different. */
let rec sameShape = (a: JSON.t, b: JSON.t): bool =>
  switch (a, b) {
  | (Object(a), Object(b)) =>
    a->Dict.keysToArray->Array.length == b->Dict.keysToArray->Array.length &&
      a
      ->Dict.toArray
      ->Array.every(((key, x)) => b->Dict.get(key)->Option.mapOr(false, y => sameShape(x, y)))
  | (Array(a), Array(b)) =>
    a->Array.length == b->Array.length &&
      a->Array.everyWithIndex((x, i) => b->Array.get(i)->Option.mapOr(false, y => sameShape(x, y)))
  | _ => a == b
  }

/** How a stored shape fits a newer one, as the reasons it does not: a field removed,
    retyped, newly required or newly personal. A field may be added if it is optional,
    a required one may become optional, and a union may gain members: events stored
    before read through all of these. */
let rec misfits = (~path: string, kept: JSON.t, current: JSON.t): array<string> => {
  let at = name => path == "" ? name : `${path}.${name}`
  let here = path == "" ? "the details" : path
  if sameShape(kept, current) {
    []
  } else {
    switch (kept->field("pii"), current->field("pii")) {
    | (None, Some(_)) => [`${here} newly marked @pii`]
    | (Some(_), None) => [`${here} no longer marked @pii`]
    | (Some(k), Some(c)) => misfits(~path, k, c)
    | (None, None) =>
      switch (kept->field("optional"), current->field("optional")) {
      | (Some(k), Some(c)) => misfits(~path, k, c)
      | (None, Some(c)) => misfits(~path, kept, c)
      | (Some(_), None) => [`${here} now required`]
      | (None, None) =>
        let inner = key => (kept->field(key), current->field(key))
        switch (inner("object"), inner("array"), inner("dict"), inner("nullable"), inner("anyOf")) {
        | ((Some(Object(k)), Some(Object(c))), _, _, _, _) =>
          let removedOrChanged =
            k
            ->Dict.toArray
            ->Array.flatMap(((name, kf)) =>
              switch c->Dict.get(name) {
              | None => [`${at(name)} removed`]
              | Some(cf) => misfits(~path=at(name), kf, cf)
              }
            )
          let added =
            c
            ->Dict.toArray
            ->Array.filterMap(((name, cf)) =>
              switch (k->Dict.get(name), cf->field("optional")) {
              | (None, None) => Some(`${at(name)} added as required`)
              | _ => None
              }
            )
          removedOrChanged->Array.concat(added)
        | (_, (Some(k), Some(c)), _, _, _) | (_, _, (Some(k), Some(c)), _, _) =>
          misfits(~path=`${here}[]`, k, c)
        | (_, _, _, (Some(k), Some(c)), _) => misfits(~path, k, c)
        | (_, _, _, (None, Some(c)), _) => misfits(~path, kept, c)
        | (_, _, _, _, (Some(Array(k)), Some(Array(c)))) =>
          // Every stored member must still be one; new members are fine.
          k->Array.every(m => c->Array.some(n => sameShape(n, m))) ? [] : [`${here} lost a case`]
        | (_, _, _, _, (None, Some(Array(c)))) if c->Array.some(n => sameShape(n, kept)) => []
        | (_, _, _, _, (Some(Array(k)), None)) if k->Array.some(m => sameShape(m, current)) => [
            `${here} lost a case`,
          ]
        | _ => [`${here} changed type`]
        }
      }
    }
  }
}

let describeShape = (shape: JSON.t): string =>
  switch shape->field("object")->Option.flatMap(JSON.Decode.object) {
  | Some(fields) => `{${fields->Dict.keysToArray->Array.join(", ")}}`
  | None => shape->JSON.stringify
  }

/** Why code recorded as `current` cannot read the events a deployment recorded as
    `kept` holds: one sentence per event type, naming it and its fields, never a value.
    `where` names the deployment ("production holds"). */
let unreadable = (~where: string, ~kept: file, ~current: file, ~production: bool=true): array<
  string,
> =>
  kept.logs
  ->Dict.toArray
  ->Array.flatMap(((log, keptTypes)) => {
    let currentTypes = current.logs->Dict.get(log)->Option.getOr(Dict.make())
    keptTypes
    ->Dict.toArray
    ->Array.flatMap(((eventType, k)) => {
      let says = what =>
        `${eventType} (${log}): ${where} version ${k.version->Int.toString} ${describeShape(
            k.shape,
          )}; ${what}`
      switch currentTypes->Dict.get(eventType) {
      // Nothing reads a type no slice produces any more, nor the log of an aggregate
      // that is gone.
      | None if log == slicesLog || current.logs->Dict.get(log)->Option.isNone => []
      | None => [says("this code has no such event, and the aggregate replays every event")]
      | Some(c) =>
        let byVersion = if c.version == k.version {
          switch misfits(~path="", k.shape, c.shape) {
          | [] => []
          | reasons => [
              says(
                `this code changed it at the same version (${reasons->Array.join(
                    ", ",
                  )}). Pin the stored names, or add an upcast from version ${k.version->Int.toString}`,
              ),
            ]
          }
        } else if c.version < k.version {
          [says(`this code is older: it has version ${c.version->Int.toString}`)]
        } else {
          switch c.old->Option.flatMap(o => o->Dict.get(k.version->Int.toString)) {
          // Given up on purpose: a deployment other than production that stored it is reset.
          | None if !production && current->isGivenUp(~log, ~eventType, ~version=k.version) => []
          | None => [says(`this code has no upcast from version ${k.version->Int.toString}`)]
          | Some(oldShape) =>
            switch misfits(~path="", k.shape, oldShape) {
            | [] => []
            | reasons => [
                says(
                  `its versions file describes version ${k.version->Int.toString} otherwise (${reasons->Array.join(
                      ", ",
                    )})`,
                ),
              ]
            }
          }
        }
        let keptFields =
          k.shape->field("object")->Option.flatMap(JSON.Decode.object)->Option.getOr(Dict.make())
        let lostTags = k.tagKeys->Array.filter(key => !(c.tagKeys->Array.includes(key)))
        let tagsOnOld =
          c.tagKeys->Array.filter(
            key => !(k.tagKeys->Array.includes(key)) && keptFields->Dict.get(key)->Option.isSome,
          )
        let byTags =
          (
            lostTags == []
              ? []
              : [
                  says(
                    `this code no longer tags it ${lostTags->Array.join(
                        ", ",
                      )}: stored events keep their tags and would not be found`,
                  ),
                ]
          )->Array.concat(
            tagsOnOld == []
              ? []
              : [
                  says(
                    `this code tags ${tagsOnOld->Array.join(
                        ", ",
                      )}, which stored events carry untagged`,
                  ),
                ],
          )
        let byPartition =
          k.partition != c.partition
            ? [
                says(
                  `this code stores it under ${c.partition->Option.getOr(
                      "no partition",
                    )}, not ${k.partition->Option.getOr(
                      "no partition",
                    )}: stored events would not be found`,
                ),
              ]
            : []
        byVersion->Array.concat(byTags)->Array.concat(byPartition)
      }
    })
  })

/** Whether the record `current` holds every event type `committed` holds, as it holds
    it: a stale file is refreshed, never edited by hand. */
let stale = (~committed: file, ~current: file): bool => print(committed) != print(current)

// ── What a log was started with ─────────────────────────────────────────────

/** A start of code recorded as `current` on logs that were last started with
    `logged`: the record to keep from now on, or why the logs hold events this code
    cannot read. Event types the code no longer has stay in the record, so one that
    comes back is compared with what was stored. */
let start = (~logged: file, ~current: file, ~where: string): result<file, array<string>> =>
  switch unreadable(~where, ~kept=logged, ~current) {
  | [] =>
    let logs =
      logged.logs
      ->Dict.toArray
      ->Array.map(((log, types)) => {
        let now = current.logs->Dict.get(log)->Option.getOr(Dict.make())
        (
          log,
          types
          ->Dict.toArray
          ->Array.filter(((eventType, _)) => now->Dict.get(eventType)->Option.isNone)
          ->Array.concat(now->Dict.toArray)
          ->sortedDict,
        )
      })
      ->Array.concat(
        current.logs
        ->Dict.toArray
        ->Array.filter(((log, _)) => logged.logs->Dict.get(log)->Option.isNone),
      )
      ->sortedDict
    Ok({...current, logs})
  | findings => Error(findings)
  }

/** The event types whose `corrected` number rose from `committed` to `current`: what was
    built from them through the wrong upcast (views, work items) is not to be trusted. */
let corrections = (~committed: file, ~current: file): array<string> =>
  current.logs
  ->Dict.toArray
  ->Array.flatMap(((log, types)) =>
    types
    ->Dict.toArray
    ->Array.filterMap(((eventType, c)) => {
      let was =
        committed.logs
        ->Dict.get(log)
        ->Option.flatMap(t => t->Dict.get(eventType))
        ->Option.flatMap(k => k.corrected)
        ->Option.getOr(0)
      c.corrected->Option.getOr(0) > was ? Some(`${eventType} (${log})`) : None
    })
  )
