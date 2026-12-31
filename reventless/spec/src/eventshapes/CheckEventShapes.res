/***
`check-event-shapes`: whether each plugin's events can still be read where they are kept.

Every plugin keeps an `event-shapes.json` beside its `package.json`: the stored shape,
version, tag keys and partition of each event type (`EventShapes`). The check

- fails when the file is stale, as the other committed checks do (`--update` rewrites it);
- compares the file with the one on the branch that feeds each kept deployment:
  production, and once the app is in production its shared deployments too, as
  `environments.yaml` beside the plugins says (without it, the `main` or `prod`
  branch is production). An app whose production branch holds no file is not in
  production, and nothing is kept;
- refuses a first upcast while production's record says its framework reads no versions.

Usage, in this repository:

```
pnpm run check:event-shapes           # fail on a change kept events cannot be read through
pnpm run check:event-shapes:update    # rewrite every plugin's event-shapes.json
```

and against an app, through the binary this package ships:

```
check-event-shapes --root .
```
*/

let fileName = "event-shapes.json"

type args = {update: bool, roots: array<string>, giveUp: array<string>}

let usage = `Usage: check-event-shapes [--root <dir>]... [--update] [--give-up <Event>:<from>-<to>]...

  --root <dir>        an app whose plugins are checked; repeatable.
                      Without one, every directory under ./examples
  --update            rewrite each plugin's event-shapes.json instead of comparing it
  --give-up <spec>    with --update: record that versions <from> to <to> of an event were
                      given up on purpose (ProductAdded:2-3). Production may hold none of
                      them, and the versions file holds none of them any more; every other
                      deployment that stored them is reset

A stale file, a change the kept deployments' events cannot be read through, and an
unreadable plugin exit 1.`

let parseArgs = (argv: array<string>): result<args, string> =>
  CliArgs.parse(~bools=["update"], ~lists=["root", "give-up"], argv)
  ->Result.flatMap(CliArgs.noPositionals)
  ->Result.map(a => {
    update: a->CliArgs.bool("update"),
    roots: a->CliArgs.strings("root"),
    giveUp: a->CliArgs.strings("give-up"),
  })

let cli: CliArgs.cli<args> = {bin: "check-event-shapes", usage, parse: parseArgs}

// ── Plugins ─────────────────────────────────────────────────────────────────

type loaded = {
  ok: bool,
  error?: string,
  slices?: array<DcbTag.sliceSchemas>,
  aggregates?: array<(string, S.t<unknown>)>,
  versions?: array<EventVersions.t>,
}

@module("./loadPluginEvents.mjs")
external loadPluginEvents: string => promise<loaded> = "loadPluginEvents"

/** The plugins of an app: its directories with a composition root. */
let pluginDirsIn = (appDir: string): array<string> =>
  switch NodeFs.readdirSync(appDir, {withFileTypes: true}) {
  | entries =>
    entries
    ->Array.filter(e => e->NodeFs.isDirectory)
    ->Array.map(e => NodePath.join([appDir, e->NodeFs.direntName]))
    // A deploy wrapper (generated with `generate-plugin --aws`) stores the events of the
    // plugin it wraps, which is checked on its own.
    ->Array.filter(dir =>
      NodePath.join([dir, "src", "Plugin.res"])->NodeFs.existsSync &&
        !(
          switch NodeFs.readFileSync(NodePath.join([dir, "package.json"])) {
          | text => text->String.includes("generate-plugin --aws")
          | exception _ => false
          }
        )
    )
    ->Array.toSorted(String.compare)
  | exception _ => []
  }

let appDirs = (given: array<string>): array<string> =>
  switch given {
  | [] =>
    let examples = NodePath.join([NodeProcess.cwd(), "examples"])
    switch NodeFs.readdirSync(examples, {withFileTypes: true}) {
    | entries =>
      entries
      ->Array.filter(e => e->NodeFs.isDirectory)
      ->Array.map(e => NodePath.join([examples, e->NodeFs.direntName]))
      ->Array.toSorted(String.compare)
    | exception _ => []
    }
  | given => given->Array.map(dir => NodePath.resolve([dir]))
  }

