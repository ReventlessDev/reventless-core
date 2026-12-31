/** Bindings for [`node:fs`](https://nodejs.org/api/fs.html).

    Every specifier here is `node:`-prefixed. Bare `"fs"` is what bundlers alias
    to a browser polyfill shim, and this repository bundles Lambda code archives;
    `node:fs` is unambiguous to Node and to every bundler.

    `readFileSync` bakes the encoding in rather than taking it, so it cannot be
    passed wrongly — the `(string, string)` form is the one that permits
    `readFileSync(path, "utf-8")`, a different string, silently. Use
    {!readFileSyncBuffer} when the bytes are wanted rather than text. */
@module("node:fs")
external // ── Existence and metadata ───────────────────────────────────────────────────

existsSync: string => bool = "existsSync"

@module("node:fs")
external realpathSync: string => string = "realpathSync"

type stats

/** Stats the path itself rather than what it points to, which is the only way to
    tell a symbolic link from its target. */
@module("node:fs")
external lstatSync: string => stats = "lstatSync"

@send external isSymbolicLink: stats => bool = "isSymbolicLink"

/** Whether the path names a folder; `statSync`'s, a link's target. */
@send external statsIsDirectory: stats => bool = "isDirectory"

/** Stats what the path names, following a symbolic link to its target. Throws
    when nothing is there (`ENOENT`). */
@module("node:fs")
external statSync: string => stats = "statSync"

/** When the contents last changed, in milliseconds since the epoch, with a
    fraction: the precise form, for comparing two readings of one file. */
@get external mtimeMs: stats => float = "mtimeMs"

/** The same moment as a `Date`. */
@get external mtime: stats => Date.t = "mtime"

/** The size in bytes. A float, since a file may pass what an int holds. */
@get external size: stats => float = "size"

/** Set a file's access and modification times, in seconds since the epoch.

    The reason this exists here rather than as a shell-out to `touch`: a build
    whose compiler caches on source mtime cannot be made to re-run a side effect
    of compilation — emitting a sidecar, say — by any argument passed to it. The
    input has to look newer. */
@module("node:fs")
external utimesSync: (string, float, float) => unit = "utimesSync"

// ── Reading ──────────────────────────────────────────────────────────────────

@module("node:fs")
external readFileSync: (string, @as("utf8") _) => string = "readFileSync"

/** The same call without an encoding, which is what makes Node return the raw
    bytes rather than a decoded string. */
@module("node:fs")
external readFileSyncBuffer: string => Uint8Array.t = "readFileSync"

/** A whole open file descriptor as text, to its end: `0` reads standard input. */
@module("node:fs")
external readFileSyncFd: (int, @as("utf8") _) => string = "readFileSync"

// ── Writing ──────────────────────────────────────────────────────────────────

@module("node:fs")
external writeFileSync: (string, string, @as("utf8") _) => unit = "writeFileSync"

/** The byte-oriented companion to {!writeFileSync}, mirroring
    {!readFileSyncBuffer}: no encoding to bake in, because the payload is
    already bytes. */
@module("node:fs")
external writeFileSyncBuffer: (string, Uint8Array.t) => unit = "writeFileSync"

/** Add text to the end of a file, creating it when missing. */
@module("node:fs")
external appendFileSync: (string, string, @as("utf8") _) => unit = "appendFileSync"

/** Set a path's permission bits, e.g. `0o444` for read-only. */
@module("node:fs")
external chmodSync: (string, int) => unit = "chmodSync"

// ── Watching ─────────────────────────────────────────────────────────────────

/** A handle from {!watch}. Held so it can be closed, and so it can be `unref`ed
    — an active watcher keeps the event loop alive, which turns a stray watch in
    a test into a run that never exits. */
type watcher

/** Stop watching. */
@send external watcherClose: watcher => unit = "close"

/** Take the watcher off the event loop's reference count, so it never by itself
    keeps the process running. Returns the same watcher, as Node does. */
@send external watcherUnref: watcher => watcher = "unref"

