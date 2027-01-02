// The codec both projection entry points put over the JSON store: the read-model
// Lambda's operations come from here directly, a state view's through its handler.

open JestGlobals

@schema
type priced = {total: Reventless.Money.t}

let eur = minorUnits => Reventless.Money.ofMinorUnits(~minorUnits, ~currency=EUR)

let rowWith = (field, count) =>
  JSON.Encode.object(
    Dict.fromArray([
      (
        "total",
        JSON.Encode.object(
          Dict.fromArray([
            (field, JSON.Encode.float(count)),
            ("currency", JSON.Encode.string("EUR")),
          ]),
        ),
      ),
    ]),
  )
let stored = amount => rowWith("amount", amount)

let opsOver = (rows: array<JSON.t>) => {
  let saved: array<JSON.t> = []
  let base: ReventlessCore.QueryDb_Adapter.operations = {
    load: async _ => Ok(rows),
    loadStream: _ => Stream.fromIterable(rows),
    save: async (_, state, _, _) => {
      saved->Array.push(state)
      Ok()
    },
    saveBatch: async items => {
      items->Array.forEach(((_, state, _)) => saved->Array.push(state))
      Ok()
    },
    count: async (_, _, _) => Ok(0),
    delete: async (_, _) => Ok(),
    deleteBatch: async _ => Ok(),
  }
  let ops =
    base->ProjectionEntryPoint_Ops.withStateCodec(
      ~comp="ReadModel(Priced)",
      ~stateSchema=Some(pricedSchema),
    )
  (ops, saved)
}

describe("ProjectionEntryPoint_Ops.withStateCodec", () => {
  test("save and saveBatch store the written form", async () => {
    let (ops, saved) = opsOver([])
    let _ = await ops.save("p1", {total: eur(1050.0)}, ReventlessCore.QueryDb.Any, None)
    let _ = await ops.saveBatch([
      ("p2", {total: eur(200.0)}, None),
      ("p3", {total: eur(5.0)}, None),
    ])
    expect(saved)->toEqual([stored(10.5), stored(2.0), stored(0.05)])
  })

  test("load and loadStream give the typed state", async () => {
    let (ops, _) = opsOver([stored(10.5)])
    expect(await ops.load("p1"))->toEqual(Ok([{total: eur(1050.0)}]))
    let streamed = await ops.loadStream("p1")->Stream.runCollect->Effect.runPromise
    expect(streamed)->toEqual([{total: eur(1050.0)}])
  })

  test("a row that does not fit its schema is an error, not a state", async () => {
    let (ops, _) = opsOver([rowWith("minorUnits", 1050.0)])
    let result = await ops.load("p1")
    expect(result->Result.isError)->toBe(true)
  })
})