/** The record a built plugin's schemas make. */
let recordOf = (loaded: loaded): EventShapes.file =>
  EventShapes.ofPlugin(
    ~slices=loaded.slices->Option.getOr([]),
    ~aggregates=loaded.aggregates->Option.getOr([]),
    ~versionsOf=EventShapes.versionsFrom(loaded.versions->Option.getOr([])),
  )

// ── What the kept deployments hold ──────────────────────────────────────────

let git = (~cwd, args) => DeploymentProvenance.run(~cwd, args)

/** A ref a kept deployment is fed from, and whether it feeds production. */
type keptRef = {label: string, ref: string, production: bool}

/** The ref of a branch as the remote has it. A checkout with no remote reads its own
    branch; one with a remote never does, since an unpushed local branch is not what
    the deployment holds. */
let branchRef = (~cwd, branch: string): option<string> => {
  let ref =
    git(~cwd, ["remote", "get-url", "origin"])->Option.isSome
      ? `refs/remotes/origin/${branch}`
      : `refs/heads/${branch}`
  git(~cwd, ["rev-parse", "--verify", "--quiet", ref])->Option.map(_ => ref)
}

/** The newest tag that matches a pattern. */
let newestTag = (~cwd, pattern: string): option<string> =>
  git(~cwd, ["tag", "--list", "--sort=-creatordate"])
  ->Option.mapOr([], out => out->String.split("\n"))
  ->Array.find(tag => tag != "" && Environments.matches(~pattern, tag))
  ->Option.map(tag => `refs/tags/${tag}`)

/** What the remote says it has under `refs/<kind>/`, when the checkout does not:
    `None` when it cannot be asked. */
let remoteNames = (~cwd, kind: string): option<array<string>> =>
  git(~cwd, ["ls-remote", kind == "heads" ? "--heads" : "--tags", "origin"])->Option.map(out =>
    out
    ->String.split("\n")
    ->Array.filterMap(line =>
      line->String.split(`refs/${kind}/`)->Array.get(1)->Option.map(String.trim)
    )
  )

let isPattern = (name: string) => name->String.includes("*")

/** A ref that feeds a deployment: found, absent everywhere (it holds nothing yet), or
    on the remote but not in this checkout. */
type found = Found(string) | Absent | NotFetched(string)

let findBranch = (~cwd, branch: string): found =>
  switch branchRef(~cwd, branch) {
  | Some(ref) => Found(ref)
  | None =>
    switch remoteNames(~cwd, "heads") {
    | Some(names) if !(names->Array.includes(branch)) => Absent
    | _ => NotFetched(`git fetch origin ${branch}`)
    }
  }

let findTag = (~cwd, pattern: string): found =>
  switch newestTag(~cwd, pattern) {
  | Some(ref) => Found(ref)
  | None =>
    switch remoteNames(~cwd, "tags") {
    | Some(names) if !(names->Array.some(tag => Environments.matches(~pattern, tag))) => Absent
    | _ => NotFetched("git fetch --tags origin")
    }
  }

/** The refs the kept deployments of an app are fed from. Without an
    `environments.yaml`, only a `main` or `prod` branch, which feeds production. */
let keptRefs = (~appDir: string): result<array<keptRef>, string> => {
  let cwd = appDir
  let envPath = NodePath.join([appDir, Environments.fileName])
  if envPath->NodeFs.existsSync {
    switch Environments.parseFile(envPath) {
    | Error(e) => Error(`${envPath}: ${e}`)
    | Ok(environments) =>
      environments
      ->Array.filterMap(({name, purpose, feed}) =>
        switch feed {
        | Shared({branch: Some(branch)}) if !isPattern(branch) =>
          Some((name, purpose, findBranch(~cwd, branch)))
        | Shared({tags: Some(pattern)}) => Some((name, purpose, findTag(~cwd, pattern)))
        | Shared(_) | ReviewOf(_) => None
        }
      )
      ->Array.reduce(Ok([]), (acc, (name, purpose, found)) =>
        switch (acc, found) {
        | (Error(_), _) => acc
        | (Ok(refs), Found(ref)) =>
          Ok(refs->Array.concat([{label: name, ref, production: purpose == Production}]))
        | (Ok(_), Absent) => acc
        | (Ok(_), NotFetched(fetch)) =>
          Error(`the branch or tag that feeds ${name} cannot be read here; run \`${fetch}\``)
        }
      )
    }
  } else {
    Ok(
      ["main", "prod"]->Array.filterMap(branch =>
        branchRef(~cwd, branch)->Option.map(ref => {label: branch, ref, production: true})
      ),
    )
  }
}

