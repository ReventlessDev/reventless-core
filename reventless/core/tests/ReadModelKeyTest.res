open JestGlobals

// Two systems may each have a read model of one name; one local platform keeps each under its
// system and its name. A lookup that says its system finds that system's; one that does not
// finds a name only one system has, and none when several have it.

describe("ReadModelKey.of_", () => {
  testSync("joins the system to the name, and keeps a read model of no system by its name", () => {
    expect((
      ReadModelKey.of_(~plugin=Some("Flexibility"), "TellChargerTodo"),
      ReadModelKey.of_(~plugin=None, "Plugins"),
      ReadModelKey.of_(~plugin=Some(""), "Plugins"),
    ))->toEqual(("Flexibility__TellChargerTodo", "Plugins", "Plugins"))
  })

  testSync("current reads the system being built now", () => {
    let kept = ResourceAttribution.within(
      {platform: "p", plugin: "Charging"},
      () => ReadModelKey.current("Sessions"),
    )
    expect((kept, ReadModelKey.current("Sessions")))->toEqual((
      "Charging__Sessions",
      ReadModelKey.of_(~plugin=ResourceAttribution.current.contents.plugin, "Sessions"),
    ))
  })
})

describe("ReadModelKey.nameOf", () => {
  testSync("gives the name a key keeps, and a bare name as it is", () => {
    expect((
      ReadModelKey.nameOf("Flexibility__TellChargerTodo"),
      ReadModelKey.nameOf("Plugins"),
    ))->toEqual(("TellChargerTodo", "Plugins"))
  })
})

describe("ReadModelKey.resolve", () => {
  let keys = [
    "Charging__TellChargerTodo",
    "Flexibility__TellChargerTodo",
    "Sites__Sites",
    "Plugins",
  ]

  testSync("finds the said system's read model of a name two systems have", () => {
    expect((
      ReadModelKey.resolve(keys, ~plugin="Charging", "TellChargerTodo"),
      ReadModelKey.resolve(keys, ~plugin="Flexibility", "TellChargerTodo"),
    ))->toEqual((Some("Charging__TellChargerTodo"), Some("Flexibility__TellChargerTodo")))
  })

  testSync("finds none of a name two systems have when no system is said", () => {
    expect(ReadModelKey.resolve(keys, "TellChargerTodo"))->toEqual(None)
  })

  testSync("finds a name one system has, with or without a system, and a key as it is", () => {
    expect((
      ReadModelKey.resolve(keys, "Sites"),
      ReadModelKey.resolve(keys, ~plugin="Charging", "Sites"),
      ReadModelKey.resolve(keys, "Sites__Sites"),
    ))->toEqual((Some("Sites__Sites"), Some("Sites__Sites"), Some("Sites__Sites")))
  })

  testSync("finds a read model of no system by its name", () => {
    expect((
      ReadModelKey.resolve(keys, "Plugins"),
      ReadModelKey.resolve(keys, ~plugin="Charging", "Plugins"),
      ReadModelKey.resolve(keys, "Unknown"),
    ))->toEqual((Some("Plugins"), Some("Plugins"), None))
  })

  testSync("does not take a name for the end of another (Sites for ChargingSites)", () => {
    expect(ReadModelKey.resolve(["Charging__ChargingSites"], "Sites"))->toEqual(None)
  })
})

describe("ReadModelKey.find", () => {
  testSync("gives the entry under the key resolve finds", () => {
    let d = Dict.fromArray([("Charging__Sessions", 1), ("Flexibility__Sessions", 2)])
    expect((
      d->ReadModelKey.find(~plugin="Flexibility", "Sessions"),
      d->ReadModelKey.find("Sessions"),
    ))->toEqual((Some(2), None))
  })
})
