<!--
DRAFT of 2027-01-01, not filed. For https://github.com/rescript-lang/rescript, for 12.x only: version
13 has the fix. Once filed or sent as a pull request to maintenance/12.x, note the link here and in
the README. We have no workaround to drop.
-->

# [12.x] Rename and hover use positions of another file after `include`

**Versions:** wrong in rescript 12.3.1 and, by its source, on `maintenance/12.x` (0aee9bd). Right in
13.0.0-alpha.8, macOS arm64.

After `include Lib`, editor analysis treats the members of `Lib` as declared in the including file, at the
line and column they have in `Lib.res`. Rename then edits unrelated code there, Find References lists
those places, and hover answers on comments and keywords.

## Reproduce

`src/Lib.res`

```rescript
let one = 1
type color = Red | Blue
type rec_ = {field: int}
let greet = (name: string) => "Hello " ++ name
```

`src/Main.res`

```rescript
include Lib
let a = one + one
let b = greet("x")
let c = Red
```

Build, then rename `greet` on line 3 of `Main.res`:

```
$ rescript-editor-analysis.exe rename src/Main.res 2 9 hello
```

**Expected:** no edit on line 4 of `Main.res`.
**Actual:** characters 4 to 9 of line 4 are replaced too, because `greet` is there in `Lib.res`.
`let c = Red` becomes `let helloed`.

Hovering the `c` on that line shows `string => string`, the type of `greet`. Including the result of a
functor from another file, or a module through an alias, does the same.

## Cause

`extraForFile` in `analysis/src/ProcessExtra.ml` records a location and a reference for every declaration
in the file's stamps. Those an `include` copied have locations in the other file, and `checkPos` in
`References.ml` compares line and column only.

https://github.com/rescript-lang/rescript/pull/9331 fixed this on `master`, with a larger change to how
references follow an include.

## Suggested fix for 12.x

In `extraForFile`, skip a declaration whose location is in another file:

```ocaml
let fileName = Filename.basename (Uri.toPath file.uri) in
let isInFile (loc : Location.t) =
  Filename.basename loc.loc_start.pos_fname = fileName
in
```

and wrap the bodies for modules, values and types in `if isInFile d.name.loc then (…)`.

I built `maintenance/12.x` with this. The wrong edit, references and hovers are gone in the cases above,
and Go to Definition is unchanged at every position of the examples. The output for the files in
`tests/analysis_tests/tests` is the same as from 12.3.1. Rename still doesn't reach the declaration in
`Lib.res`, as before; #9331 covers that.
