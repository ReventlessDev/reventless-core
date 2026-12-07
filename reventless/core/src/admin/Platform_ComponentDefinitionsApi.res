// SDL types and JSON encoder for the Platform_ComponentDefinitions GraphQL query.
// Shared between the in-memory adapter (which resolves from an in-process store)
// and the AWS adapter (which resolves from the Plugin read model). Keeping both
// adapters byte-identical guarantees a single client query string works against
// both.
//
// The component-level types below are shared with `Platform_PluginStructuresApi`,
// which serves the same components unfiltered to developer tooling. They are
// declared here because this is where their encoders live; the two queries differ
// in WHICH components they return and what the entry carries around them, never in
// how one component is shaped.

open Reventless.Plugin

// Component-level SDL. Every field a leaf encoder below emits is declared here:
// a field the resolver returns but the SDL omits is unreachable (GraphQL rejects
// selecting it), which is how `chapter` and `externalSystem` stayed invisible to
// consumers long after they were being encoded.
let sdlTypes: array<string> = [
  `type Platform_FieldReference {\n  fieldName: String!\n  entity: String!\n  plugin: String\n}`,
  `type Platform_CommandDef {\n  name: String!\n  schema: String!\n  level: String!\n  aggregateIdField: String\n  mutationField: String!\n  references: [Platform_FieldReference!]!\n  allowedStates: [String!]\n  targetState: String\n  allowedStatesSource: String\n  apiExposed: Boolean\n  requiredAccess: [String!]\n  ownerField: String\n}`,
  `type Platform_EventDef {\n  name: String!\n  schema: String!\n  references: [Platform_FieldReference!]!\n}`,
  // Same fields as Platform_EventDef, kept a distinct type because a refusal is not
  // a fact: a caller selecting `errors` is asking what a command can be rejected
  // with, and the two lists must stay independently evolvable.
  `type Platform_ErrorDef {\n  name: String!\n  schema: String!\n  references: [Platform_FieldReference!]!\n}`,
  `type Platform_WriteSideDef {\n  name: String!\n  commands: [Platform_CommandDef!]!\n  linkedViews: [String!]!\n  consistencyRead: String\n  producedEventTypes: [String!]!\n  consumedEventTypes: [String!]!\n  events: [Platform_EventDef!]!\n  errors: [Platform_ErrorDef!]!\n  chapter: String\n}`,
  // `singleQueryField` / `idField` / `idFieldSource` are nullable, not `String!`:
  // structures persisted before the fields existed decode as `None`, a hand-rolled
  // def may decline to state them, and a state whose key cannot be resolved has no
  // `idField` to report.
  `type Platform_ReadSideDef {\n  name: String!\n  queryField: String!\n  schema: String!\n  consumedEventTypes: [String!]!\n  linkedWriteSide: [String!]!\n  labelField: String!\n  searchableFields: [String!]!\n  labelFieldSource: String\n  lifecycleField: String\n  visibility: String\n  chapter: String\n  singleQueryField: String\n  plural: String\n  pluralSource: String\n  idField: String\n  idFieldSource: String\n  requiredAccess: [String!]\n  ownerField: String\n  retiredField: String\n  retiredValues: [String!]\n  namedWhenRetired: Boolean!\n}`,
  `type Platform_AutomationSliceDef {\n  name: String!\n  consumedEventTypes: [String!]!\n  producedCommandTypes: [String!]!\n  targetName: String\n  chapter: String\n  schedule: String\n  worksThrough: String\n  rowsWhere: [String!]\n}`,
  `type Platform_OutboundTranslationSliceDef {\n  name: String!\n  consumedEventTypes: [String!]!\n  inboundCommandTypes: [String!]!\n  targetName: String\n  externalSystem: String\n  chapter: String\n  consumedSources: [String!]\n}`,
  `type Platform_InboundTranslationSliceDef {\n  name: String!\n  commandTypes: [String!]!\n  targetName: String\n  externalSystem: String\n  chapter: String\n}`,
  // The subscriber's half of the port's translation table — see `handledEventDef`.
  `type Platform_HandledEventDef {\n  name: String!\n  toCommandTypes: [String!]!\n}`,
  // Its command-direction mirror — see `issuedCommandDef`.
  `type Platform_IssuedCommandDef {\n  name: String!\n  fromEventTypes: [String!]!\n}`,
  `type Platform_ExtensionDef {\n  name: String!\n  delegateNames: [String!]!\n  eventTypes: [String!]!\n  commandTypes: [String!]!\n  handledEvents: [Platform_HandledEventDef!]\n  issuedCommands: [Platform_IssuedCommandDef!]\n}`,
  // `internalQueryables` is the complement of the `readModels` / `stateViewSlices`
  // filter, not an addition to either: it carries exactly the components the
  // filter removed. A consumer enumerating surfaces reads the two filtered lists
  // and is structurally unable to turn an Internal view into a page; a consumer
  // resolving a reference target reads all three. Keeping it a separate field is
  // what makes that separation structural rather than a filter every enumeration
  // site has to remember.
  `type Platform_ComponentDefinitionEntry {\n  pluginId: String!\n  readModels: [Platform_ReadSideDef!]!\n  stateViewSlices: [Platform_ReadSideDef!]!\n  internalQueryables: [Platform_ReadSideDef!]!\n  stateChangeSlices: [Platform_WriteSideDef!]!\n  aggregates: [Platform_WriteSideDef!]!\n  automationSlices: [Platform_AutomationSliceDef!]!\n  outboundTranslationSlices: [Platform_OutboundTranslationSliceDef!]!\n  inboundTranslationSlices: [Platform_InboundTranslationSliceDef!]!\n  extensions: [Platform_ExtensionDef!]!\n  quantities: [Platform_QuantityDef!]\n  values: [Platform_ValueDef!]\n}`,
  // A quantity the plugin's fields measure or price, with its units' factors, so a
  // page converts between units. A field names only the quantity and the unit.
  // Nullable on the entry, as a structure written before it cannot say.
  `type Platform_QuantityUnitDef {\n  code: String!\n  factor: Float!\n  words: String!\n  plural: String!\n}`,
  // What a quantity is held over time, where it is one: energy is power held for
  // a duration. Null on every other quantity.
  `type Platform_QuantityOverTimeDef {\n  quantity: String!\n  seconds: Float!\n}`,
  `type Platform_QuantityDef {\n  name: String!\n  adds: Boolean!\n  units: [Platform_QuantityUnitDef!]!\n  overTime: Platform_QuantityOverTimeDef\n}`,
  // A value type the plugin's fields are of: its base, its rules as data and its
  // English words, so a page applies the rules and names the type; another
  // language is the deployment's catalogue's, `valueType.<name>`. One rule per
  // entry; `kind` says which of the other fields it fills.
  `type Platform_ValueRuleDef {\n  kind: String!\n  pattern: String\n  min: Float\n  max: Float\n  codes: [String!]\n  normalize: [String!]\n  check: String\n}`,
  `type Platform_ValueWordsDef {\n  language: String!\n  one: String!\n  other: String!\n}`,
  `type Platform_ValueDef {\n  name: String!\n  base: String!\n  rules: [Platform_ValueRuleDef!]!\n  sample: String!\n  words: [Platform_ValueWordsDef!]!\n  personal: Boolean!\n}`,
]

