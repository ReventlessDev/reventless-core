# Plan: persisted data either carries a version or stops pretending to

**Date:** 2026-10-07, checked again 2026-12-29, decided for events 2026-12-31<br/>
**Status:** Backlog — extracted from [../done/quality-performance-hardening.md](../done/quality-performance-hardening.md) (its item B5) when it closed. It waited on a decision: version the data on both axes, or delete the vestigial version fields and keep resetting alpha data instead of migrating it. **Decided 2026-12-31 for stored events: version them** (see [Decided](#decided)). The second axis, `ExportMeta.version`, is still open.<br/>
**Relates to:**
- [sury-event-schema-versioning.md](../sury-event-schema-versioning.md) — the upcasting mechanism the first axis below would use if the answer is "version". Rewritten 2026-12-29: sury 11.1.0 already has what it needs, so no upstream release holds this decision up.
- [../done/aggregate-snapshotting.md](../done/aggregate-snapshotting.md) — its SQLite `snapshot` table's migration story was left coupled to this decision.

---

## In plain words

Stored data changes shape over time: an event gains a field, a table gains a
column. Either every stored record says which shape it was written in, so the
code can translate old records on read ("migration"), or old data is thrown
away whenever its shape changes ("reset"). Today the repo does the second in
practice while carrying half-built pieces of the first.

## What is there today (checked 2026-12-29)

- **`schemaVersion` on message meta** — `Message.generateMeta(~schemaVersion=?)`
  accepts it and `deriveMeta` copies it from parent to child
  (`reventless/core/src/Message.res`), and `MetaEnvelopeTest` round-trips it. No
  producer in `reventless/` or `examples/` sets it, and nothing reads it. The
  parent-to-child copy is wrong for a payload version: an event would carry its
  command's ([EH1](../sury-event-schema-versioning.md#eh1-the-stamp-belongs-to-one-message)).
- **A changed event shape is not noticed reliably.** A renamed field is invented,
  dropped with its event, or lost without a warning, depending on who reads it
  ([measured](../sury-event-schema-versioning.md#1-what-happens-today)).
- **`ExportMeta.version`** — a frozen constant (`"0.1.0-alpha.0"`) written into
  every `_interopMeta` stack export (`reventless/interop/src/ExportMeta.res`).
  `Compat` never reads it.
- **Storage layout** — no version marker in any backend. The one migration is a
  try/catch `ALTER TABLE … ADD COLUMN expires_at`
  (`reventless/local/src/adapter/QueryDb/QueryDbStorage_Sqlite.res`); Postgres
  uses `ADD COLUMN IF NOT EXISTS` (`reventless/postgres/src/PgSchema.res`).

## The two axes, if the answer is "version"

1. **Data / event-schema version — the same on every backend.** The stamp travels
   in the event or export envelope, and one version-keyed upcast on read
   serves InMemory, SQLite, DynamoDB and Postgres alike. A SQLite `PRAGMA
   user_version` does nothing for this axis.
2. **Storage-layout version — different per backend, behind one seam.** A small
   `StorageVersion` interface (read current / set / migrate) with per-engine
   implementations: SQLite `PRAGMA user_version`, a DynamoDB sentinel item, a
   Postgres migrations table, nothing for InMemory.

## The other answer: reset

The maintainers currently prefer resetting alpha data over writing migration code
(snapshots already follow "reset on fold-logic change"). If that is the policy,
delete `schemaVersion` from `Message.meta` and the `version` field from
`ExportMeta`, so no reader takes them for a working mechanism, and say in the
docs that stored data is not migrated across alpha versions.

## Decided

**2026-12-31: stored events are versioned.** `schemaVersion` stays on the message meta, becomes a
whole number, and is set on events
([EH1](../sury-event-schema-versioning.md#eh1-the-stamp-belongs-to-one-message)). Every step of
[the event versioning plan](../sury-event-schema-versioning.md) is built now, in [its order](../sury-event-schema-versioning.md#order), and not only when a first
log has to survive.

Why not keep resetting until then: stamping changes nothing for an app without a history, reading has
to be deployed one release before the first stamp, and the decoders are cheapest to change while
every deployment is alpha.

[Which deployments keep their events](../sury-event-schema-versioning.md#43-which-deployments-keep-their-events)
follows from what each is and from the app being in production, and nobody sets it. Until an app's
first production deploy every deployment can be reset. From then on production and the shared
deployments keep their events and need an upcast, so an upcast reads real old events before
production runs it. A review deployment or a local store that holds events the code cannot read
refuses to start and names the command that resets it. [The guide](../../guides/changing-an-event-that-is-already-stored.md)
tells the whole process.

**Still open: `ExportMeta.version`.** Nothing reads it.
**Recommendation:** delete it now. It is a separate matter from stored events.

## Done when

The decision is written down in this note and one of the two is done for each
axis. For stored events: the plan is built, with a test that reads an old-shape
event through its upcasts. For `ExportMeta.version`: it is read by `Compat`, or it
is gone.
