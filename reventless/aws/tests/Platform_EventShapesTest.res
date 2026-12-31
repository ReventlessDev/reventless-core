// An AWS deploy compares each plugin with what its logs were last deployed with, refuses
// code that cannot read them in the words its deployment allows, and records the new shapes
// only through a resource the deploy writes after its functions.

open JestGlobals

module ES = Reventless.EventShapes
module EV = Reventless.EventVersions
module P = Platform_EventShapes

// ── Pulumi mock runtime, for the write ──────────────────────────────────────

type mockArgs = {@as("type") type_: string, name: string, inputs: JSON.t}
type mockResult = {id: string, state: JSON.t}

@module("@pulumi/pulumi") @scope("runtime")
external setMocks: (
  {"newResource": mockArgs => mockResult, "call": mockArgs => JSON.t},
  string,
  string,
  bool,
) => unit = "setMocks"

let registered: array<(string, string)> = []

beforeAll(() =>
  setMocks(
    {
      "newResource": args => {
        registered->Array.push((args.type_, args.name))
        {id: args.name ++ "_id", state: args.inputs}
      },
      "call": _ => JSON.Encode.object(Dict.make()),
    },
    "reventless-test",
    "test",
    false,
  )
)

let settle = async () =>
  await Promise.make((resolve, _) => {
    let _ = setTimeout(() => resolve(), 300)
  })

// ── Shapes ──────────────────────────────────────────────────────────────────

module V1 = {
  @schema
  type event =
    ProductAdded({productId: @s.matches(Reventless.DcbTag.partition) string, name: string})
}

module WithNote = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(Reventless.DcbTag.partition) string,
        name: string,
        note?: string,
      })
}

module Listed = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(Reventless.DcbTag.partition) string,
        name: string,
        listed: bool,
      })
}

module Titled = {
  @schema
  type event =
    ProductAdded({productId: @s.matches(Reventless.DcbTag.partition) string, title: string})
}

module Labelled = {
  @schema
  type event =
    ProductAdded({productId: @s.matches(Reventless.DcbTag.partition) string, label: string})
}

module ByKey = {
  @schema
  type event =
    ProductAdded({productKey: @s.matches(Reventless.DcbTag.partition) string, name: string})
}

