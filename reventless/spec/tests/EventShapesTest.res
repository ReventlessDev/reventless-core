open JestGlobals

// What a change to an event does to the events a deployment holds, read off two
// records of the event's stored shape.

module Kept = {
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.partition) string, name: string})
}

module NewOptional = {
  @schema
  type event =
    ProductAdded({productId: @s.matches(DcbTag.partition) string, name: string, note?: string})
}

module NewOptionalTagged = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(DcbTag.partition) string,
        name: string,
        categoryId?: @s.matches(DcbTag.string) string,
      })
}

module Renamed = {
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.partition) string, title: string})
}

module Pinned = {
  @schema
  type event =
    | @as("ProductAdded")
    ItemListed({
        @as("productId") itemId: @s.matches(DcbTag.partition) string,
        @as("name") title: string,
      })
}

module NewRequired = {
  @schema
  type event =
    ProductAdded({productId: @s.matches(DcbTag.partition) string, name: string, listed: bool})
}

module Untagged = {
  @schema
  type event = ProductAdded({productId: string, name: string})
}

module NameTagged = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(DcbTag.partition) string,
        name: @s.matches(DcbTag.declared) string,
      })
}

module Personal = {
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(DcbTag.partition) string,
        name: @s.matches(Pii.marked(~subject="productId", S.string)) Pii.t<string>,
      })
}

let slice = (eventSchema: S.t<'e>): DcbTag.sliceSchemas => {
  name: "AddProduct",
  commandSchema: S.literal("Add")->S.castToUnknown,
  consumedEventSchema: S.literal("Nothing")->S.castToUnknown,
  eventSchema: eventSchema->S.castToUnknown,
}

let recordOf = (~versionsOf=?, eventSchema) =>
  EventShapes.ofPlugin(~slices=[slice(eventSchema)], ~aggregates=[], ~versionsOf?)

let findings = (~kept=Kept.eventSchema, current) =>
  EventShapes.unreadable(~where="production holds", ~kept=recordOf(kept), ~current)

let mentions = (fs: array<string>, word: string) => fs->Array.some(f => f->String.includes(word))

describe("a change to an event a kept deployment holds", () => {
  testSync("passes with a new optional field", () =>
    expect(findings(recordOf(NewOptional.eventSchema)))->toEqual([])
  )

  testSync("passes with a new optional tagged field", () =>
    expect(findings(recordOf(NewOptionalTagged.eventSchema)))->toEqual([])
  )

  testSync("changes nothing stored when the rename pins the stored names", () =>
    expect(EventShapes.print(recordOf(Pinned.eventSchema)))->toBe(
      EventShapes.print(recordOf(Kept.eventSchema)),
    )
  )

  testSync("fails on a renamed field, naming the event and both fields", () => {
    let fs = findings(recordOf(Renamed.eventSchema))
    expect(fs->mentions("ProductAdded"))->toBe(true)
    expect(fs->mentions("name removed"))->toBe(true)
    expect(fs->mentions("title added as required"))->toBe(true)
  })

  testSync("fails on a new required field", () =>
    expect(findings(recordOf(NewRequired.eventSchema))->mentions("listed added as required"))->toBe(
      true,
    )
  )

  testSync("fails when a tag key is gone, even with an upcast", () =>
    expect(findings(recordOf(Untagged.eventSchema))->mentions("no longer tags it productId"))->toBe(
      true,
    )
  )

  testSync("fails when a field old events carry is tagged", () =>
    expect(
      findings(recordOf(NameTagged.eventSchema))->mentions("which stored events carry untagged"),
    )->toBe(true)
  )

  testSync("fails when a field is newly marked personal", () =>
    expect(findings(recordOf(Personal.eventSchema))->mentions("newly marked @pii"))->toBe(true)
  )

  testSync("passes with an upcast whose old version is what is stored", () => {
    let kept = recordOf(Kept.eventSchema)
    let keptShape = (kept.logs->Dict.getUnsafe("slices")->Dict.getUnsafe("ProductAdded")).shape
    let current = recordOf(
      NewRequired.eventSchema,
      ~versionsOf=(~log as _, ~eventType as _) => Some({
        current: 2,
        old: dict{"1": keptShape},
      }),
    )
    expect(EventShapes.unreadable(~where="production holds", ~kept, ~current))->toEqual([])
  })

  testSync("fails with a higher version but no upcast from the stored one", () => {
    let current = recordOf(
      NewRequired.eventSchema,
      ~versionsOf=(~log as _, ~eventType as _) => Some({
        current: 3,
        old: dict{},
      }),
    )
    expect(findings(current)->mentions("no upcast from version 1"))->toBe(true)
  })

  testSync("fails when the code is older than what is stored", () => {
    let kept = recordOf(
      Kept.eventSchema,
      ~versionsOf=(~log as _, ~eventType as _) => Some({
        current: 2,
        old: dict{},
      }),
    )
    let current = recordOf(Kept.eventSchema)
    expect(
      EventShapes.unreadable(~where="production holds", ~kept, ~current)->mentions("older"),
    )->toBe(true)
  })

  testSync("fails when an aggregate's event is gone, which its replay reads", () => {
    let kept = EventShapes.ofPlugin(
      ~slices=[],
      ~aggregates=[("Product", Kept.eventSchema->S.castToUnknown)],
    )
    let current = EventShapes.ofPlugin(
      ~slices=[],
      ~aggregates=[("Product", S.literal("Other")->S.castToUnknown)],
    )
    expect(
      EventShapes.unreadable(~where="production holds", ~kept, ~current)->mentions("no such event"),
    )->toBe(true)
  })

  testSync("reads its record back as it wrote it", () => {
    let record = recordOf(Personal.eventSchema)
    expect(record->EventShapes.print->EventShapes.parse->Result.map(EventShapes.print))->toEqual(
      Ok(EventShapes.print(record)),
    )
  })
})

