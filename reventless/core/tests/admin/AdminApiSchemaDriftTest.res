// Structural guard for the three Platform_* admin queries. Every field of the
// record an entry is built from must reach both the SDL and the encoder, or be
// named below as a deliberate divergence. The tests beside this one pin values;
// this one pins the field SET — the thing that drifted silently when `chapter`
// and `externalSystem` were encoded for months with no SDL line to select them.

open JestGlobals
open Reventless.Plugin

// ── Field-name extraction ───────────────────────────────────────────────────

// The SDL blocks are one string per type, `type X {\n  field: T\n}`. A line with
// no colon is the header or the brace.
let sdlFieldNames = (~typeName: string, sdlTypes: array<string>): array<string> =>
  sdlTypes
  ->Array.find(block => block->String.startsWith(`type ${typeName} {`))
  ->Option.mapOr([], block =>
    block
    ->String.split("\n")
    ->Array.filterMap(line => {
      let trimmed = line->String.trim
      switch trimmed->String.indexOf(":") {
      | -1 => None
      | i => Some(trimmed->String.slice(~start=0, ~end=i))
      }
    })
  )

let jsonKeys = (j: JSON.t): array<string> =>
  switch j {
  | JSON.Object(d) => d->Dict.keysToArray
  | _ => []
  }