let recordOf = (~versions=[], eventSchema: S.t<'e>) =>
  ES.ofPlugin(
    ~slices=[
      {
        name: "AddProduct",
        commandSchema: S.literal("Add")->S.castToUnknown,
        consumedEventSchema: S.literal("Nothing")->S.castToUnknown,
        eventSchema: eventSchema->S.castToUnknown,
      },
    ],
    ~aggregates=[],
    ~versionsOf=ES.versionsFrom(versions),
  )

// Version 2 renames `name` to `title`, with a module for version 1 of the given shape.
let titledFrom = (from: S.t<'a>, f: 'a => Titled.event) =>
  recordOf(
    ~versions=[
      EV.ofVersions(
        ~source=Slices,
        ~eventType="ProductAdded",
        ~current=2,
        [EV.direct(~eventType="ProductAdded", ~version=1, ~from, ~to_=Titled.eventSchema, f)],
      ),
    ],
    Titled.eventSchema,
  )

let titled = titledFrom(V1.eventSchema, (V1.ProductAdded({
  productId,
  name,
})) => Titled.ProductAdded({
  productId,
  title: name,
}))

let compared = (~logged, current) =>
  P.compare(~plugin="Catalog", ~logged, ~current, ~deployment=() => P.Resettable)

let refused = result =>
  switch result {
  | Ok(_) => None
  | Error(refusal) => Some(refusal->Reventless.StartRefusal.message)
  }

describe("an AWS deploy's comparison with what its logs hold", () => {
  testSync("starts and records where nothing is recorded", () =>
    expect(compared(~logged=None, recordOf(V1.eventSchema))->Result.isOk)->toBe(true)
  )

  testSync("starts with the same shape, or one with only new optional fields", () => {
    expect(
      compared(~logged=Some(recordOf(V1.eventSchema)), recordOf(V1.eventSchema))->Result.isOk,
    )->toBe(true)
    expect(
      compared(~logged=Some(recordOf(V1.eventSchema)), recordOf(WithNote.eventSchema))->Result.isOk,
    )->toBe(true)
  })

  testSync("refuses another shape at the same version, naming the event and the change", () => {
    let message =
      compared(~logged=Some(recordOf(V1.eventSchema)), recordOf(Listed.eventSchema))
      ->refused
      ->Option.getOr("")
    expect(message->String.includes("ProductAdded"))->toBe(true)
    expect(message->String.includes("listed added as required"))->toBe(true)
  })

  testSync("starts with a higher version whose module has the stored shape", () =>
    expect(compared(~logged=Some(recordOf(V1.eventSchema)), titled)->Result.isOk)->toBe(true)
  )

  testSync("refuses a higher version whose module for the stored one has another shape", () => {
    let wrong = titledFrom(
      Labelled.eventSchema,
      (Labelled.ProductAdded({productId, label})) => Titled.ProductAdded({productId, title: label}),
    )
    expect(compared(~logged=Some(recordOf(V1.eventSchema)), wrong)->refused->Option.isSome)->toBe(
      true,
    )
  })

  testSync("refuses older code than the logs were deployed with", () =>
    expect(compared(~logged=Some(titled), recordOf(V1.eventSchema))->refused->Option.isSome)->toBe(
      true,
    )
  )

  testSync("refuses a changed tag key", () =>
    expect(
      compared(~logged=Some(recordOf(V1.eventSchema)), recordOf(ByKey.eventSchema))
      ->refused
      ->Option.isSome,
    )->toBe(true)
  )

  testSync("says what the deployment allows", () => {
    let say = deployment =>
      P.compare(
        ~plugin="Catalog",
        ~logged=Some(recordOf(V1.eventSchema)),
        ~current=recordOf(Listed.eventSchema),
        ~deployment=() => deployment,
      )
      ->refused
      ->Option.getOr("")
    let production = say(P.Production)
    expect(production->String.includes("Add an upcast, or pin the stored name."))->toBe(true)
    expect(production->String.includes("seed:reset"))->toBe(false)
    let shared = say(P.KeptShared("staging"))
    expect(shared->String.includes("given up on purpose, reset this deployment"))->toBe(true)
    let other = say(P.Resettable)
    expect(other->String.includes("This deployment's events can be reset"))->toBe(true)
    expect(other->String.includes("Add an upcast"))->toBe(false)
    let unknown = say(P.Unknown("no environments.yaml"))
    expect(unknown->String.includes("Add an upcast"))->toBe(true)
    expect(unknown->String.includes("no environments.yaml"))->toBe(true)
  })
})

describe("an AWS deploy's record", () => {
  test("is read before the plugin is built; a table not there yet holds none", async () => {
    await P.load(~table="t", ~read=async _ => None)
    expect(P.state.contents)->toEqual(P.Loaded(Dict.make()))
    let row =
      Dict.fromArray([
        ("id", "Catalog"->JSON.Encode.string),
        ("record", recordOf(V1.eventSchema)->ES.print->JSON.Encode.string),
      ])->JSON.Encode.object
    await P.load(~table="t", ~read=async _ => Some([row]))
    switch P.state.contents {
    | Loaded(records) =>
      expect(records->Dict.get("Catalog")->Option.map(ES.print))->toEqual(
        Some(recordOf(V1.eventSchema)->ES.print),
      )
    | NotLoaded => expect(true)->toBe(false)
    }
  })

  test("that cannot be read refuses the deploy and says so", async () => {
    let message = switch await P.load(
      ~table="t",
      ~read=async _ => JsError.throwWithMessage("AccessDenied"),
    ) {
    | () => ""
    | exception JsExn(e) => e->JsExn.message->Option.getOr("")
    }
    expect(message->String.includes("Cannot read what this deployment's logs hold (t)"))->toBe(true)
  })

  test(
    "is compared in the hook, and nothing is written there: a preview stores nothing",
    async () => {
      Dict.keysToArray(P.pending)->Array.forEach(k => P.pending->Dict.delete(k))
      P.state := Loaded(Dict.fromArray([("Catalog", recordOf(V1.eventSchema))]))
      let hook = P.hook(~deployment=() => P.Resettable)
      hook(~plugin="Catalog", recordOf(WithNote.eventSchema))
      expect(P.pending->Dict.get("Catalog")->Option.map(ES.print))->toEqual(
        Some(recordOf(WithNote.eventSchema)->ES.print),
      )
      let refusal = switch hook(~plugin="Catalog", recordOf(Listed.eventSchema)) {
      | () => false
      | exception _ => true
      }
      expect(refusal)->toBe(true)
      await settle()
      expect(registered)->toEqual([])
    },
  )

  test("is written by the deploy after its functions, and again after a reset", async () => {
    P.write(~name="reventless-event-shapes-shop-test", ~dependsOn=[])
    await settle()
    expect(registered->Array.some(((t, _)) => t == "aws:dynamodb/table:Table"))->toBe(true)
    expect(
      registered->Array.some(
        ((t, n)) => t == "aws:dynamodb/tableItem:TableItem" && n == "EventShapes-Catalog",
      ),
    )->toBe(true)
    expect(P.pending->Dict.keysToArray)->toEqual([])
    // Every deploy writes its own time, so a table a reset emptied gets the record back.
    let at = deployedAt => P.item(~plugin="Catalog", ~record=recordOf(V1.eventSchema), ~deployedAt)
    expect(at("2026-12-31T10:00:00Z") != at("2026-12-31T11:00:00Z"))->toBe(true)
  })

  testSync("a program that did not read the record compares and writes nothing", () => {
    P.state := NotLoaded
    P.hook(~deployment=() => P.Resettable)(~plugin="Catalog", recordOf(Listed.eventSchema))
    expect(P.pending->Dict.keysToArray)->toEqual([])
  })

  testSync("names the deployment from the app's environments.yaml", () => {
    let app = NodeFs.realpathSync(
      NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "shapes-app-"])),
    )
    let program = NodePath.join([app, "catalog-aws"])
    NodeFs.mkdirSync(program, {recursive: true})
    let unknown = switch P.deploymentOf(~cwd=program, ~stack="main") {
    | Unknown(_) => true
    | _ => false
    }
    expect(unknown)->toBe(true)
    NodeFs.writeFileSync(
      NodePath.join([app, "environments.yaml"]),
      "environments:\n  - { name: main, purpose: production, branch: main }\n",
    )
    expect(P.deploymentOf(~cwd=program, ~stack="main"))->toEqual(P.Production)
    expect(P.deploymentOf(~cwd=program, ~stack="pr-verify"))->toEqual(P.Resettable)
  })

  testSync("the table's name is fixed by the stack", () =>
    expect(P.tableName(~project="shop catalog", ~stack="alpha"))->toEqual(
      "reventless-event-shapes-shop-catalog-alpha",
    )
  )
})
