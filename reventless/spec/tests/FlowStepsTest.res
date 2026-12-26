open JestGlobals

// The flow steps written for a plugin: an automation that works through a view's rows takes that
// view with it, so a flow's record builds the rows its sweep is handed.

let write = (dir, path, text) => {
  let file = NodePath.join([dir, ...path])
  NodeFs.mkdirSync(NodePath.dirname(file), {recursive: true})
  NodeFs.writeFileSync(file, text)
}

let stepsOf = (~rows) => {
  let dir = NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "flow-steps-"]))
  let part = (folder, stem, text) => write(dir, ["Sale", folder, stem ++ ".res"], text)
  part("StateView", "Products", "@@reventless.spec\n")
  part("StateView", "Products_Projection", "@@reventless.projection\n")
  part("Automation", "MarkDown", "@@reventless.spec\nlet targetName = \"ApplySalePrice\"\n")
  part("Automation", "MarkDown_Automation", "@@reventless.automation\n\n" ++ rows)
  let discovered = Discovery.scan(~srcDir=dir, ~exclude=[])
  Codegen.renderFlowSteps(~resolved=Pairing.resolve(discovered, ~srcDir=dir), ~discovered)
  ->Option.getOr("")
  ->String.split("\n")
  ->Array.filter(l => l->String.startsWith("module "))
}

let plain = [
  "module MarkDown = ReventlessGwt.Flow_GWT.AutomationStep(MarkDown, MarkDown_Automation)",
  "module Products = ReventlessGwt.Flow_GWT.ViewStep(Products, Products_Projection)",
]

describe("Codegen.renderFlowSteps", () => {
  // The step takes the view's name and hides it, so the automation's line comes first.
  testSync("an automation over a view's rows takes the view and its projection", () =>
    expect(stepsOf(~rows="module Rows = Products\n"))->toEqual([
      "module MarkDown = ReventlessGwt.Flow_GWT.AutomationOverViewStep(MarkDown, MarkDown_Automation, Products, Products_Projection)",
      "module Products = ReventlessGwt.Flow_GWT.ViewStep(Products, Products_Projection)",
    ])
  )

  testSync("one that works through none, or through a view of another plugin, takes none", () =>
    expect((
      stepsOf(~rows=""),
      stepsOf(~rows="// module Rows = Products\n"),
      stepsOf(~rows="module Rows = CatalogSpec.Products\n"),
    ))->toEqual((plain, plain, plain))
  )
})