/** [`fs.watch`](https://nodejs.org/api/fs.html#fswatchfilename-options-listener).

    The listener takes the event type (`"rename"` or `"change"`) and the
    basename, which Node may report as null on some platforms — hence
    `Nullable.t`.

    **Watch the directory, not the file**, when the file is one an editor
    writes: a save that replaces rather than rewrites (write-temp-then-rename,
    which is how most editors save atomically) gives the path a new inode, and a
    watcher registered on the old one goes silent with no error. Watching the
    containing directory and filtering on the basename survives that. */
@module("node:fs")
external watch: (string, (string, Nullable.t<string>) => unit) => watcher = "watch"

// ── Directories ──────────────────────────────────────────────────────────────

type dirent
@send external isDirectory: dirent => bool = "isDirectory"
@send external isFile: dirent => bool = "isFile"
@get external direntName: dirent => string = "name"

/** The folder an entry sits in. In a `recursive` listing that is the entry's own
    folder, not the one the listing started from. */
@get external direntParentPath: dirent => string = "parentPath"

/** `recursive` lists every entry under the folder, at any depth. */
type readdirOptions = {withFileTypes: bool, recursive?: bool}

@module("node:fs")
external readdirSync: (string, readdirOptions) => array<dirent> = "readdirSync"

type readdirNamesOptions = {recursive?: bool}

/** Entry names rather than entries; `recursive` gives every path under the
    folder, relative to it. */
@module("node:fs")
external readdirSyncNames: (string, readdirNamesOptions) => array<string> = "readdirSync"

type mkdirOptions = {recursive?: bool}

@module("node:fs")
external mkdirSync: (string, mkdirOptions) => unit = "mkdirSync"

@module("node:fs")
external mkdtempSync: string => string = "mkdtempSync"

// ── Removing and copying ─────────────────────────────────────────────────────

@module("node:fs")
external unlinkSync: string => unit = "unlinkSync"

type rmOptions = {recursive?: bool, force?: bool}

@module("node:fs")
external rmSync: (string, rmOptions) => unit = "rmSync"

/** Move or rename a file or directory. Replaces a file already at the target;
    across devices it fails (`EXDEV`) rather than copying. */
@module("node:fs")
external renameSync: (string, string) => unit = "renameSync"

type cpOptions = {recursive?: bool}

@module("node:fs")
external cpSync: (string, string, cpOptions) => unit = "cpSync"

/** Bindings for [`node:fs/promises`](https://nodejs.org/api/fs.html#promises-api).

    A separate module specifier, so a separate module here — the promise API is
    not a wrapper this package adds over the sync one. */
module Promises = {
  /** Rejects when nothing is there, as {!statSync} throws. */
  @module("node:fs/promises")
  external access: string => promise<unit> = "access"

  @module("node:fs/promises")
  external stat: string => promise<stats> = "stat"

  /** See {!lstatSync}: the entry itself, a dangling link included. */
  @module("node:fs/promises")
  external lstat: string => promise<stats> = "lstat"

  @module("node:fs/promises")
  external readFile: (string, @as("utf8") _) => promise<string> = "readFile"

  @module("node:fs/promises")
  external writeFile: (string, string) => promise<unit> = "writeFile"

  @module("node:fs/promises")
  external readdir: (string, readdirOptions) => promise<array<dirent>> = "readdir"

  @module("node:fs/promises")
  external readdirNames: (string, readdirNamesOptions) => promise<array<string>> = "readdir"

  @module("node:fs/promises")
  external mkdtemp: string => promise<string> = "mkdtemp"

  @module("node:fs/promises")
  external unlink: string => promise<unit> = "unlink"

  /** See {!renameSync}. */
  @module("node:fs/promises")
  external rename: (string, string) => promise<unit> = "rename"

  @module("node:fs/promises")
  external copyFile: (string, string) => promise<unit> = "copyFile"

  /** A link at the second path to the first. */
  @module("node:fs/promises")
  external symlink: (string, string) => promise<unit> = "symlink"

  /** A link to a folder, which Windows makes as a junction. */
  @module("node:fs/promises")
  external symlinkDir: (string, string, @as("dir") _) => promise<unit> = "symlink"

  @module("node:fs/promises")
  external mkdir: (string, mkdirOptions) => promise<Nullable.t<string>> = "mkdir"

  @module("node:fs/promises")
  external rm: (string, rmOptions) => promise<unit> = "rm"
}
