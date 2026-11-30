// A view's stored row is read by its shape: a rule tightened on a field the view
// stores after the row was written still lets the row be read and updated.

open JestGlobals
open Reventless.Projection

@schema
type lifecycle =
  | Open
  | Closed

// The rule as it is now: a line has at least one seat. The row below was stored
// when zero was allowed.
@schema
type line = {
  lineId: string,
  seats: @s.matches(Reventless.Count.atLeast(1)) int,
  lifecycle: lifecycle,
  trail: Reventless.Lifecycle.Trail.t<lifecycle>,
}

module LinesSpec = {
  module Id = Reventless.Id.StringPure
  let name = "StoredRowLines"
  let moduleUrl: string = %raw(`import.meta.url`)
  @schema
  type state = line
  let config = Reventless.ReadModel.config()
  let subIdConfig = None
}

module Lines = QueryDb_Operations.Make(
  LinesSpec,
  {
    let jsonOps = QueryDbFixtures.mockJsonOps
  },
)

let ops: QueryDb.operations<string, line> = {
  load: Lines.load,
  loadStream: Lines.loadStream,
  save: Lines.save,
  saveBatch: Lines.saveBatch,
  count: Lines.count,
  delete: Lines.delete,
  deleteBatch: Lines.deleteBatch,
}

let stored = `{"lineId":"l-1","seats":0,"lifecycle":"Open","trail":[]}`->JSON.parseOrThrow

let storeRow = () => {
  QueryDbFixtures.reset()
  QueryDbFixtures.store.contents->Dict.set("l-1", [stored])
}

let refuses = (read: unit => 'a): bool =>
  switch read() {
  | _ => false
  | exception _ => true
  }

let storedRow = () =>
  QueryDbFixtures.store.contents
  ->Dict.get("l-1")
  ->Option.flatMap(rows => rows->Array.get(0))
  ->Option.flatMap(JSON.Decode.object)

describe("a rule tightened on a field a view stores", () => {
  testSync("still refuses the value where it enters", () =>
    expect(refuses(() => stored->Message.decode(lineSchema)))->toBe(true)
  )

  testPromise("leaves the stored row readable", async () => {
    storeRow()
    let loaded = await Lines.load("l-1")
    let streamed = await Lines.loadStream("l-1")->Stream.runCollect->Effect.runPromise
    expect((
      loaded->Result.map(rows => rows->Array.map(r => r.seats)),
      streamed->Array.length,
    ))->toEqual((Ok([0]), 1))
  })

  testPromise("lets an update read the row, rewrite it and store it", async () => {
    storeRow()
    let action =
      Update("l-1", (l: line) => {...l, lifecycle: Closed})->Projection.rewriteAction(
        ~at="2026-03-02T10:00:00Z",
        lineSchema,
      )
    let result = await Projection.handleAction(action, ops, None)
    let row = storedRow()
    expect((
      result,
      row->Option.flatMap(r => r->Dict.get("seats")),
      row->Option.flatMap(r => r->Dict.get("lifecycle")),
    ))->toEqual((Ok(), Some(JSON.Number(0.0)), Some(JSON.String("Closed"))))
  })

  testSync("applies the rule again once the row is read", () => {
    storeRow()
    expect((
      Reventless.Semantic.isReadingRecorded(),
      refuses(() => stored->Message.decode(lineSchema)),
    ))->toEqual((false, true))
  })
})
