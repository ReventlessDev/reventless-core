// In a file of its own, so nothing has decoded a command before it: the formatters
// learn which fields are personal from the schemas, and the first command a process
// takes is printed before it is decoded.
open JestGlobals
open CommandGeneratorFixtures

type consoleObj = {mutable log: string => unit}
@val external _console: consoleObj = "console"

let _ = beforeEach(() => reset())

testPromise("the line of the first command of a process holds no personal value", async () => {
  let captured = []
  let original = _console.log
  _console.log = s => captured->Array.push(s)
  let payload = makeSlicePayload(
    ~command="SetContact",
    ~args=Dict.fromArray([
      ("itemId", JSON.Encode.string("item-1")),
      ("phone", JSON.Encode.string("+4930123456")),
      ("email", JSON.Encode.string("ada@example.com")),
    ]),
  )
  let result = try {
    Ok(await contactSliceGen(payload)->Effect.runPromise)
  } catch {
  | e => Error(e)
  }
  _console.log = original
  result->Result.getOrThrow->ignore
  let line = captured->Array.find(s => s->String.includes("generated command"))->Option.getOr("")
  expect((
    line->String.includes("item-1"),
    line->String.includes("+4930123456"),
    line->String.includes("ada@example.com"),
  ))->toEqual((true, false, false))
})
