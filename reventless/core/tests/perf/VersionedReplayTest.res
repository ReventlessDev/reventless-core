// What reading old events costs, held to limits: a replay of 100,000 events with no old
// versions at all (the lookup alone), of 100,000 events three versions behind, and a
// slice's first read of a partition of 100,000 old events. Each is measured against
// the same read as it was before versions existed, in the same run.

open JestGlobals

let count = 100_000

module Current = {
  @schema
  type event = Priced({productId: string, title: string, listed: bool, price: float})
}
module V3 = {
  @schema
  type event = Priced({productId: string, title: string, listed: bool})
  let version = 3
  module Next = Current
  let upcast = (Priced({productId, title, listed})): Next.event => Next.Priced({
    productId,
    title,
    listed,
    price: 0.0,
  })
}
module V2 = {
  @schema
  type event = Priced({productId: string, title: string})
  let version = 2
  module Next = V3
  let upcast = (Priced({productId, title})): Next.event => Next.Priced({
    productId,
    title,
    listed: true,
  })
}
module V1 = {
  @schema
  type event = Priced({productId: string, name: string})
  let version = 1
  module Next = V2
  let upcast = (Priced({productId, name})): Next.event => Next.Priced({productId, title: name})
}

// As the PPX writes them: one typed function per version, straight to the current shape.
let lists = [
  Reventless.EventVersions.ofVersions(
    ~source=Slices,
    ~eventType="Priced",
    ~current=4,
    [
      Reventless.EventVersions.direct(
        ~eventType="Priced",
        ~version=1,
        ~from=V1.eventSchema,
        ~to_=Current.eventSchema,
        v => v->V1.upcast->V2.upcast->V3.upcast,
      ),
    ],
  ),
]
let versioned = Reventless.EventVersions.table(lists)
let empty = Reventless.EventVersions.table([])

let current = i => JSON.Object(
  dict{
    "TAG": JSON.String("Priced"),
    "productId": JSON.String(`p${i->Int.toString}`),
    "title": JSON.String("Lamp"),
    "listed": JSON.Boolean(true),
    "price": JSON.Number(9.5),
  },
)
let old = i => JSON.Object(
  dict{
    "TAG": JSON.String("Priced"),
    "productId": JSON.String(`p${i->Int.toString}`),
    "name": JSON.String("Lamp"),
  },
)

let currents = Array.fromInitializer(~length=count, current)
let olds = Array.fromInitializer(~length=count, old)

// The fastest of five runs, since a busy machine only ever adds time. One run before
// them, so that none carries the compile of the parsers.
let time = (f: unit => unit): float => {
  f()
  Array.fromInitializer(~length=5, _ => {
    let start = Date.now()
    f()
    Date.now() -. start
  })->Array.reduce(Float.Constants.positiveInfinity, (a, b) => Math.min(a, b))
}

let replayToday = () =>
  currents->Array.forEach(json => {
    let _ = json->Message.decodeEventDetails(Current.eventSchema)
  })

let replay = (~table, jsons, ~version) =>
  jsons->Array.forEach(json => {
    let _ =
      json->Message.decodeEvent(
        Current.eventSchema,
        ~versions=() => table,
        ~source=Slices,
        ~version,
      )
  })

describe("reading 100,000 events", () => {
  let today = time(replayToday)

  testSync("with no old versions costs no more than the lookup", () => {
    let ms = time(() => replay(~table=empty, currents, ~version=None))
    Console.log(
      `replay today ${today->Float.toString} ms, without versions ${ms->Float.toString} ms`,
    )
    // The lookup makes it about 1.8 times as long, some 0.2 µs an event.
    expect(ms <= today *. 2.5 +. 50.0)->toBe(true)
  })

  testSync("of old events three versions behind reads each once and writes it once", () => {
    let ms = time(() => replay(~table=versioned, olds, ~version=Some(1)))
    Console.log(`replay of old events ${ms->Float.toString} ms`)
    expect(ms <= today *. 6.0 +. 100.0)->toBe(true)
  })

  testSync("in a slice's first read of a long partition of old events", () => {
    let consumer = Reventless.DcbDecode.makeDecoder(Current.eventSchema, ~versions=() => versioned)
    let plain = Reventless.DcbDecode.makeDecoder(Current.eventSchema, ~versions=() => empty)
    let data = json => json->JSON.Decode.object->Option.getOrThrow
    let currentData = currents->Array.map(data)
    let oldData = olds->Array.map(data)
    let base = time(
      () =>
        currentData->Array.forEach(
          d => {
            let _ = plain.read(~eventType="Priced", ~data=d, ~version=None, ~source=Slices)
          },
        ),
    )
    let ms = time(
      () =>
        oldData->Array.forEach(
          d => {
            let _ = consumer.read(~eventType="Priced", ~data=d, ~version=Some(1), ~source=Slices)
          },
        ),
    )
    Console.log(
      `slice read today ${base->Float.toString} ms, of old events ${ms->Float.toString} ms`,
    )
    expect(ms <= base *. 6.0 +. 100.0)->toBe(true)
  })
})
