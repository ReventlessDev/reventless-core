// Typed QueryDb-assembly core shared by the two projection Lambda entry points
// (ReadModelEntryPoint.mjs, StateViewSliceEntryPoint.mjs).
//
// The "typed core, thin shell" split (docs/plans/done/minimize-lambda-entrypoint-mjs-shell.md):
// both shells build the QueryDb operation set (DynamoDB or Postgres, live-update
// wrapped) for each projection from spec-module reads; that machinery lives
// here, fully type-checked. The routed dispatch boundary they share (with the
// AutomationSlice entry point, which has no Postgres backend) lives in
// StreamRoutedEntryPoint_Ops — kept separate so this module's `pg`/PgRuntime
// imports stay out of the graphs that only need dispatch.
//
// Deliberately NOT folded into QueryDbEntryPoint_Ops: that module is also
// imported by DcbCommandTopicEntryPoint.mjs, and the Postgres branch here
// would drag `pg`/PgRuntime into the DCB command Lambda's cold-start graph.
//
// Runtime-pure: no `open PulumiAws` values — Pulumi appears in type positions
// only (erased).

// ── Runtime-loaded spec-module reads (typed at the seam) ────────────────────
// The shells read `config` / `subIdConfig` off dynamically imported spec
// modules; these are the shapes those reads are typed against. `indexes` is
// optional so a module whose `config` lacks the field degrades to `[]` exactly
// as the former JS `(config && config.indexes) || []` did.

type specConfig = {indexes?: array<Reventless.ReadModel.indexConfig>}

let indexesOf = (config: option<specConfig>): array<Reventless.ReadModel.indexConfig> =>
  config->Option.flatMap(c => c.indexes)->Option.getOr([])

