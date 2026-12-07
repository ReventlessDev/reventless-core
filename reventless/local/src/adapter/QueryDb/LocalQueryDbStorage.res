// QueryDb storage dispatcher.
//
// Selects the concrete backend at `make` time by consulting BackendState:
//   - Sqlite → QueryDbStorage_Sqlite (JSON tables + json_extract indexes)
//   - Memory → QueryDbStorage_InMemory (pure in-memory, Bus-registered)
//
// Postgres note: the LocalBus scan/stream/index registrations are SYNCHRONOUS
// (`unit => array<JSON.t>`), which async pg cannot satisfy without a broader bus
// refactor. So under Backend.Postgres the read-model live-query path uses the
// in-memory arm (getDb() is None for Postgres → Memory), rebuilt by replay from
// the durable pg event log; the deploy-usable ReventlessPostgres.QueryDbStorage_Postgres
// serves non-local compute layers. See docs/plans/done/postgres-storage-adapter.md §E.

// Each read model is kept by its system and its name (`ReadModelKey`): two systems may each
// have one of a name (a view of *the sessions*, a step's to-do list), and one local platform runs
// them all in one process. Its rows, bus registrations and catch-up point are under that key.

/** The rows a database written before read models were kept by their system holds under the
    name alone, moved to the key: the table, its catch-up points and its recorded shape. Only where
    nothing is kept under the key yet. Before, a second system's read model of the name stopped the
    platform, so the rows are this system's, unless that second one came in with the upgrade. */
let moveFromName = (db: SqliteDriver.t, ~name: string, ~key: string) =>
  if key != name {
    let exists = table =>
      db
      ->SqliteDriver.prepare("SELECT name FROM sqlite_master WHERE type='table' AND name = ?")
      ->SqliteDriver.get([JSON.Encode.string(table)])
      ->Option.isSome
    let (from, to_) = (QueryDbStorage_Sqlite.tableName(name), QueryDbStorage_Sqlite.tableName(key))
    if exists(from) && !exists(to_) {
      db->SqliteDriver.exec(`ALTER TABLE ${from} RENAME TO ${to_}`)
      // Its collector's catch-up points (`SessionsEventColl`, `dcb:SessionsReadModelEventColl`)
      // and its shape, under the key's system too, so it is not projected again.
      let prefix = String.slice(key, ~start=0, ~end=String.length(key) - String.length(name))
      if exists("projection_checkpoint") {
        [`${name}EventColl`, `${name}ReadModelEventColl`]->Array.forEach(collector =>
          [("", collector), ("dcb:", collector)]->Array.forEach(((axis, c)) =>
            db
            ->SqliteDriver.prepare(
              "UPDATE projection_checkpoint SET read_model = ? WHERE read_model = ?",
            )
            ->SqliteDriver.run([
              JSON.Encode.string(axis ++ prefix ++ c),
              JSON.Encode.string(axis ++ c),
            ])
            ->ignore
          )
        )
      }
      if exists("read_model_shape") {
        db
        ->SqliteDriver.prepare("UPDATE read_model_shape SET read_model = ? WHERE read_model = ?")
        ->SqliteDriver.run([JSON.Encode.string(key), JSON.Encode.string(name)])
        ->ignore
      }
    }
  }

module Make = (Bus: LocalBus.T) => {
  module Mem = QueryDbStorage_InMemory.Make(Bus)

  type api = unit
  type role = unit

  let sqliteBusCallbacks: QueryDbStorage_Sqlite.busCallbacks = {
    publishStateChange: Bus.publishStateChange,
    registerQueryDb: Bus.registerQueryDb,
    registerQueryDbScan: Bus.registerQueryDbScan,
    registerQueryDbStream: Bus.registerQueryDbStream,
    registerQueryDbIndexLookup: Bus.registerQueryDbIndexLookup,
    registerQueryDbListPage: Bus.registerQueryDbListPage,
  }

  let make: ReventlessCore.QueryDb_Adapter.storageMaker<unit, unit> = (
    ~name,
    ~indexes,
    ~subIdField=?,
    ~ttl=?,
    ~api,
    ~apiRole,
    ~owner,
    ~opts,
  ) => {
    let key = ReventlessCore.ReadModelKey.current(name)
    switch BackendState.getSqliteDb() {
    | Some(db) =>
      moveFromName(db, ~name, ~key)
      QueryDbStorage_Sqlite.makeStorage(
        ~db,
        ~bus=sqliteBusCallbacks,
        ~name=key,
        ~indexes,
        ~subIdField,
      )
    | None => Mem.make(~name=key, ~indexes, ~subIdField?, ~ttl?, ~api, ~apiRole, ~owner, ~opts)
    }
  }
}
