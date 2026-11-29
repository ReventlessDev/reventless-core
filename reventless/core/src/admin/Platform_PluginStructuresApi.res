// SDL types and JSON encoder for the `Platform_PluginStructures` GraphQL query —
// the COMPLETE plugin structure, for developer tooling.
//
// Why this is a separate query rather than more fields on
// `Platform_ComponentDefinitions`: the two have different contracts, and the
// difference is not cosmetic.
//
//   Platform_ComponentDefinitions  the deployed AutoUI's menu, drill-down pages and
//                                  read-side defs. Internal ReadModels /
//                                  StateViewSlices are filtered OUT — showing them
//                                  would put components in an end user's menu that
//                                  the author marked as not-for-display.
//   Platform_PluginStructures      what the plugin actually IS. Nothing is filtered,
//                                  and the producer-side `extensionPoints` are
//                                  carried, because a tool drawing the domain graph
//                                  has to see every component and every cross-plugin
//                                  bridge or the graph it draws is a lie.
//
// Folding both into one field would mean either leaking Internal components into
// AutoUI or hiding them from tooling; there is no filter setting that is right for
// both. The component-level types are shared with `Platform_ComponentDefinitionsApi`
// (one component has one shape), so only the entry type and the two structure-level
// collections live here.
//
// Both adapters resolve this from the same persisted `pluginStructure`, so a single
// client query string works against a deployed platform and an in-memory one.

open Reventless.Plugin

let sdlTypes: array<string> = [
  // The port's translation table — see `publishedEventDef`.
  `type Platform_PublishedEventDef {\n  name: String!\n  fromEventTypes: [String!]!\n}`,
  // Its command-direction mirror — see `acceptedCommandDef`.
  `type Platform_AcceptedCommandDef {\n  name: String!\n  toCommandTypes: [String!]!\n}`,
  // Producer side of an extension point. `commandTypes` is null for a
  // notification-only (`command = unit`) extension point — see `extensionPointDef`.
  `type Platform_ExtensionPointDef {\n  name: String!\n  delegateNames: [String!]!\n  sourceEventTypes: [String!]!\n  commandTypes: [String!]\n  publishedEvents: [Platform_PublishedEventDef!]\n  acceptedCommands: [Platform_AcceptedCommandDef!]\n}`,
  `type Platform_RequiredStoreDeclaration {\n  store: String!\n  component: String!\n  field: String!\n  annotation: String\n}`,
  // The capability a component declares its translate reaches for. No `field`:
  // unlike a store, this need is not expressible as an annotation on one.
  `type Platform_RequiredCapabilityDeclaration {\n  capability: String!\n  component: String!\n}`,
  // One graft's provenance. `posture` is a String rather than an enum for the
  // reason the capability above is: a plugin built against a newer framework,
  // naming a posture this schema has never heard of, still decodes.
  //
  // It records ORIGIN, never behavior — a grafted file is the host's to edit
  // afterwards — so a reader must not paint a declared graft as a verified one.
  `type Platform_TraitDeclaration {\n  trait: String!\n  version: String!\n  posture: String!\n  component: String!\n}`,
  // How a person comes to hold a role, per role the plugin declares. `strategy` is a
  // String for the reason `posture` is; `invitedBy` is null unless it is `Invitation`.
  `type Platform_AdmissionDef {\n  role: String!\n  strategy: String!\n  invitedBy: [String!]\n}`,
  // A door into the admission flow, and which part of it the door serves.
  `type Platform_AdmissionDoorDef {\n  component: String!\n  part: String!\n}`,
  // `extensionPoints` / `requiredStores` / `requiredStoreDeclarations` /
  // `requiredCapabilities` / `traitDeclarations` / `admission` / `admissionDoors` /
  // `quantities` / `values` are nullable lists, not `[T!]!`: all nine are optional on
  // `pluginStructure` so that plugin definitions persisted before the field existed
  // still decode. A structure written by an older deploy sends null, and null is the
  // honest answer — an empty list would claim the plugin has no extension points when
  // the truth is that the deployment cannot say.
  `type Platform_PluginStructureEntry {\n  pluginId: String!\n  readModels: [Platform_ReadSideDef!]!\n  stateViewSlices: [Platform_ReadSideDef!]!\n  stateChangeSlices: [Platform_WriteSideDef!]!\n  aggregates: [Platform_WriteSideDef!]!\n  automationSlices: [Platform_AutomationSliceDef!]!\n  outboundTranslationSlices: [Platform_OutboundTranslationSliceDef!]!\n  inboundTranslationSlices: [Platform_InboundTranslationSliceDef!]!\n  extensions: [Platform_ExtensionDef!]!\n  extensionPoints: [Platform_ExtensionPointDef!]\n  requiredStores: [String!]\n  requiredStoreDeclarations: [Platform_RequiredStoreDeclaration!]\n  requiredCapabilities: [Platform_RequiredCapabilityDeclaration!]\n  traitDeclarations: [Platform_TraitDeclaration!]\n  admission: [Platform_AdmissionDef!]\n  admissionDoors: [Platform_AdmissionDoorDef!]\n  quantities: [Platform_QuantityDef!]\n  values: [Platform_ValueDef!]\n}`,
]

