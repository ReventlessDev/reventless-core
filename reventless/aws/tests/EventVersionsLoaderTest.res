// A deployed function loads the old versions of its plugins' events at its start, from
// the list its code archive carries, and fails at its start when the archive holds a
// versions module the list leaves out.

open JestGlobals

module EV = Reventless.EventVersions

@module("./versionsArchive.mjs") external makeArchive: bool => string = "makeArchive"
@module("./versionsArchive.mjs") external makeLinkedArchive: unit => string = "makeLinkedArchive"
@module("./versionsArchive.mjs") external shellSource: string => string = "shellSource"
@module("./versionsArchive.mjs") external writeList: (string, string) => unit = "writeList"
@module("./versionsArchive.mjs")
external importFrom: string => string => promise<unknown> = "importFrom"

let url = "@fixture/shop/src/PluginEventVersions.res.mjs"
let list = `["${url}"]`

let refusal = async (run: unit => promise<'a>): option<string> =>
  switch await run() {
  | _ => None
  | exception EventVersionsLoader.NotGiven(urls) => Some(EventVersionsLoader.message(urls))
  }

let json = text => text->JSON.parseOrThrow

describe("EventVersionsLoader", () => {
  afterAll(() => EV.reset())

  testSync("reads the list and the package a module is in", () => {
    expect(EventVersionsLoader.given(Some(list)))->toEqual([url])
    expect(EventVersionsLoader.given(None))->toEqual([])
    expect(EventVersionsLoader.packageOf(url))->toEqual("@fixture/shop")
    expect(EventVersionsLoader.packageOf("@a/b/src/C.res.mjs#Make"))->toEqual("@a/b")
    expect(EventVersionsLoader.packageOf("plain/src/C.res.mjs"))->toEqual("plain")
  })

  testSync("a plugin without versions changes no archive", () => {
    EV.reset()
    expect(EventVersionsLoader.content())->toEqual(None)
  })

  // The fixture registers as it loads, once per test run: the refusals come first.
  test(
    "a function whose archive holds a versions module its list leaves out fails at its start",
    async () => {
      let root = makeArchive(true)
      let message = await refusal(
        () => EventVersionsLoader.ready(~root, ~loadModule=importFrom(root)),
      )
      expect(message->Option.mapOr(false, m => m->String.includes(url)))->toBe(true)
      expect(EV.modules())->toEqual([])
    },
  )

  test("a package the archive links to counts as one of its packages", async () => {
    let root = makeLinkedArchive()
    expect(EventVersionsLoader.archivePackages(~root))->toEqual(["@fixture/shop"])
    let message = await refusal(
      () => EventVersionsLoader.ready(~root, ~loadModule=importFrom(root)),
    )
    expect(message->Option.mapOr(false, m => m->String.includes(url)))->toBe(true)
  })

  test("an archive without versions modules loads nothing", async () => {
    let root = makeArchive(false)
    expect(await EventVersionsLoader.ready(~root, ~loadModule=importFrom(root)))->toEqual([])
    expect(EV.modules())->toEqual([])
  })

  test(
    "a listed module is loaded at the start, and the function reads old events as current",
    async () => {
      EV.reset()
      let root = makeArchive(true)
      writeList(root, list)
      expect(await EventVersionsLoader.ready(~root, ~loadModule=importFrom(root)))->toEqual([url])
      expect(EV.modules())->toEqual([url])
      let table = EV.current()

      // A slice's event, as every view, automation and decision reads it: by the log its
      // meta names.
      expect(
        table->EV.read(
          ~source=EV.sourceOf("ShopDcbEventLog"),
          ~eventType="ItemAdded",
          ~version=None,
          json(`{"TAG":"ItemAdded","name":"Lamp"}`),
        ),
      )->toEqual(Ok(json(`{"TAG":"ItemAdded","title":"Lamp"}`)))

      // An aggregate's event: its name is registered, so it reads the aggregate's log.
      expect(EV.sourceOf("Shelf"))->toEqual(EV.Aggregate("Shelf"))
      expect(
        table->EV.read(
          ~source=EV.sourceOf("Shelf"),
          ~eventType="Stocked",
          ~version=Some(1),
          json(`{"TAG":"Stocked","count":"3"}`),
        ),
      )->toEqual(Ok(json(`{"TAG":"Stocked","count":3}`)))

      // The two command functions store events with their version.
      expect(
        table->EV.stampOf(~source=SlicesOf("ShopDcbEventLog"), ~eventType="ItemAdded"),
      )->toEqual(Some(2))
      expect(table->EV.stampOf(~source=Aggregate("Shelf"), ~eventType="Stocked"))->toEqual(Some(2))
    },
  )

  test(
    "a deploy lists the modules and carries their packages in every archive that loads them",
    async () => {
      let root = makeArchive(true)
      Util_Bundle.packageRootCache->Dict.set("@fixture/shop", `${root}/node_modules/@fixture/shop`)
      let build = (~bundleRuntimeExtensions, ~readsAppEvents=true) =>
        Util_Bundle.buildCodeArchive(
          ~entryPointModule="@reventlessdev/reventless-aws/src/adapter/Runtime/Entry.res.mjs",
          ~packageDirs=Dict.make(),
          ~bundleRuntimeExtensions,
          ~readsAppEvents,
        ).sourceCodeHash
      let withVersions = build(~bundleRuntimeExtensions=true)
      let support = build(~bundleRuntimeExtensions=false)
      // A function that reads no app event gets the list, not the packages.
      let listOnly = build(~bundleRuntimeExtensions=true, ~readsAppEvents=false)
      expect(EventVersionsLoader.content())->toEqual(Some(list))
      expect(listOnly != withVersions)->toBe(true)
      EV.reset()
      expect(build(~bundleRuntimeExtensions=true) != withVersions)->toBe(true)
      expect(build(~bundleRuntimeExtensions=true, ~readsAppEvents=false) != listOnly)->toBe(true)
      expect(build(~bundleRuntimeExtensions=false))->toEqual(support)
    },
  )

  // Every function that reads or stores an app's event: each shell awaits the seam that
  // loads the versions before it builds the handlers that read them.
  testSync("every entry shell that reads or stores an app's event waits for the versions", () => {
    let shells = [
      "AggregateEntryPoint.mjs",
      "DcbCommandTopicEntryPoint.mjs",
      "StateViewSliceEntryPoint.mjs",
      "ReadModelEntryPoint.mjs",
      "EventCollectorEntryPoint.mjs",
      "AutomationSliceEntryPoint.mjs",
      "EventMapperEntryPoint.mjs",
      "SideEffectEntryPoint.mjs",
      "CounterEntryPoint.mjs",
    ]
    expect(
      shells->Array.filter(
        shell => !(shellSource(shell)->String.includes("await runtimeExtensionsReady")),
      ),
    )->toEqual([])
    expect(
      shellSource("RuntimeExtensionsReady.mjs")->String.includes("await eventVersionsReady("),
    )->toBe(true)
  })
})