let subIdFieldOf = (subIdConfig: option<Reventless.ReadModel.subIdConfig<'state>>): option<
  string,
> => subIdConfig->Option.map(c => c.subIdField)

// ── QueryDb operations (DynamoDB / Postgres backend branch) ─────────────────
// `pgConnection`, when present, selects the Postgres QueryDb runtime for the
// projection's view table (`queryDbTableName` is then the spec name, the shared
// `qdb_<name>` discriminator). Absent → the DynamoDB operation set.
//
// On a subscription-enabled (Stream) Postgres projection, every save/delete
// also publishes a live-update descriptor (no DynamoDB stream exists).
// `stateTopicName` (present only for stream projections) + APPSYNC_ENDPOINT
// gate it; absent → withLiveUpdates returns the ops unchanged.

type liveConfig = {
  endpoint?: string,
  region?: string,
  topicName?: string,
  subIdField?: string,
  reading?: Reventless.Lifecycle.Trail.reading,
}

@module("./StateTopicPublish.mjs")
external withLiveUpdates: (
  ReventlessCore.QueryDb_Adapter.operations,
  liveConfig,
) => ReventlessCore.QueryDb_Adapter.operations = "withLiveUpdates"

/**
Stamps every union value in a saved row with the GraphQL member type it is.

`QueryDb_Operations.Make` does this for the typed path — the local platform and
the storage tests — but the deployed projection Lambdas do not go through that
functor: they assemble JSON-level operations here. Without this the stamp never
ran on AWS, every union member resolved to null, and the null took its
non-nullable parent, so rows vanished from a view rather than erroring.

`stateSchema` is `None` for a spec module that predates it, which leaves rows
exactly as they were.
*/
let withUnionMemberTypes = (
  base: ReventlessCore.QueryDb_Adapter.operations,
  ~stateSchema: option<S.t<unknown>>,
): ReventlessCore.QueryDb_Adapter.operations =>
  switch stateSchema {
  | None => base
  | Some(schema) =>
    let stamp = (state: JSON.t) => {
      Reventless.TaggedUnion.stampInto(~schema, state)
      state
    }
    {
      ...base,
      save: (id, state, saveMode, ttl) => base.save(id, stamp(state), saveMode, ttl),
      saveBatch: items =>
        base.saveBatch(items->Array.map(((id, state, ttl)) => (id, stamp(state), ttl))),
    }
  }

/**
Composes the synthetic `displayName` column a `@displayName` state declares.

`Projection.rewriteAction` does this for the typed paths — the local platform
and the GWT harness rewrite the projection's actions before applying them — but
a deployed state-view slice assembles its own JSON-level pipeline here, so the
overlay never ran on AWS and every surface named the row by its id.

Applied at save rather than on the action: the state reaching the table is the
one an `Update`'s function already produced, so every action shape is covered
without enumerating them. `None` — a spec with no annotation, or one that
predates the metadata — leaves rows exactly as they were.
*/
let withDisplayName = (
  base: ReventlessCore.QueryDb_Adapter.operations,
  ~stateSchema: option<S.t<unknown>>,
): ReventlessCore.QueryDb_Adapter.operations =>
  switch stateSchema->Option.flatMap(Reventless.DisplayName.getSpec) {
  | None => base
  | Some(spec) =>
    let compose = (state: JSON.t) => {
      switch state->JSON.Decode.object {
      | Some(stateDict) =>
        stateDict->Dict.set(
          "displayName",
          JSON.Encode.string(Reventless.DisplayName.computeLabel(spec, stateDict)),
        )
      | None => ()
      }
      state
    }
    {
      ...base,
      save: (id, state, saveMode, ttl) => base.save(id, compose(state), saveMode, ttl),
      saveBatch: items =>
        base.saveBatch(items->Array.map(((id, state, ttl)) => (id, compose(state), ttl))),
    }
  }

/**
Stamps every saved row with the change being written (`_change`: flow, event, time), as
`QueryDb_Operations.Make` does on the typed path. Outermost, so the live update publishes
the stamped row.
*/
let withRowChange = (
  base: ReventlessCore.QueryDb_Adapter.operations,
): ReventlessCore.QueryDb_Adapter.operations => {
  ...base,
  save: (id, state, saveMode, ttl) =>
    base.save(id, ReventlessCore.RowChange.stamp(state), saveMode, ttl),
  saveBatch: items =>
    base.saveBatch(
      items->Array.map(((id, state, ttl)) => (id, ReventlessCore.RowChange.stamp(state), ttl)),
    ),
}

// A spec module without a `stateSchema` names no other form than the stored one.
external storedAsState: ReventlessCore.QueryDb_Adapter.operations => ReventlessCore.QueryDb.operations<
  string,
  'state,
> = "%identity"

/**
The typed operations a projection works with, over the JSON ones a store takes: a row is
decoded when it is loaded and encoded when it is saved, by its shape, as
`QueryDb_Operations.Make` does on the local platform. A value held in another form than it
is written in (money: minor units inside, an amount outside) is stored wrong without it.

Outermost, so every other wrapper sees the JSON that is stored. A trail's derived dates are
written here, since a typed state cannot hold them.
*/
let withStateCodec = (
  base: ReventlessCore.QueryDb_Adapter.operations,
  ~comp: string,
  ~stateSchema: option<S.t<'state>>,
): ReventlessCore.QueryDb.operations<string, 'state> =>
  switch stateSchema {
  | None => base->storedAsState
  | Some(schema) =>
    let trailField = Reventless.Lifecycle.Trail.fieldName(schema->S.castToUnknown)
    let failed = (message, ~id, exn) => {
      let detail = `${id}: ${Reventless.Util_Sury.exnMessage(exn)}`
      StreamRoutedEntryPoint_Ops.logError(message, {comp, detail})
      `${message} ${detail}`
    }
    let decode = (id, json) =>
      switch Reventless.Semantic.readingRecorded(() =>
        json->Reventless.Util_Sury.fromJson(schema)
      ) {
      | state => Ok(state)
      | exception exn =>
        Error(
          ReventlessInfra.QueryDb.NotLoadedFromStorage(
            failed("couldn't decode a stored row", ~id, exn),
          ),
        )
      }
    let encode = (id, state) =>
      switch Reventless.Semantic.readingRecorded(() => state->Reventless.Util_Sury.toJson(schema)) {
      | json =>
        switch (json, trailField) {
        | (Object(dict), Some(field)) => dict->Reventless.Lifecycle.Trail.writeDerived(~field)
        | _ => ()
        }
        Ok(json)
      | exception exn =>
        Error(ReventlessInfra.QueryDb.NotSavedToStorage(failed("couldn't encode a row", ~id, exn)))
      }
    let all = results =>
      results->Array.reduce(Ok([]), (acc, result) =>
        switch (acc, result) {
        | (Ok(items), Ok(item)) =>
          items->Array.push(item)
          acc
        | (Ok(_), Error(e)) => Error(e)
        | (Error(_), _) => acc
        }
      )
    {
      load: async id =>
        (await base.load(id))->Result.flatMap(rows => rows->Array.map(decode(id, _))->all),
      loadStream: id =>
        base.loadStream(id)->Stream.mapEffect(json =>
          switch decode(id, json) {
          | Ok(state) => Effect.succeed(state)
          | Error(e) => Effect.fail(e)
          }
        ),
      save: async (id, state, saveMode, ttl) =>
        switch encode(id, state) {
        | Ok(json) => await base.save(id, json, saveMode, ttl)
        | Error(e) => Error(e)
        },
      saveBatch: async items =>
        switch items
        ->Array.map(((id, state, ttl)) => encode(id, state)->Result.map(json => (id, json, ttl)))
        ->all {
        | Ok(rows) => await base.saveBatch(rows)
        | Error(e) => Error(e)
        },
      count: base.count,
      delete: base.delete,
      deleteBatch: base.deleteBatch,
    }
  }

let makeQueryDbOps = (
  ~queryDbTableName: string,
  ~pgConnection: option<PgConnection.connectionConfig>,
  ~stateTopicName: option<string>,
  ~indexes: array<Reventless.ReadModel.indexConfig>,
  ~subIdField: option<string>,
  ~stateSchema: option<S.t<unknown>>,
): ReventlessCore.QueryDb_Adapter.operations =>
  switch pgConnection {
  | Some(connection) =>
    QueryDbStorage_Postgres_Runtime.opsFor(
      connection,
      ~name=queryDbTableName,
      ~indexes,
      ~subIdField?,
    )->withLiveUpdates({
      endpoint: ?(NodeProcess.env->Dict.get("APPSYNC_ENDPOINT")),
      region: ?(NodeProcess.env->Dict.get("AWS_REGION")),
      topicName: ?stateTopicName,
      ?subIdField,
      reading: ?(stateSchema->Option.flatMap(Reventless.Lifecycle.Trail.reading)),
    })
  | None => QueryDbEntryPoint_Ops.makeDynamoQueryDbOps(~tableName=queryDbTableName)
  }->withRowChange