// The kept deployments are read off the branches that feed them.
describe("check-event-shapes against a repository", () => {
  let gitIn = (cwd, args) => {
    let _ = NodeChildProcess.execFileSync(
      "git",
      ["-c", "user.email=t@example.com", "-c", "user.name=t"]->Array.concat(args),
      {cwd, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"]},
    )
  }
  let app = () => {
    let dir = NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "event-shapes-"]))
    NodeFs.mkdirSync(NodePath.join([dir, "catalog"]), {recursive: true})
    gitIn(dir, ["init", "-q", "-b", "main"])
    dir
  }
  let commitRecord = (dir, record) => {
    NodeFs.writeFileSync(
      NodePath.join([dir, "catalog", CheckEventShapes.fileName]),
      record->EventShapes.print,
    )
    gitIn(dir, ["add", "-A"])
    gitIn(dir, ["commit", "-q", "-m", "shapes"])
  }
  let findingsIn = (dir, current) =>
    CheckEventShapes.keptRefs(~appDir=dir)->Result.flatMap(refs =>
      CheckEventShapes.keptFindings(~pluginDir=NodePath.join([dir, "catalog"]), ~refs, current)
    )

  testSync("compares with what the production branch holds", () => {
    let dir = app()
    commitRecord(dir, recordOf(Kept.eventSchema))
    let found = findingsIn(dir, recordOf(Renamed.eventSchema))
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(found->Result.map(fs => fs->mentions("main holds")))->toEqual(Ok(true))
  })

  testSync("keeps nothing while production holds no record", () => {
    let dir = app()
    NodeFs.writeFileSync(NodePath.join([dir, "README"]), "app")
    gitIn(dir, ["add", "-A"])
    gitIn(dir, ["commit", "-q", "-m", "start"])
    let found = findingsIn(dir, recordOf(Renamed.eventSchema))
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(found)->toEqual(Ok([]))
  })

  testSync("refuses a first upcast while production's framework reads no versions", () => {
    let dir = app()
    commitRecord(dir, {...recordOf(Kept.eventSchema), readsVersions: false})
    let upcast = recordOf(
      NewRequired.eventSchema,
      ~versionsOf=(~log as _, ~eventType as _) => Some({
        current: 2,
        old: dict{
          "1": (
            recordOf(Kept.eventSchema).logs
            ->Dict.getUnsafe("slices")
            ->Dict.getUnsafe("ProductAdded")
          ).shape,
        },
      }),
    )
    let found = findingsIn(dir, upcast)
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(found->Result.map(fs => fs->mentions("first upcast")))->toEqual(Ok(true))
  })

  let firstUpcast = () =>
    recordOf(NewRequired.eventSchema, ~versionsOf=(~log as _, ~eventType as _) => Some({
      current: 2,
      old: dict{},
    }))

  testSync("refuses a first upcast in the change that brings the first record", () => {
    let dir = app()
    NodeFs.writeFileSync(NodePath.join([dir, "catalog", "package.json"]), "{}")
    gitIn(dir, ["add", "-A"])
    gitIn(dir, ["commit", "-q", "-m", "start"])
    let found = findingsIn(dir, firstUpcast())
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(found->Result.map(fs => fs->mentions("first upcast")))->toEqual(Ok(true))
  })

  testSync("accepts a first upcast while production's branch does not have the plugin", () => {
    let dir = app()
    NodeFs.writeFileSync(NodePath.join([dir, "README"]), "app")
    gitIn(dir, ["add", "-A"])
    gitIn(dir, ["commit", "-q", "-m", "start"])
    let found = findingsIn(dir, firstUpcast())
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(found)->toEqual(Ok([]))
  })

  testSync("refuses to guess about a branch it cannot read", () => {
    let dir = app()
    commitRecord(dir, recordOf(Kept.eventSchema))
    NodeFs.writeFileSync(
      NodePath.join([dir, "environments.yaml"]),
      "environments:\n  - { name: production, purpose: production, branch: release }\n",
    )
    let found = findingsIn(dir, recordOf(Kept.eventSchema))
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(
      switch found {
      | Error(e) => e->String.includes("git fetch origin release")
      | Ok(_) => false
      },
    )->toBe(true)
  })
})

