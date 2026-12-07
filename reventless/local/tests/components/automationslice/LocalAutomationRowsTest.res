// How an automation that works through a view reads its rows locally: the view's
// equality lookup on the first field, every other field compared on what it returns.

open JestGlobals

module Bus = LocalBus.Make()
module Rows = LocalAutomationRows.Make(Bus)

let row = (basketId, categoryId, tier) =>
  JSON.Encode.object(
    Dict.fromArray([
      ("basketId", JSON.Encode.string(basketId)),
      ("categoryId", JSON.Encode.string(categoryId)),
      ("tier", JSON.Encode.string(tier)),
    ]),
  )
let rows = [row("b1", "shoes", "gold"), row("b2", "hats", "gold"), row("b3", "shoes", "basic")]
let lookups = ref([])

Bus.registerQueryDbScan("OpenBaskets", () => rows)
Bus.registerQueryDbIndexLookup("OpenBaskets", (field, value) => {
  lookups := lookups.contents->Array.concat([(field, value)])
  rows->Array.filter(r =>
    r->JSON.Decode.object->Option.flatMap(d => d->Dict.get(field)) == Some(JSON.String(value))
  )
})

let read = Rows.readerFor(~slice="PriceBaskets")->Option.getOrThrow
let basketIds = rows =>
  rows->Array.filterMap(r =>
    r
    ->JSON.Decode.object
    ->Option.flatMap(d => d->Dict.get("basketId"))
    ->Option.flatMap(JSON.Decode.string)
  )

describe("the local reader of a view's rows", () => {
  beforeEach(() => lookups := [])

  test("reads by the first field's lookup and compares the rest", async () => {
    let found = await read(~view="OpenBaskets", ~where=[("categoryId", "shoes"), ("tier", "gold")])
    expect(basketIds(found))->toEqual(["b1"])
    expect(lookups.contents)->toEqual([("categoryId", "shoes")])
  })

  test("a view the platform does not keep is a failed read", async () => {
    let failed = switch await read(~view="Nowhere", ~where=[]) {
    | _ => false
    | exception _ => true
    }
    expect(failed)->toBe(true)
  })
})