/** The record a ref holds for a plugin, if it holds one. */
let recordAt = (~pluginDir: string, ref: string): result<option<EventShapes.file>, string> => {
  let cwd = pluginDir
  switch git(~cwd, ["rev-parse", "--show-prefix"]) {
  | None => Error(`${pluginDir} is not in a git checkout`)
  | Some(prefix) =>
    switch git(~cwd, ["show", `${ref}:${prefix}${fileName}`]) {
    | None => Ok(None)
    | Some(text) => text->EventShapes.parse->Result.map(file => Some(file))
    }
  }
}

/** Why the kept deployments' events cannot be read by code recorded as `current`. */
let keptFindings = (~pluginDir, ~refs: array<keptRef>, current: EventShapes.file): result<
  array<string>,
  string,
> => {
  let held = refs->Array.map(r => (r, recordAt(~pluginDir, r.ref)))
  switch held->Array.find(((_, r)) => r->Result.isError) {
  | Some((_, Error(e))) => Error(e)
  | _ =>
    let records = held->Array.filterMap(((r, file)) =>
      switch file {
      | Ok(Some(file)) => Some((r, file))
      | _ => None
      }
    )
    let inProduction = records->Array.some(((r, _)) => r.production)
    let upcasts =
      current.logs
      ->Dict.valuesToArray
      ->Array.some(types => types->Dict.valuesToArray->Array.some(s => s.version > 1))
    // Production holds a record of a framework that reads no versions: the first upcast
    // comes in a later deploy than the framework that reads them. An app whose production
    // branch holds no record is not in production, and nothing it holds is kept.
    let unreading =
      records
      ->Array.find(((r, kept)) => r.production && !kept.readsVersions)
      ->Option.map(Pair.first)
    let firstUpcast = switch (upcasts, unreading) {
    | (true, Some(r)) => [
        `this change brings the first upcast while ${r.label} runs a framework that reads no versions: deploy this framework to ${r.label} first, and the upcast in a later deploy`,
      ]
    | _ => []
    }
    Ok(
      firstUpcast->Array.concat(
        inProduction
          ? records->Array.flatMap(((r, kept)) =>
              EventShapes.unreadable(
                ~where=`${r.label} holds`,
                ~kept,
                ~current,
                ~production=r.production,
              )
            )
          : [],
      ),
    )
  }
}

// ── Giving up versions ──────────────────────────────────────────────────────

/** The given-up line a `--give-up` asks for, where this plugin has the event: refused when
    production holds one of the versions, or the versions file still describes one. */
let giveUpLine = (
  ~pluginDir,
  ~refs: array<keptRef>,
  ~current: EventShapes.file,
  spec: string,
): option<result<string, string>> =>
  switch spec->String.split(":") {
  | [eventType, range] =>
    switch range->String.split("-")->Array.map(n => Int.fromString(n)) {
    | [Some(from), Some(to_)] if from <= to_ =>
      current.logs
      ->Dict.toArray
      ->Array.find(((_, types)) => types->Dict.get(eventType)->Option.isSome)
      ->Option.map(((log, types)) => {
        let shape = types->Dict.getUnsafe(eventType)
        let described =
          Array.fromInitializer(~length=to_ - from + 1, i => from + i)->Array.filter(v =>
            shape.old->Option.flatMap(o => o->Dict.get(v->Int.toString))->Option.isSome
          )
        let held =
          refs
          ->Array.filter(r => r.production)
          ->Array.filterMap(r =>
            switch recordAt(~pluginDir, r.ref) {
            | Ok(Some(file)) =>
              file.logs
              ->Dict.get(log)
              ->Option.flatMap(t => t->Dict.get(eventType))
              ->Option.flatMap(
                k =>
                  k.version >= from
                    ? Some(`${r.label} holds version ${k.version->Int.toString}`)
                    : None,
              )
            | _ => None
            }
          )
        switch (described, held->Array.get(0)) {
        | ([], None) => Ok(EventShapes.givenUpLine(~log, ~eventType, ~from, ~to_))
        | (_, Some(h)) => Error(`${eventType}: ${h}; production's versions are never given up`)
        | (vs, None) =>
          Error(
            `${eventType}: the versions file still describes ${vs
              ->Array.map(v => `V${v->Int.toString}`)
              ->Array.join(
                ", ",
              )}; let the version below lead to the current shape, remove them and give up again`,
          )
        }
      })
    | _ => Some(Error(`--give-up ${spec}: write <Event>:<from>-<to>`))
    }
  | _ => Some(Error(`--give-up ${spec}: write <Event>:<from>-<to>`))
  }