describe("a start on logs recorded before", () => {
  testSync("keeps an event type the code no longer has", () => {
    let logged = recordOf(Kept.eventSchema)
    let current = EventShapes.ofPlugin(~slices=[], ~aggregates=[])
    expect(
      EventShapes.start(~logged, ~current, ~where="the logs hold")->Result.map(EventShapes.print),
    )->toEqual(Ok(EventShapes.print({...logged, logs: logged.logs})))
  })

  testSync("is refused on a shape changed at the same version", () =>
    expect(
      EventShapes.start(
        ~logged=recordOf(Kept.eventSchema),
        ~current=recordOf(NewRequired.eventSchema),
        ~where="the logs hold",
      )->Result.isError,
    )->toBe(true)
  )
})

module Colors = {
  @schema
  type color = Red | Green
  @schema
  type line = {sku: string}
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(DcbTag.partition) string,
        name: string,
        color: color,
        lines: array<line>,
      })
}

module MoreColors = {
  @schema
  type color = Red | Green | Blue
  @schema
  type line = {sku: string, note?: string}
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(DcbTag.partition) string,
        name: string,
        color: color,
        lines: array<line>,
        nickname?: @s.matches(Pii.marked(~subject="productId", S.string)) Pii.t<string>,
      })
}

module FewerColors = {
  @schema
  type color = Red
  @schema
  type line = {sku: string}
  @schema
  type event =
    | ProductAdded({
        productId: @s.matches(DcbTag.partition) string,
        name: string,
        color: color,
        lines: array<line>,
      })
}

// A field that is one of several cases, some with fields of their own.
module WithOrigin = {
  @schema
  type origin = Default | Configured({ruleId: string})
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.partition) string, origin: origin})
}

module WithOriginRenamed = {
  @schema
  type origin = Default | Configured({rule: string})
  @schema
  type event = ProductAdded({productId: @s.matches(DcbTag.partition) string, origin: origin})
}

describe("a field whose cases have fields", () => {
  let start = (kept, current) =>
    EventShapes.start(~logged=recordOf(kept), ~current=recordOf(current), ~where="the logs hold")

  testSync("starts again on the record it wrote", () =>
    expect(
      start(WithOrigin.eventSchema, WithOrigin.eventSchema)->Result.map(EventShapes.print),
    )->toEqual(Ok(recordOf(WithOrigin.eventSchema)->EventShapes.print))
  )

  testSync("is refused when a field of a case changed", () =>
    expect(start(WithOrigin.eventSchema, WithOriginRenamed.eventSchema)->Result.isError)->toBe(true)
  )
})

