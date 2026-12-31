// The generator collects a plugin's versions files into one list it registers, and
// does not take a versions file for a component.

open JestGlobals

let scratch = () => NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "versions-gen-"]))

let write = (root, rel, text) => {
  let path = NodePath.join([root, rel])
  NodeFs.mkdirSync(NodePath.dirname(path), {recursive: true})
  NodeFs.writeFileSync(path, text)
}

let plugin = (~extra=[]) => {
  let root = scratch()
  write(root, "package.json", `{"name": "@example/shop-catalog"}`)
  write(root, "src/plugin.json", `{"name": "Catalog"}`)
  write(root, "src/StateChange/AddProduct.res", `@@reventless.spec`)
  write(root, "src/StateChange/AddProduct_Decision.res", `@@reventless.decision`)
  write(
    root,
    "src/StateChange/AddProduct_Versions.res",
    "@@reventless.versions\n\nmodule ProductAdded = {\n}\n",
  )
  extra->Array.forEach(((rel, text)) => write(root, rel, text))
  NodePath.join([root, "src"])
}

describe("a plugin's versions files", () => {
  testSync("are listed and registered, and are no component", () => {
    let {source, versionsModule} = PluginGenerator.compose(
      ~srcDir=plugin(),
      ~variant=Config.Composition,
    )
    // In a module of their own, which a deployed function loads without the plugin.
    let versions = versionsModule->Option.getOr("")
    expect(
      versions->String.includes(
        "let eventVersions: array<Reventless.EventVersions.t> = Array.flat([AddProduct_Versions.versions])",
      ),
    )->toBe(true)
    expect(
      versions->String.includes(
        "Reventless.EventVersions.register(~slicesLog=\"CatalogDcbEventLog\", ~aggregates=[], ~moduleUrl=\"@example/shop-catalog/src/PluginEventVersions.res.mjs\", eventVersions)",
      ),
    )->toBe(true)
    expect(
      source->String.includes(
        "let eventVersions: array<Reventless.EventVersions.t> = PluginEventVersions.eventVersions",
      ),
    )->toBe(true)
    expect(source->String.includes("AddProduct_Versions_Decision"))->toBe(false)
  })

  testSync("a plugin without versions files gets no versions module", () => {
    let root = scratch()
    write(root, "package.json", `{"name": "@example/shop-catalog"}`)
    write(root, "src/plugin.json", `{"name": "Catalog"}`)
    write(root, "src/StateChange/AddProduct.res", `@@reventless.spec`)
    write(root, "src/StateChange/AddProduct_Decision.res", `@@reventless.decision`)
    let {source, versionsModule} = PluginGenerator.compose(
      ~srcDir=NodePath.join([root, "src"]),
      ~variant=Config.Composition,
    )
    expect(versionsModule)->toEqual(None)
    expect(source->String.includes("PluginEventVersions"))->toBe(false)
  })

  testSync("are refused twice for one event type several slices produce, naming both", () => {
    let srcDir = plugin(
      ~extra=[
        ("src/StateChange/ImportProduct.res", `@@reventless.spec`),
        ("src/StateChange/ImportProduct_Decision.res", `@@reventless.decision`),
        (
          "src/StateChange/ImportProduct_Versions.res",
          "@@reventless.versions\n\nmodule ProductAdded = {\n}\n",
        ),
      ],
    )
    let message = switch PluginGenerator.render(~srcDir, ~variant=Config.Composition) {
    | _ => ""
    | exception JsExn(e) => e->JsExn.message->Option.getOr("")
    }
    expect(message->String.includes("AddProduct_Versions.res"))->toBe(true)
    expect(message->String.includes("ImportProduct_Versions.res"))->toBe(true)
  })
})