// ── The run ─────────────────────────────────────────────────────────────────

let main = () =>
  CliArgs.run(cli, async ({update, roots, giveUp}) => {
    let failures = []
    let checked = ref(0)
    for i in 0 to appDirs(roots)->Array.length - 1 {
      let appDir = appDirs(roots)->Array.getUnsafe(i)
      let refs = keptRefs(~appDir)
      let plugins = pluginDirsIn(appDir)
      for j in 0 to plugins->Array.length - 1 {
        let pluginDir = plugins->Array.getUnsafe(j)
        let label = NodePath.relative(NodeProcess.cwd(), pluginDir)
        let loaded = await loadPluginEvents(pluginDir)
        if !loaded.ok {
          failures->Array.push(`${label}: ${loaded.error->Option.getOr("cannot load")}`)
        } else {
          checked := checked.contents + 1
          let path = NodePath.join([pluginDir, fileName])
          let committed = switch NodeFs.readFileSync(path)->EventShapes.parse {
          | Ok(file) => Some(file)
          | Error(_) => None
          | exception _ => None
          }
          // The versions given up are a declaration the file keeps, not something derived.
          let current = {
            ...recordOf(loaded),
            givenUp: ?(committed->Option.flatMap(c => c.givenUp)),
          }
          let current = if update {
            let lines = giveUp->Array.filterMap(spec =>
              switch refs {
              | Ok(refs) => giveUpLine(~pluginDir, ~refs, ~current, spec)
              | Error(e) => Some(Error(e))
              }
            )
            lines->Array.forEach(line =>
              switch line {
              | Error(e) => failures->Array.push(`${label}: ${e}`)
              | Ok(_) => ()
              }
            )
            switch lines->Array.filterMap(l => l->Result.mapOr(None, l => Some(l))) {
            | [] => current
            | added => {
                ...current,
                givenUp: current.givenUp
                ->Option.getOr([])
                ->Array.concat(
                  added->Array.filter(l => !(current.givenUp->Option.getOr([])->Array.includes(l))),
                ),
              }
            }
          } else {
            current
          }
          if update {
            // A corrected upcast: what was built through the wrong one is rebuilt.
            switch NodeFs.readFileSync(path)->EventShapes.parse {
            | Ok(committed) =>
              EventShapes.corrections(~committed, ~current)->Array.forEach(event =>
                Console.log(
                  `${label}: ${event} was corrected; rebuild the views that read it from the log, and know that open work items keep the old value`,
                )
              )
            | Error(_) => ()
            | exception _ => ()
            }
            NodeFs.writeFileSync(path, current->EventShapes.print)
          } else {
            switch NodeFs.readFileSync(path)->EventShapes.parse {
            | Ok(committed) if !EventShapes.stale(~committed, ~current) => ()
            | Ok(_) =>
              failures->Array.push(
                `${label}: ${fileName} is stale; run check-event-shapes --update and commit it`,
              )
            | Error(e) => failures->Array.push(`${label}: ${fileName} cannot be read: ${e}`)
            | exception _ =>
              failures->Array.push(
                `${label}: no ${fileName}; run check-event-shapes --update and commit it`,
              )
            }
          }
          switch refs->Result.flatMap(refs => keptFindings(~pluginDir, ~refs, current)) {
          | Ok(findings) => findings->Array.forEach(f => failures->Array.push(`${label}: ${f}`))
          | Error(e) => failures->Array.push(`${label}: ${e}`)
          }
        }
      }
    }
    if failures->Array.length > 0 {
      failures->Array.forEach(f => Console.error(f))
      NodeProcess.exit(1)
    } else {
      Console.log(
        `event shapes: ${checked.contents->Int.toString} plugin(s) ${update
            ? "recorded"
            : "checked"}`,
      )
    }
  })
