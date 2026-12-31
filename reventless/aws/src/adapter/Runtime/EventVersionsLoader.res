/***
A deployed function never loads its plugin's `Plugin.res`, which registers the plugin's old
event versions. The deploy writes the modules that register them into every code archive
(`fileName`, beside the packages that hold them), and a function loads them at its start,
before its first event: in the cold-start seam every entry shell awaits. A function whose
archive holds such a module it was not told to load fails at its start rather than read
an old event as current.
*/

/** The archive's list of the modules to load: a JSON array of module specifiers. */
let fileName = "eventVersions.json"

/** The file a plugin package holds when it has old versions, by the generator's
    convention, under the package. */
let conventionPath = "src/PluginEventVersions.res.mjs"

/** At deploy: the modules this program registered versions from. */
let modules = (): array<string> => Reventless.EventVersions.modules()

/** At deploy: the list's content, `None` where there are none, so a plugin without
    versions changes no archive. */
let content = (): option<string> =>
  switch modules() {
  | [] => None
  | urls => Some(urls->Array.map(JSON.Encode.string)->JSON.Encode.array->JSON.stringify)
  }

/** At a function's start: the modules a list names. */
let given = (text: option<string>): array<string> =>
  switch text {
  | None | Some("") => []
  | Some(text) =>
    switch JSON.parseOrThrow(text) {
    | Array(items) => items->Array.filterMap(JSON.Decode.string)
    | _ => JsError.throwWithMessage(`${fileName} is not a JSON array: ${text}`)
    | exception _ => JsError.throwWithMessage(`${fileName} is not JSON: ${text}`)
    }
  }

/** The package a module specifier is in: `@scope/name/src/X.res.mjs#Make` → `@scope/name`. */
let packageOf = (specifier: string): string => {
  let path = specifier->String.split("#")->Array.getUnsafe(0)
  let parts = path->String.split("/")
  path->String.startsWith("@")
    ? parts->Array.slice(~start=0, ~end=2)->Array.join("/")
    : parts->Array.getUnsafe(0)
}

/** The versions modules among an archive's packages that its list does not name: their
    plugin has old versions, and the function was not told. */
let missing = (~given: array<string>, ~packages: array<string>, ~holds: string => bool): array<
  string,
> =>
  packages
  ->Array.map(p => `${p}/${conventionPath}`)
  ->Array.filter(url => !(given->Array.includes(url)) && holds(url))

exception NotGiven(array<string>)

let message = (urls: array<string>) =>
  `This function's archive holds ${urls->Array.join(
      ", ",
    )}, the old versions of a plugin's events, and its list (${fileName}) does not name it: it would read old events as current. Deploy it again with a framework that lists them.`

/** Loads the versions modules a function's list names, after checking that its archive
    holds none the list leaves out. `packages` are the archive's packages, `holds` whether
    the archive holds a module. */
let load = async (
  ~list: option<string>,
  ~packages: array<string>,
  ~holds: string => bool,
  ~loadModule: string => promise<unknown>,
): array<string> => {
  let given = given(list)
  switch missing(~given, ~packages, ~holds) {
  | [] => ()
  | urls => throw(NotGiven(urls))
  }
  let loaded = []
  for i in 0 to given->Array.length - 1 {
    let url = given->Array.getUnsafe(i)

    // A module of a package this archive does not carry is no plugin this function serves.
    if packages->Array.includes(packageOf(url)) {
      let _: unknown = await loadModule(url)
      loaded->Array.push(url)
    }
  }
  loaded
}

// ── In a function ───────────────────────────────────────────────────────────

let root = "/var/task"

/** The packages a code archive carries, scoped ones by their full name. A link to a
    folder counts as one: missing it would let an unlisted versions module through. */
let archivePackages = (~root: string): array<string> => {
  let dir = NodePath.join([root, "node_modules"])
  let isFolder = (path, entry) =>
    entry->NodeFs.isDirectory ||
      switch NodeFs.statSync(NodePath.join([path, entry->NodeFs.direntName])) {
      | stats => stats->NodeFs.statsIsDirectory
      | exception _ => false
      }
  let names = path =>
    switch NodeFs.readdirSync(path, {withFileTypes: true}) {
    | entries => entries->Array.filter(e => isFolder(path, e))->Array.map(e => e->NodeFs.direntName)
    | exception _ => []
    }
  dir
  ->names
  ->Array.flatMap(name =>
    name->String.startsWith("@")
      ? names(NodePath.join([dir, name]))->Array.map(inner => `${name}/${inner}`)
      : [name]
  )
}

/** The start of a deployed function: loads the versions its archive lists. */
let ready = async (~root: string=root, ~loadModule: string => promise<unknown>): array<string> =>
  await load(
    ~list=switch NodeFs.readFileSync(NodePath.join([root, fileName])) {
    | text => Some(text)
    | exception _ => None
    },
    ~packages=archivePackages(~root),
    ~holds=url => NodePath.join([root, "node_modules", url])->NodeFs.existsSync,
    ~loadModule,
  )

/** `ready` for the cold-start seam, which is plain JavaScript and names the task root. */
let atStart = (root: string, loadModule: string => promise<unknown>): promise<array<string>> =>
  ready(~root, ~loadModule)