let sdlQueryField: string = `  Platform_ComponentDefinitions: [Platform_ComponentDefinitionEntry!]!`

let encodeStrings = (ss: array<string>): JSON.t =>
  ss->Array.map(JSON.Encode.string)->JSON.Encode.array

let encodeQuantityDef = (q: Reventless.Quantity.def): JSON.t =>
  [
    ("name", JSON.Encode.string(q.name)),
    ("adds", JSON.Encode.bool(q.adds)),
    (
      "units",
      q.units
      ->Array.map(u =>
        Dict.fromArray([
          ("code", JSON.Encode.string(u.code)),
          ("factor", JSON.Encode.float(u.factor)),
          ("words", JSON.Encode.string(u.words)),
          ("plural", JSON.Encode.string(u.plural)),
        ])->JSON.Encode.object
      )
      ->JSON.Encode.array,
    ),
  ]
  // Only where there is one, so a quantity that is not another held over time
  // reads as it did before.
  ->Array.concat(
    switch q.overTime {
    | Some({quantity, seconds}) => [
        (
          "overTime",
          Dict.fromArray([
            ("quantity", JSON.Encode.string(quantity)),
            ("seconds", JSON.Encode.float(seconds)),
          ])->JSON.Encode.object,
        ),
      ]
    | None => []
    },
  )
  ->Dict.fromArray
  ->JSON.Encode.object

let encodeQuantities = (qs: option<array<Reventless.Quantity.def>>): JSON.t =>
  qs->Option.mapOr(JSON.Encode.null, qs => qs->Array.map(encodeQuantityDef)->JSON.Encode.array)