let sdlQueryField: string = `  Platform_PluginStructures: [Platform_PluginStructureEntry!]!`

let encodeTraitDeclaration = (d: traitDeclaration): JSON.t =>
  Dict.fromArray([
    ("trait", JSON.Encode.string(d.trait)),
    ("version", JSON.Encode.string(d.version)),
    ("posture", JSON.Encode.string(d.posture)),
    ("component", JSON.Encode.string(d.component)),
  ])->JSON.Encode.object

let encodeAdmissionDef = (d: Reventless.Admission.def): JSON.t =>
  Dict.fromArray([
    ("role", JSON.Encode.string(d.role)),
    ("strategy", JSON.Encode.string((d.strategy :> string))),
    (
      "invitedBy",
      d.invitedBy->Option.mapOr(JSON.Encode.null, Platform_ComponentDefinitionsApi.encodeStrings),
    ),
  ])->JSON.Encode.object

let encodeAdmissionDoorDef = (d: Reventless.Admission.doorDef): JSON.t =>
  Dict.fromArray([
    ("component", JSON.Encode.string(d.component)),
    ("part", JSON.Encode.string(d.part)),
  ])->JSON.Encode.object

let encodeExtensionPointDef = (e: extensionPointDef): JSON.t =>
  Dict.fromArray([
    ("name", JSON.Encode.string(e.name)),
    ("delegateNames", Platform_ComponentDefinitionsApi.encodeStrings(e.delegateNames)),
    ("sourceEventTypes", Platform_ComponentDefinitionsApi.encodeStrings(e.sourceEventTypes)),
    (
      "commandTypes",
      e.commandTypes->Option.mapOr(
        JSON.Encode.null,
        Platform_ComponentDefinitionsApi.encodeStrings,
      ),
    ),
    (
      "publishedEvents",
      e.publishedEvents->Option.mapOr(JSON.Encode.null, published =>
        published
        ->Array.map(p =>
          Dict.fromArray([
            ("name", JSON.Encode.string(p.name)),
            ("fromEventTypes", Platform_ComponentDefinitionsApi.encodeStrings(p.fromEventTypes)),
          ])->JSON.Encode.object
        )
        ->JSON.Encode.array
      ),
    ),
    (
      "acceptedCommands",
      e.acceptedCommands->Option.mapOr(JSON.Encode.null, accepted =>
        accepted
        ->Array.map(a =>
          Dict.fromArray([
            ("name", JSON.Encode.string(a.name)),
            ("toCommandTypes", Platform_ComponentDefinitionsApi.encodeStrings(a.toCommandTypes)),
          ])->JSON.Encode.object
        )
        ->JSON.Encode.array
      ),
    ),
  ])->JSON.Encode.object

let encodeRequiredStoreDeclaration = (d: requiredStoreDeclaration): JSON.t =>
  Dict.fromArray([
    ("store", JSON.Encode.string(d.store)),
    ("component", JSON.Encode.string(d.component)),
    ("field", JSON.Encode.string(d.field)),
    ("annotation", d.annotation->Option.mapOr(JSON.Encode.null, JSON.Encode.string)),
  ])->JSON.Encode.object

