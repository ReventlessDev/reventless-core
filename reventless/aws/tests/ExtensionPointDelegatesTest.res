// The event collector's archive holds the package of each delegate its extension
// points publish from, also where that is not the mapping file's own.

open JestGlobals

let entry = (mappingsModule): ReventlessCore.Plugin_Helpers.extensionPointEntry => {
  specModule: "@app/catalog-spec/src/Products_ExtensionPoint.res.mjs",
  mappingsModule,
  eventTopicArn: Pulumi.Output.make(""),
  aggregateNames: ["Product"],
}

describe("PluginRuntime_Builder.extensionPointModules", () => {
  testSync("names the delegates registered for the mapping file", () => {
    let mapping = "@app/catalog/src/ExtensionPoint/Products_ExtensionPointMapping.res.mjs"
    PluginRuntime_Builder.registerExtensionPointDelegates(
      ~mappingsModule=mapping,
      ~delegateModules=["@app/products-core/src/Product.res.mjs"],
    )
    expect(PluginRuntime_Builder.extensionPointModules(entry(mapping)))->toEqual([
      "@app/catalog-spec/src/Products_ExtensionPoint.res.mjs",
      mapping,
      "@app/products-core/src/Product.res.mjs",
    ])
    expect(
      PluginRuntime_Builder.extensionPointModules(entry(mapping))->Array.map(
        Util_Bundle.extractPackageName,
      ),
    )->toEqual(["@app/catalog-spec", "@app/catalog", "@app/products-core"])
  })

  testSync("names the spec and the mapping alone where none is registered", () => {
    let mapping = "@app/other/src/Other_ExtensionPointMapping.res.mjs"
    expect(PluginRuntime_Builder.extensionPointModules(entry(mapping)))->toEqual([
      "@app/catalog-spec/src/Products_ExtensionPoint.res.mjs",
      mapping,
    ])
  })
})