let encodeValueRule = (rule: Reventless.ValueRule.rule): JSON.t => {
  let kind = ("kind", JSON.Encode.string(Reventless.ValueRule.kindOf(rule)))
  let strings = ss => ss->Array.map(JSON.Encode.string)->JSON.Encode.array
  let bound = (key, n) => n->Option.map(n => (key, JSON.Encode.float(n)))
  switch rule {
  | Pattern(p) => [kind, ("pattern", JSON.Encode.string(p))]
  | Length({?min, ?max}) =>
    [
      Some(kind),
      bound("min", min->Option.map(Int.toFloat)),
      bound("max", max->Option.map(Int.toFloat)),
    ]->Array.filterMap(x => x)
  | Range({?min, ?max}) =>
    [Some(kind), bound("min", min), bound("max", max)]->Array.filterMap(x => x)
  | Codes(codes) => [kind, ("codes", strings(codes))]
  | Normalize(kinds) => [
      kind,
      ("normalize", kinds->Array.map(Reventless.ValueRule.normalizeName)->strings),
    ]
  | Check(c) => [kind, ("check", JSON.Encode.string(Reventless.ValueRule.checksumName(c)))]
  }
  ->Dict.fromArray
  ->JSON.Encode.object
}

let encodeValueDef = (v: Reventless.Value.def): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(v.name)),
    ("base", JSON.Encode.string(Reventless.ValueRule.baseName(v.base))),
    ("rules", v.rules->Array.map(encodeValueRule)->JSON.Encode.array),
    // As written: a text as itself, a number in its digits.
    (
      "sample",
      JSON.Encode.string(
        switch v.sample {
        | String(s) => s
        | other => other->JSON.stringify
        },
      ),
    ),
    (
      "words",
      v.words
      ->Option.getOr(Dict.make())
      ->Dict.toArray
      ->Array.toSorted(((a, _), (b, _)) => String.compare(a, b))
      ->Array.map(((language, w: Reventless.Semantic.words)) =>
        Dict.fromArray([
          ("language", JSON.Encode.string(language)),
          ("one", JSON.Encode.string(w.one)),
          ("other", JSON.Encode.string(w.other)),
        ])->JSON.Encode.object
      )
      ->JSON.Encode.array,
    ),
    ("personal", JSON.Encode.bool(v.personal == Some(true))),
  ])->JSON.Encode.object

let encodeValues = (vs: option<array<Reventless.Value.def>>): JSON.t =>
  vs->Option.mapOr(JSON.Encode.null, vs => vs->Array.map(encodeValueDef)->JSON.Encode.array)