describe("a change inside a field", () => {
  testSync(
    "passes with a new case, a new optional field in a list, and a new optional personal field",
    () =>
      expect(
        EventShapes.unreadable(
          ~where="production holds",
          ~kept=recordOf(Colors.eventSchema),
          ~current=recordOf(MoreColors.eventSchema),
        ),
      )->toEqual([]),
  )

  testSync("fails when a case is gone", () =>
    expect(
      EventShapes.unreadable(
        ~where="production holds",
        ~kept=recordOf(Colors.eventSchema),
        ~current=recordOf(FewerColors.eventSchema),
      )->mentions("lost a case"),
    )->toBe(true)
  )
})

describe("a corrected upcast", () => {
  testSync("names the event whose corrected number rose", () => {
    let committed = recordOf(Kept.eventSchema)
    let current = recordOf(
      Kept.eventSchema,
      ~versionsOf=(~log as _, ~eventType as _) => Some({
        current: 1,
        old: dict{},
        corrected: 1,
      }),
    )
    expect(EventShapes.corrections(~committed, ~current))->toEqual(["ProductAdded (slices)"])
    expect(EventShapes.corrections(~committed=current, ~current))->toEqual([])
  })
})

describe("versions given up on purpose", () => {
  let keptShape = (
    recordOf(Kept.eventSchema).logs->Dict.getUnsafe("slices")->Dict.getUnsafe("ProductAdded")
  ).shape
  // A shared deployment stored version 2; the code is at 3 and leads from 1 only.
  let shared = recordOf(Kept.eventSchema, ~versionsOf=(~log as _, ~eventType as _) => Some({
    current: 2,
    old: dict{"1": keptShape},
  }))
  let current = {
    ...recordOf(NewRequired.eventSchema, ~versionsOf=(~log as _, ~eventType as _) => Some({
      current: 3,
      old: dict{"1": keptShape},
    })),
    givenUp: [EventShapes.givenUpLine(~log="slices", ~eventType="ProductAdded", ~from=2, ~to_=2)],
  }

  testSync("are accepted where a deployment other than production stored them", () =>
    expect(
      EventShapes.unreadable(~where="alpha holds", ~kept=shared, ~current, ~production=false),
    )->toEqual([])
  )

  testSync("are never accepted where production stored them", () =>
    expect(
      EventShapes.unreadable(
        ~where="main holds",
        ~kept=shared,
        ~current,
        ~production=true,
      )->mentions("no upcast from version 2"),
    )->toBe(true)
  )

  testSync("are refused by the command while production holds one of them", () => {
    let dir = NodeFs.mkdtempSync(NodePath.join([NodeOs.tmpdir(), "give-up-"]))
    NodeFs.mkdirSync(NodePath.join([dir, "catalog"]), {recursive: true})
    let git = args => {
      let _ = NodeChildProcess.execFileSync(
        "git",
        ["-c", "user.email=t@example.com", "-c", "user.name=t"]->Array.concat(args),
        {cwd: dir, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"]},
      )
    }
    git(["init", "-q", "-b", "main"])
    NodeFs.writeFileSync(
      NodePath.join([dir, "catalog", CheckEventShapes.fileName]),
      shared->EventShapes.print,
    )
    git(["add", "-A"])
    git(["commit", "-q", "-m", "shapes"])
    let refused =
      CheckEventShapes.keptRefs(~appDir=dir)->Result.map(
        refs =>
          CheckEventShapes.giveUpLine(
            ~pluginDir=NodePath.join([dir, "catalog"]),
            ~refs,
            ~current,
            "ProductAdded:2-2",
          ),
      )
    NodeFs.rmSync(dir, {recursive: true, force: true})
    expect(
      switch refused {
      | Ok(Some(Error(e))) => e->String.includes("production's versions are never given up")
      | _ => false
      },
    )->toBe(true)
  })
})
