open JestGlobals

// What the check says about a boundary, and what it reads off the sources. The
// inference itself is pinned in DcbScopeInferenceTest.

module AddProduct = {
  @schema
  type command = Add({productId: @s.matches(DcbTag.string) string})
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.string) string})
}

module AddNote = {
  @schema
  type event =
    | NoteAdded({
        noteId: @s.matches(DcbTag.string) string,
        authorId: @s.matches(DcbTag.string) string,
      })
}

module Composite = {
  @schema
  type event =
    | Deployed({
        environment: @s.matches(DcbTag.compositePartitionMember(~position=0)) string,
        platform: @s.matches(DcbTag.compositePartitionMember(~position=1)) string,
      })
}

let slice = (name, ~command: S.t<'c>, ~event: S.t<'e>): DcbTag.sliceSchemas => {
  name,
  commandSchema: command->S.castToUnknown,
  consumedEventSchema: event->S.castToUnknown,
  eventSchema: event->S.castToUnknown,
}

let addProduct = slice(
  "AddProduct",
  ~command=AddProduct.commandSchema,
  ~event=AddProduct.eventSchema,
)
let addNote = slice("AddNote", ~command=S.literal("Add"), ~event=AddNote.eventSchema)

describe("a boundary", () => {
  testSync("that resolves has no findings and prints its partitions", () => {
    let {findings, scope} = CheckDcbScope.examine([addProduct])
    expect(findings)->toEqual([])
    expect(CheckDcbScope.print(Dict.fromArray([("catalog", scope)])))->toEqual(`{
  "catalog": {
    "partitionBySlice": {
      "AddProduct": "productId"
    },
    "crossPartitionTagKeys": [],
    "crossPartitionPairs": [],
    "partitionKeyByEventType": {
      "ProductAdded": "productId"
    }
  }
}
`)
  })

  testSync("with a slice of two candidate keys reports that slice, once", () => {
    let {findings, scope} = CheckDcbScope.examine([addProduct, addNote])
    expect(findings->Array.map(f => f.kind))->toEqual([CheckDcbScope.Unresolved])
    expect(findings->Array.every(f => f.message->String.startsWith("AddNote — ")))->toBe(true)
    expect(scope.partitionKeyByEventType)->toEqual(Dict.make())
  })

  testSync("with a composite partition records the fields it is made of", () => {
    let {scope} = CheckDcbScope.examine([
      slice("Deploy", ~command=S.literal("Deploy"), ~event=Composite.eventSchema),
    ])
    expect(scope.compositePartition)->toEqual(
      Some({DcbTag.keys: ["environment", "platform"], seps: ["/"]}),
    )
  })
})

describe("what the sources say", () => {
  testSync("an identity's key", () => {
    expect(
      CheckDcbScope.identityKeyIn(`include Reventless.Id.Make({\n  let key = "orderId"\n})\n`),
    )->toEqual(Some("orderId"))
    expect(CheckDcbScope.identityKeyIn("type t = string"))->toEqual(None)
  })

  testSync("the command fields written with @noDcbTag, and no event's", () =>
    expect(
      CheckDcbScope.suppressedFieldsIn(`@@reventless.spec
@schema
type command =
  | Ship({orderId: string, @noDcbTag carrierId: string, @noDcbTag depotId?: string})

@schema
type event = Shipped({orderId: string, @noDcbTag truckId: string})
`),
    )->toEqual(["carrierId", "depotId"])
  )
})
