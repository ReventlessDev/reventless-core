// The wire of `Platform_Provisioned` is what its SDL declares: every field the
// encoder writes is one the type names, and the optional ones only when given.

open JestGlobals

let sdlFields = (typeName: string): array<string> =>
  Platform_ProvisionedApi.sdlTypes
  ->Array.find(t => t->String.startsWith(`type ${typeName} {`))
  ->Option.getOrThrow
  ->String.split("\n")
  ->Array.filterMap(line =>
    switch line->String.trim->String.split(":") {
    | [name, _] => Some(name)
    | _ => None
    }
  )

let keys = (json: JSON.t): array<string> =>
  json->JSON.Decode.object->Option.getOrThrow->Dict.keysToArray

let full: Reventless.Capabilities.provision = {
  need: Messaging,
  provider: "ses",
  setUp: true,
  detail: "Shop <shop@example.com>",
  missing: "nothing",
}

describe("Platform_ProvisionedApi", () => {
  testSync("a provision carries the type's fields, optional ones only when given", () => {
    expect(Platform_ProvisionedApi.encodeProvision(full)->keys)->toEqual(
      sdlFields("Platform_Provision"),
    )
    expect(
      Platform_ProvisionedApi.encodeProvision({need: Stash, provider: "memory", setUp: true})->keys,
    )->toEqual(["need", "provider", "setUp"])
  })

  testSync("the answer and an unmet need carry their types' fields", () => {
    let answer: Reventless.Capabilities.provisioned = {
      provisions: [full],
      unmet: [{need: Geocoding, plugin: "Ordering", component: "GeocodeAddress"}],
    }
    let encoded = Platform_ProvisionedApi.encode(answer)
    expect(encoded->keys)->toEqual(sdlFields("Platform_Provisioned"))
    expect(
      Platform_ProvisionedApi.encodeUnmetNeed(answer.unmet->Array.getUnsafe(0))->keys,
    )->toEqual(sdlFields("Platform_UnmetNeed"))
  })

  testSync("the plugins' declared needs are read by plugin name", () => {
    let structure: Reventless.Plugin.pluginStructure = {
      readModels: [],
      stateViewSlices: [],
      stateChangeSlices: [],
      aggregates: [],
      automationSlices: [],
      outboundTranslationSlices: [],
      inboundTranslationSlices: [],
      extensions: [],
      requiredCapabilities: [{capability: "Geocoding", component: "GeocodeAddress"}],
    }
    expect(Platform_ProvisionedApi.declaredBy([("Ordering@1.2.0", structure)]))->toEqual([
      ("Ordering", [("Geocoding", "GeocodeAddress")]),
    ])
  })
})