let schemaKeys = (schema: S.t<'a>): array<string> =>
  SchemaType.fromSuryObject(~typeName="", schema->S.castToUnknown)->Option.mapOr(
    [],
    Dict.keysToArray,
  )

// Nested types (`handledEvents`, `publishedEvents`) are encoded inline by their
// parent, so their wire keys are read off the first element rather than from an
// encoder of their own.
let firstOf = (j: JSON.t, key: string): JSON.t =>
  switch j {
  | JSON.Object(d) =>
    switch d->Dict.get(key) {
    | Some(JSON.Array(items)) => items->Array.get(0)->Option.getOr(JSON.Encode.null)
    | _ => JSON.Encode.null
    }
  | _ => JSON.Encode.null
  }

let missing = (names: array<string>, from: array<string>): array<string> =>
  names->Array.filter(n => !(from->Array.includes(n)))

// ── Fixtures: every optional field populated, so no key can go missing ───────

let fieldRef: fieldReference = {
  fieldName: "categoryId",
  entity: "Category",
  plugin: "Catalog",
}

let cmd: commandDef = {
  name: "Add",
  schema: "{}",
  level: Collection,
  aggregateIdField: "productId",
  mutationField: "Catalog_Product_Add",
  references: [fieldRef],
  allowedStates: ["Draft"],
  targetState: "Active",
  allowedStatesSource: "declared",
  apiExposed: true,
  requiredAccess: ["catalog.write"],
  ownerField: "ownerId",
}

let evt: eventDef = {name: "ProductAdded", schema: "{}", references: [fieldRef]}
let err: errorDef = {name: "ProductAlreadyExists", schema: "{}", references: []}

let writeSide: writeSideDef = {
  name: "Product",
  commands: [cmd],
  producedEventTypes: ["ProductAdded"],
  consumedEventTypes: [],
  linkedViews: ["Products"],
  consistencyRead: "Products",
  events: [evt],
  errors: [err],
  chapter: "Catalogue",
}

let readSide: readSideDef = {
  name: "Products",
  queryField: "Catalog_Products",
  schema: "{}",
  consumedEventTypes: ["ProductAdded"],
  linkedWriteSide: ["Product"],
  labelField: "displayName",
  searchableFields: ["displayName"],
  labelFieldSource: "annotation",
  lifecycleField: "lifecycle",
  ownerField: "ownerId",
  retiredField: "archived",
  retiredValues: ["Archived"],
  namedWhenRetired: true,
  chapter: "Catalogue",
  singleQueryField: "Catalog_Product",
  idField: "productId",
  idFieldSource: "convention",
  requiredAccess: ["catalog.read"],
}

let automation: automationSliceDef = {
  name: "Restocker",
  consumedEventTypes: ["StockLow"],
  producedCommandTypes: ["Restock"],
  targetName: "Product",
  chapter: "Replenishment",
  schedule: `{"TAG":"Every","_0":{"TAG":"Minutes","_0":15}}`,
}

let outbound: outboundTranslationSliceDef = {
  name: "ToShipper",
  consumedEventTypes: ["OrderPlaced"],
  inboundCommandTypes: ["Ship"],
  targetName: "Shipment",
  externalSystem: "Shipper",
  chapter: "Fulfilment",
  consumedSources: ["OrderingDcbEventLog"],
}

let inbound: inboundTranslationSliceDef = {
  name: "FromPsp",
  commandTypes: ["RecordPayment"],
  targetName: "Order",
  externalSystem: "Psp",
  chapter: "Payments",
}

let extension: extensionDef = {
  name: "Catalog.Products",
  delegateNames: ["Product"],
  eventTypes: ["ProductAdded"],
  commandTypes: ["Add"],
  handledEvents: [{name: "ProductAdded", toCommandTypes: ["Ordering.SyncNewProduct"]}],
  issuedCommands: [{name: "Catalog.Products.Ack", fromEventTypes: ["Ordering.Synced"]}],
}

let extensionPoint: extensionPointDef = {
  name: "Catalog.Products",
  delegateNames: ["Product"],
  sourceEventTypes: ["Catalog.ProductAdded"],
  commandTypes: ["Add"],
  publishedEvents: [
    {name: "Catalog.Products.ProductAdded", fromEventTypes: ["Catalog.ProductAdded"]},
  ],
  acceptedCommands: [{name: "Catalog.Products.Add", toCommandTypes: ["Catalog.Add"]}],
}

let storeDecl: requiredStoreDeclaration = {
  store: "catalog.images",
  component: "Product",
  field: "image",
  annotation: "images",
}

let capabilityDecl: requiredCapabilityDeclaration = {
  capability: "Geocoding",
  component: "GeocodeAddress",
}

let admissionDef: Reventless.Admission.def = {
  role: "Clerk",
  strategy: InvitationWord,
  invitedBy: ["Admin"],
}

let admissionDoor: Reventless.Admission.doorDef = {component: "SignUp", part: "start"}

let structure: pluginStructure = {
  readModels: [readSide],
  stateViewSlices: [],
  stateChangeSlices: [],
  aggregates: [writeSide],
  automationSlices: [automation],
  outboundTranslationSlices: [outbound],
  inboundTranslationSlices: [inbound],
  extensions: [extension],
  extensionPoints: [extensionPoint],
  requiredStores: ["catalog.images"],
  requiredStoreDeclarations: [storeDecl],
  requiredCapabilities: [capabilityDecl],
  admission: [admissionDef],
  admissionDoors: [admissionDoor],
  quantities: [Reventless.Quantity.energy],
  values: [Reventless.Count.def, Reventless.PersonName.def],
}

let panel: panelManifestEntry = {
  fragmentId: "Catalog.Products.list",
  title: "Products",
  description: "",
  positions: ["platform-summary"],
  requiredAccess: "admin",
}

let menu: menuEntry = {
  label: "Products",
  icon: "box",
  group: "Catalog",
  sortOrder: 0,
}

let page: pageManifestEntry = {
  fragmentId: "Catalog.Products.list",
  title: "Products",
  menuEntry: menu,
  requiredAccess: "admin",
}

let uiState: UiFragments.state = {
  pluginId: "Catalog",
  remoteEntryUrl: "https://cdn.example.test/catalog@1.0/remoteEntry.js",
  panels: [panel],
  pages: [page],
  registeredAt: "2026-01-01T00:00:00Z",
  updatedAt: "2026-01-01T00:00:00Z",
}

// ── Guards ──────────────────────────────────────────────────────────────────

type guard = {
  gqlType: string,
  sdlTypes: array<string>,
  recordFields: array<string>,
  wireFields: array<string>,
  /** Wire fields the encoder computes, with no counterpart on the record. */
  wireOnly: array<string>,
  /** Record fields deliberately kept off this query's wire. */
  recordOnly: array<string>,
}

let componentSdl = Platform_ComponentDefinitionsApi.sdlTypes
let structuresSdl = Platform_PluginStructuresApi.sdlTypes
let fragmentsSdl = Platform_UIFragmentsApi.sdlTypes

let encodedExtension = Platform_ComponentDefinitionsApi.encodeExtensionDef(extension)
let encodedExtensionPoint = Platform_PluginStructuresApi.encodeExtensionPointDef(extensionPoint)

let guards: array<guard> = [
  {
    gqlType: "Platform_FieldReference",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(fieldReferenceSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeFieldReference(fieldRef)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_CommandDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(commandDefSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeCommandDef(cmd)),
    wireOnly: [],
    // The roles behind `requiredAccess`, read by the deploy check in-process.
    // A client gates on the mapped groups and has no use for role names.
    recordOnly: ["requiredRoles"],
  },
  {
    gqlType: "Platform_EventDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(eventDefSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeEventDef(evt)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_ErrorDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(errorDefSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeErrorDef(err)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_WriteSideDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(writeSideDefSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeWriteSideDef(writeSide)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_ReadSideDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(readSideDefSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeReadSideDef(readSide)),
    wireOnly: [],
    // The roles behind `requiredAccess`, read by the deploy check in-process.
    // A client gates on the mapped groups and has no use for role names.
    recordOnly: ["requiredRoles"],
  },
  {
    gqlType: "Platform_AutomationSliceDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(automationSliceDefSchema),
    wireFields: jsonKeys(Platform_ComponentDefinitionsApi.encodeAutomationSliceDef(automation)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_OutboundTranslationSliceDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(outboundTranslationSliceDefSchema),
    wireFields: jsonKeys(
      Platform_ComponentDefinitionsApi.encodeOutboundTranslationSliceDef(outbound),
    ),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_InboundTranslationSliceDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(inboundTranslationSliceDefSchema),
    wireFields: jsonKeys(
      Platform_ComponentDefinitionsApi.encodeInboundTranslationSliceDef(inbound),
    ),
    wireOnly: [],
    // The roles behind `requiredAccess`, read by the deploy check in-process.
    // A client gates on the mapped groups and has no use for role names.
    recordOnly: ["requiredRoles"],
  },
  {
    gqlType: "Platform_ExtensionDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(extensionDefSchema),
    wireFields: jsonKeys(encodedExtension),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_HandledEventDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(handledEventDefSchema),
    wireFields: jsonKeys(encodedExtension->firstOf("handledEvents")),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_ComponentDefinitionEntry",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(pluginStructureSchema),
    wireFields: jsonKeys(
      structure->Platform_ComponentDefinitionsApi.encodePluginStructureEntry(
        ~pluginId="Catalog",
        _,
      ),
    ),
    // `pluginId` names the entry; `internalQueryables` is the complement of the
    // Internal filter, computed from the two lists beside it.
    wireOnly: ["pluginId", "internalQueryables"],
    // Producer-side and store fields belong to Platform_PluginStructures — the
    // deployed AutoUI has no use for either.
    recordOnly: [
      "extensionPoints",
      "requiredStores",
      "requiredStoreDeclarations",
      "requiredCapabilities",
      // Structure-level provenance, like the three above: AutoUI renders
      // components, and where one came from is the map's question rather than a
      // generated page's. It reaches the wire on `Platform_PluginStructures`.
      "traitDeclarations",
      // The shell learns the doors from the config.json the platform writes, and
      // which roles are open from the registration plugin's public view.
      "admission",
      "admissionDoors",
    ],
  },
  {
    gqlType: "Platform_PublishedEventDef",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(publishedEventDefSchema),
    wireFields: jsonKeys(encodedExtensionPoint->firstOf("publishedEvents")),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_ExtensionPointDef",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(extensionPointDefSchema),
    wireFields: jsonKeys(encodedExtensionPoint),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_RequiredStoreDeclaration",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(requiredStoreDeclarationSchema),
    wireFields: jsonKeys(Platform_PluginStructuresApi.encodeRequiredStoreDeclaration(storeDecl)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_QuantityDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(Reventless.Quantity.defSchema),
    wireFields: jsonKeys(
      Platform_ComponentDefinitionsApi.encodeQuantityDef(Reventless.Quantity.energy),
    ),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_QuantityOverTimeDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(Reventless.Quantity.overTimeSchema),
    wireFields: jsonKeys(
      switch Platform_ComponentDefinitionsApi.encodeQuantityDef(Reventless.Quantity.energy) {
      | JSON.Object(d) => d->Dict.get("overTime")->Option.getOr(JSON.Encode.null)
      | _ => JSON.Encode.null
      },
    ),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_QuantityUnitDef",
    sdlTypes: componentSdl,
    recordFields: schemaKeys(Reventless.Quantity.unitDefSchema),
    wireFields: jsonKeys(
      Platform_ComponentDefinitionsApi.encodeQuantityDef(Reventless.Quantity.energy)->firstOf(
        "units",
      ),
    ),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_RequiredCapabilityDeclaration",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(requiredCapabilityDeclarationSchema),
    wireFields: jsonKeys(
      Platform_PluginStructuresApi.encodeRequiredCapabilityDeclaration(capabilityDecl),
    ),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_AdmissionDef",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(Reventless.Admission.defSchema),
    wireFields: jsonKeys(Platform_PluginStructuresApi.encodeAdmissionDef(admissionDef)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_AdmissionDoorDef",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(Reventless.Admission.doorDefSchema),
    wireFields: jsonKeys(Platform_PluginStructuresApi.encodeAdmissionDoorDef(admissionDoor)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_PluginStructureEntry",
    sdlTypes: structuresSdl,
    recordFields: schemaKeys(pluginStructureSchema),
    wireFields: jsonKeys(
      Platform_PluginStructuresApi.encodePluginStructureEntry(~pluginId="Catalog", structure),
    ),
    wireOnly: ["pluginId"],
    // Nothing: this query is the unfiltered structure, by contract.
    recordOnly: [],
  },
  {
    gqlType: "Platform_UIPanel",
    sdlTypes: fragmentsSdl,
    recordFields: schemaKeys(panelManifestEntrySchema),
    wireFields: jsonKeys(Platform_UIFragmentsApi.encodePanel(panel)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_UIMenuEntry",
    sdlTypes: fragmentsSdl,
    recordFields: schemaKeys(menuEntrySchema),
    wireFields: jsonKeys(Platform_UIFragmentsApi.encodeMenuEntry(menu)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_UIPage",
    sdlTypes: fragmentsSdl,
    recordFields: schemaKeys(pageManifestEntrySchema),
    wireFields: jsonKeys(Platform_UIFragmentsApi.encodePage(page)),
    wireOnly: [],
    recordOnly: [],
  },
  {
    gqlType: "Platform_UIFragmentEntry",
    sdlTypes: fragmentsSdl,
    recordFields: schemaKeys(UiFragments.stateSchema),
    wireFields: jsonKeys(Platform_UIFragmentsApi.encodeUIFragmentEntry(uiState)),
    wireOnly: [],
    recordOnly: [],
  },
]

guards->Array.forEach(g => {
  let sdlFields = sdlFieldNames(~typeName=g.gqlType, g.sdlTypes)
  describe(g.gqlType, () => {
    // Without this, a renamed GraphQL type or an unreadable schema would make
    // every assertion below pass over two empty lists.
    testSync(
      "the SDL block and the record schema are both readable",
      () => {
        expect(sdlFields->Array.length > 0)->toEqual(true)
        expect(g.recordFields->Array.length > 0)->toEqual(true)
      },
    )

    testSync(
      "every encoded field is selectable",
      () => expect(missing(g.wireFields, sdlFields))->toEqual([]),
    )

    testSync(
      "every declared field is encoded",
      () => expect(missing(sdlFields, g.wireFields))->toEqual([]),
    )

    testSync(
      "every record field reaches the wire",
      () => expect(missing(g.recordFields, Array.concat(sdlFields, g.recordOnly)))->toEqual([]),
    )

    testSync(
      "the wire carries nothing the record and the divergences do not name",
      () => expect(missing(sdlFields, Array.concat(g.recordFields, g.wireOnly)))->toEqual([]),
    )
  })
})

// `encodePluginStructureEntry` serves two consumers: the query resolvers, which
// pass no `~derived`, and the baked manifest, which does. `derivedPages` is
// therefore absent from the SDL by design, and the guard above compares the
// resolver's call.
describe("derivedPages", () => {
  testSync("is emitted only for the baked manifest, and is not selectable", () => {
    let baked =
      structure->Platform_ComponentDefinitionsApi.encodePluginStructureEntry(
        ~pluginId="Catalog",
        ~derived=["dashboard"],
        _,
      )
    expect(jsonKeys(baked)->Array.includes("derivedPages"))->toEqual(true)
    expect(
      sdlFieldNames(~typeName="Platform_ComponentDefinitionEntry", componentSdl)->Array.includes(
        "derivedPages",
      ),
    )->toEqual(false)
  })
})
