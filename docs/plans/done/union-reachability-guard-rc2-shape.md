# `check:unions` only examines the older codegen shape

**Date:** 2026-08-21
**Status:** Built 2026-09-28 (options 2 and 3). The guard reads the parser sury caches on the
schema after a first parse, matches both tag spellings on the dispatched value only, anchors on
the dispatch loop rather than the parser's opening, and fails when it examines nothing. On
`11.0.0`: 135 parsers examined, 24 with a grouped block, none stranded. Checked against
synthetic fixed, broken, payload-union and `rc.0` shapes.

> **2026-09-27: the guard now examines nothing.** On the sury `11.0.0` pin it prints
> `ok 0 tagged-union schemas, every constructor reachable`. `11.0.0` no longer exports
> `parser`, so `S.parser(value)` throws for every schema and the `catch` skips it as "compiles
> no parser". Nothing is stranded on this pin: measured across the 120 tagged-union parsers in
> this repository, 28 still dispatch their object constructors in one inner block, and in every
> one of them each tag is tested inside the block and none after it — the fixed shape described
> below. The options below were written for `rc.2` and need revisiting. Retiring the guard
> in favor of decode tests, each failing when a constructor the union's JSON Schema
> (`S.toOutputJSONSchemaOrThrow`) declares is not decoded, is now a fourth option.

## What

[`scripts/check-union-reachability.mjs`](../../../scripts/check-union-reachability.mjs)
detects [DZakh/sury#392](https://github.com/DZakh/sury/issues/392) by matching the
generated parser against `OUTER_DISPATCH = "i=>{for(;;){"` — the prefix sury `rc.0`/`rc.1`
emitted. `rc.2` emits `i=>{if(typeof i==="object"&&…){for(;;){` for a union whose members
are all objects, so `strandedAfterGroup` returns `null` at its first lookup and the schema
is passed without being examined.

Measured on the `rc.2` pin: **40 of 114** TAG-dispatch parsers still match the prefix. The
other 74 are skipped, yet the run prints `ok 114 tagged-union schemas, every constructor
reachable`.

## Why it is not urgent

The 74 skipped parsers are the *fixed* shape — every member's `TAG` is tested inside the
block and the fall-through throw sits inside it too, so there is nothing to strand. The
guard is silent about them because they are correct, not because it lost the ability to
judge them.

## Why it is still worth doing

The guard's stated value is that it is a shape check, not a round-trip: it fails when a
union *could* be broken by the next constructor added, before anyone writes a decode test.
That tripwire now covers roughly a third of the repo's unions, and the success message
does not say so. sury is still a release candidate, so a future codegen change is the case
this exists for.

## Options

1. **Teach it the `rc.2` prefix** — recognize both shapes, restoring all 114. Smallest
   change; still couples the guard to a literal the next release can move again.
2. **Anchor on the group marker instead of the outer prefix** — locate the inner
   `for(;;)` dispatch and check for `TAG` tests after its closing brace, without asserting
   how the parser opens. Fewer literals to go stale.
3. **Report coverage honestly and leave the logic** — print examined-vs-skipped so a
   drop in coverage is visible on the next bump even if detection lags.

Whatever is chosen, the success line should name how many parsers were actually examined.

## Related

- [plugin-command-union-decode-failure.md](../../analysis/done/plugin-command-union-decode-failure.md)
- [sury-union-regression-issue.md](../../upstream-reports/sury/sury-union-regression-issue.md)
- Constructor orderings the guard enforces: `PluginSpec.res`,
  `PluginExtensionPointSpec.res`, `Products.res` — wire-compatible, no reason to unwind.