let encodeFieldReference = (r: fieldReference): JSON.t =>
  Dict.fromArray([
    ("fieldName", JSON.Encode.string(r.fieldName)),
    ("entity", JSON.Encode.string(r.entity)),
    ("plugin", r.plugin->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
  ])->JSON.Encode.object

let encodeCommandDef = (c: commandDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(c.name)),
    ("schema", JSON.Encode.string(c.schema)),
    ("level", JSON.Encode.string((c.level :> string))),
    ("aggregateIdField", c.aggregateIdField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("mutationField", JSON.Encode.string(c.mutationField)),
    ("references", c.references->Array.map(encodeFieldReference)->JSON.Encode.array),
    ("allowedStates", c.allowedStates->Option.mapOr(JSON.Encode.null, encodeStrings)),
    ("targetState", c.targetState->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    (
      "allowedStatesSource",
      c.allowedStatesSource->Option.mapOr(JSON.Encode.null, JSON.Encode.string),
    ),
    ("apiExposed", c.apiExposed->Option.mapOr(JSON.Encode.null, JSON.Encode.bool)),
    // Null, not `[]`: a rule asking for nothing checkable and a def written
    // before the field existed are the same answer to a client — "no key gates
    // this" — and neither should read as "gated by an empty set".
    ("requiredAccess", c.requiredAccess->Option.mapOr(JSON.Encode.null, encodeStrings)),
    ("ownerField", c.ownerField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
  ])->JSON.Encode.object

// Internal ReadModels / StateViewSlices are carried in pluginStructure for developer
// tooling but must stay out of the deployed AutoUI — the menu, drill-down pages and
// read-side defs are all derived from this response, so filter them here.
//
// Hidden from the menu is not the same question as denied as a reference target: a
// denormalised lookup view is precisely the thing an author wants referenceable but
// not navigable. The filtered lists answer the first question, `internalQueryables`
// (below) answers the second. Neither is a security boundary — an Internal view
// keeps its resolver and stays queryable, so naming it here publishes a fact the
// caller is already entitled to.
let isPublicReadSide = (q: readSideDef): bool =>
  switch q.visibility {
  | Some(Internal) => false
  | _ => true
  }

let encodeReadSideDef = (r: readSideDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(r.name)),
    ("queryField", JSON.Encode.string(r.queryField)),
    ("schema", JSON.Encode.string(r.schema)),
    ("consumedEventTypes", encodeStrings(r.consumedEventTypes)),
    ("linkedWriteSide", encodeStrings(r.linkedWriteSide)),
    ("labelField", JSON.Encode.string(r.labelField)),
    ("searchableFields", encodeStrings(r.searchableFields)),
    ("labelFieldSource", r.labelFieldSource->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("lifecycleField", r.lifecycleField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    // Carried rather than only filtered on: a tooling consumer reading the
    // unfiltered structure needs to know WHICH components are Internal, and a
    // consumer of the filtered query reads null here because nothing Internal
    // survives the filter anyway.
    (
      "visibility",
      r.visibility->Option.mapOr(JSON.Encode.null, v => JSON.Encode.string((v :> string))),
    ),
    ("chapter", r.chapter->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("singleQueryField", r.singleQueryField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("plural", r.plural->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("pluralSource", r.pluralSource->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("idField", r.idField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("idFieldSource", r.idFieldSource->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("requiredAccess", r.requiredAccess->Option.mapOr(JSON.Encode.null, encodeStrings)),
    ("ownerField", r.ownerField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("retiredField", r.retiredField->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("retiredValues", r.retiredValues->Option.mapOr(JSON.Encode.null, encodeStrings)),
    ("namedWhenRetired", JSON.Encode.bool(r.namedWhenRetired->Option.getOr(false))),
  ])->JSON.Encode.object

let encodeEventDef = (e: eventDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(e.name)),
    ("schema", JSON.Encode.string(e.schema)),
    ("references", e.references->Array.map(encodeFieldReference)->JSON.Encode.array),
  ])->JSON.Encode.object

let encodeErrorDef = (e: errorDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(e.name)),
    ("schema", JSON.Encode.string(e.schema)),
    ("references", e.references->Array.map(encodeFieldReference)->JSON.Encode.array),
  ])->JSON.Encode.object

let encodeWriteSideDef = (w: writeSideDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(w.name)),
    ("commands", w.commands->Array.map(encodeCommandDef)->JSON.Encode.array),
    ("linkedViews", encodeStrings(w.linkedViews)),
    ("consistencyRead", w.consistencyRead->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("producedEventTypes", encodeStrings(w.producedEventTypes)),
    ("consumedEventTypes", encodeStrings(w.consumedEventTypes)),
    // Phase 6.3: emitted-event field schemas (None → [] on the wire).
    ("events", w.events->Array.map(encodeEventDef)->JSON.Encode.array),
    // Declared errors — the refusals a caller has to handle. `[]` is the honest
    // answer for a component that declares none; the structure is re-derived on
    // every build, so it never stands in for "cannot say".
    ("errors", w.errors->Array.map(encodeErrorDef)->JSON.Encode.array),
    ("chapter", w.chapter->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
  ])->JSON.Encode.object

let encodeAutomationSliceDef = (a: automationSliceDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(a.name)),
    ("consumedEventTypes", encodeStrings(a.consumedEventTypes)),
    ("producedCommandTypes", encodeStrings(a.producedCommandTypes)),
    // Routing target — the plugin this slice's commands are dispatched to. It is
    // what turns a slice into a cross-plugin edge, so a graph consumer needs it
    // from the structure rather than from the deploy-time inspector sync.
    ("targetName", JSON.Encode.string(a.targetName)),
    ("chapter", a.chapter->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    // The declared time, as its JSON text; null for an automation started by events only.
    ("schedule", a.schedule->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    // The view it works through, and the indexed fields an item's rows are matched on.
    ("worksThrough", a.worksThrough->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("rowsWhere", a.rowsWhere->Option.mapOr(JSON.Encode.null, encodeStrings)),
  ])->JSON.Encode.object

let encodeOutboundTranslationSliceDef = (o: outboundTranslationSliceDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(o.name)),
    ("consumedEventTypes", encodeStrings(o.consumedEventTypes)),
    ("inboundCommandTypes", encodeStrings(o.inboundCommandTypes)),
    ("targetName", o.targetName->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    // Foreign system this slice publishes to — lets a deployed-graph consumer draw
    // the external-system boundary box without workspace access. None → null.
    ("externalSystem", o.externalSystem->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("chapter", o.chapter->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    // Which topics this slice subscribes to, so a graph consumer can tell two
    // topics carrying an event of the same name apart. `[]` means this plugin's
    // own DCB log; null is a structure from before the field existed.
    ("consumedSources", o.consumedSources->Option.mapOr(JSON.Encode.null, encodeStrings)),
  ])->JSON.Encode.object

let encodeInboundTranslationSliceDef = (i: inboundTranslationSliceDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(i.name)),
    ("commandTypes", encodeStrings(i.commandTypes)),
    ("targetName", JSON.Encode.string(i.targetName)),
    // Foreign system this slice receives from — lets a deployed-graph consumer draw
    // the external-system boundary box without workspace access. None → null.
    ("externalSystem", i.externalSystem->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
    ("chapter", i.chapter->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
  ])->JSON.Encode.object

let encodeExtensionDef = (e: extensionDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(e.name)),
    ("delegateNames", encodeStrings(e.delegateNames)),
    ("eventTypes", encodeStrings(e.eventTypes)),
    ("commandTypes", encodeStrings(e.commandTypes)),
    (
      "handledEvents",
      e.handledEvents->Option.mapOr(JSON.Encode.null, handled =>
        handled
        ->Array.map(h =>
          Dict.fromArray([
            ("name", JSON.Encode.string(h.name)),
            ("toCommandTypes", encodeStrings(h.toCommandTypes)),
          ])->JSON.Encode.object
        )
        ->JSON.Encode.array
      ),
    ),
    (
      "issuedCommands",
      e.issuedCommands->Option.mapOr(JSON.Encode.null, issued =>
        issued
        ->Array.map(i =>
          Dict.fromArray([
            ("name", JSON.Encode.string(i.name)),
            ("fromEventTypes", encodeStrings(i.fromEventTypes)),
          ])->JSON.Encode.object
        )
        ->JSON.Encode.array
      ),
    ),
  ])->JSON.Encode.object

// `derived` is curation, not structure: it says which of the pages a shell
// builds across this plugin's views that shell may build. It therefore arrives
// as an argument rather than off `def` — nothing in a compiled plugin decides
// it, and the admin path, which curates nothing, passes none.
//
// Absent key ⇒ every kind, which is what an uncurated entry means and what
// every manifest written before the field says. A curated entry that wants none
// says so with `[]`, and the two are only distinguishable because the key is
// omitted rather than nulled.
let encodePluginStructureEntry = (
  ~pluginId: string,
  ~derived: option<array<string>>=?,
  def: pluginStructure,
): JSON.t => {
  let entry = Dict.fromArray([
    ("pluginId", JSON.Encode.string(Plugin.name(pluginId))),
    (
      "readModels",
      def.readModels
      ->Array.filter(isPublicReadSide)
      ->Array.map(encodeReadSideDef)
      ->JSON.Encode.array,
    ),
    (
      "stateViewSlices",
      def.stateViewSlices
      ->Array.filter(isPublicReadSide)
      ->Array.map(encodeReadSideDef)
      ->JSON.Encode.array,
    ),
    (
      "internalQueryables",
      Array.concat(def.readModels, def.stateViewSlices)
      ->Array.filter(q => !isPublicReadSide(q))
      ->Array.map(encodeReadSideDef)
      ->JSON.Encode.array,
    ),
    ("stateChangeSlices", def.stateChangeSlices->Array.map(encodeWriteSideDef)->JSON.Encode.array),
    ("aggregates", def.aggregates->Array.map(encodeWriteSideDef)->JSON.Encode.array),
    (
      "automationSlices",
      def.automationSlices->Array.map(encodeAutomationSliceDef)->JSON.Encode.array,
    ),
    (
      "outboundTranslationSlices",
      def.outboundTranslationSlices
      ->Array.map(encodeOutboundTranslationSliceDef)
      ->JSON.Encode.array,
    ),
    (
      "inboundTranslationSlices",
      def.inboundTranslationSlices
      ->Array.map(encodeInboundTranslationSliceDef)
      ->JSON.Encode.array,
    ),
    ("extensions", def.extensions->Array.map(encodeExtensionDef)->JSON.Encode.array),
    ("quantities", encodeQuantities(def.quantities)),
    ("values", encodeValues(def.values)),
  ])
  derived->Option.forEach(kinds =>
    entry->Dict.set("derivedPages", kinds->Array.map(JSON.Encode.string)->JSON.Encode.array)
  )
  entry->JSON.Encode.object
}