let encodeRequiredCapabilityDeclaration = (d: requiredCapabilityDeclaration): JSON.t =>
  Dict.fromArray([
    ("capability", JSON.Encode.string(d.capability)),
    ("component", JSON.Encode.string(d.component)),
  ])->JSON.Encode.object

// Deliberately NOT filtered by `isPublicReadSide`: that filter is the AutoUI
// contract, and applying it here would silently drop Internal components from the
// graph a developer tool draws.
let encodePluginStructureEntry = (~pluginId: string, def: pluginStructure): JSON.t =>
  Dict.fromArray([
    ("pluginId", JSON.Encode.string(Plugin.name(pluginId))),
    (
      "readModels",
      def.readModels
      ->Array.map(Platform_ComponentDefinitionsApi.encodeReadSideDef)
      ->JSON.Encode.array,
    ),
    (
      "stateViewSlices",
      def.stateViewSlices
      ->Array.map(Platform_ComponentDefinitionsApi.encodeReadSideDef)
      ->JSON.Encode.array,
    ),
    (
      "stateChangeSlices",
      def.stateChangeSlices
      ->Array.map(Platform_ComponentDefinitionsApi.encodeWriteSideDef)
      ->JSON.Encode.array,
    ),
    (
      "aggregates",
      def.aggregates
      ->Array.map(Platform_ComponentDefinitionsApi.encodeWriteSideDef)
      ->JSON.Encode.array,
    ),
    (
      "automationSlices",
      def.automationSlices
      ->Array.map(Platform_ComponentDefinitionsApi.encodeAutomationSliceDef)
      ->JSON.Encode.array,
    ),
    (
      "outboundTranslationSlices",
      def.outboundTranslationSlices
      ->Array.map(Platform_ComponentDefinitionsApi.encodeOutboundTranslationSliceDef)
      ->JSON.Encode.array,
    ),
    (
      "inboundTranslationSlices",
      def.inboundTranslationSlices
      ->Array.map(Platform_ComponentDefinitionsApi.encodeInboundTranslationSliceDef)
      ->JSON.Encode.array,
    ),
    (
      "extensions",
      def.extensions
      ->Array.map(Platform_ComponentDefinitionsApi.encodeExtensionDef)
      ->JSON.Encode.array,
    ),
    (
      "extensionPoints",
      def.extensionPoints->Option.mapOr(JSON.Encode.null, eps =>
        eps->Array.map(encodeExtensionPointDef)->JSON.Encode.array
      ),
    ),
    (
      "requiredStores",
      def.requiredStores->Option.mapOr(
        JSON.Encode.null,
        Platform_ComponentDefinitionsApi.encodeStrings,
      ),
    ),
    (
      "requiredStoreDeclarations",
      def.requiredStoreDeclarations->Option.mapOr(JSON.Encode.null, ds =>
        ds->Array.map(encodeRequiredStoreDeclaration)->JSON.Encode.array
      ),
    ),
    (
      "requiredCapabilities",
      def.requiredCapabilities->Option.mapOr(JSON.Encode.null, ds =>
        ds->Array.map(encodeRequiredCapabilityDeclaration)->JSON.Encode.array
      ),
    ),
    (
      "traitDeclarations",
      def.traitDeclarations->Option.mapOr(JSON.Encode.null, ds =>
        ds->Array.map(encodeTraitDeclaration)->JSON.Encode.array
      ),
    ),
    (
      "admission",
      def.admission->Option.mapOr(JSON.Encode.null, ds =>
        ds->Array.map(encodeAdmissionDef)->JSON.Encode.array
      ),
    ),
    (
      "admissionDoors",
      def.admissionDoors->Option.mapOr(JSON.Encode.null, ds =>
        ds->Array.map(encodeAdmissionDoorDef)->JSON.Encode.array
      ),
    ),
    ("quantities", Platform_ComponentDefinitionsApi.encodeQuantities(def.quantities)),
    ("values", Platform_ComponentDefinitionsApi.encodeValues(def.values)),
  ])->JSON.Encode.object
