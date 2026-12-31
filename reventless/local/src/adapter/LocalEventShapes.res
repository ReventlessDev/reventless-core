// What a local store's logs were last started with, beside its events: each plugin's
// record of its stored event shapes (`Reventless.EventShapes`). A start whose code
// cannot read what the store holds is refused and names the reset; nothing is reset
// by itself. A store kept in memory holds nothing and never refuses.

let table = "event_shapes"

let ensureTable = (db: SqliteDriver.t) =>
  db->SqliteDriver.exec(
    `CREATE TABLE IF NOT EXISTS ${table} (plugin TEXT PRIMARY KEY, record TEXT NOT NULL)`,
  )

let remedy = "This store's events can be reset: `pnpm run seed:reset` in the platform's folder, or start it with `?reset`."

let logged = (db: SqliteDriver.t, ~plugin: string): option<Reventless.EventShapes.file> =>
  db
  ->SqliteDriver.prepare(`SELECT record FROM ${table} WHERE plugin = ?`)
  ->SqliteDriver.get([JSON.Encode.string(plugin)])
  ->Option.flatMap(row => row->Dict.get("record"))
  ->Option.flatMap(JSON.Decode.string)
  ->Option.flatMap(text => text->Reventless.EventShapes.parse->Result.mapOr(None, f => Some(f)))

let keep = (db: SqliteDriver.t, ~plugin: string, record: Reventless.EventShapes.file) => {
  let _ =
    db
    ->SqliteDriver.prepare(
      `INSERT INTO ${table} (plugin, record) VALUES (?, ?) ON CONFLICT(plugin) DO UPDATE SET record = excluded.record`,
    )
    ->SqliteDriver.run([
      JSON.Encode.string(plugin),
      JSON.Encode.string(record->Reventless.EventShapes.print),
    ])
}

/** Compares a plugin's record with what its store was last started with, keeps the
    new one, or throws the refusal. */
let check = (db: SqliteDriver.t, ~plugin: string, current: Reventless.EventShapes.file) => {
  ensureTable(db)
  switch logged(db, ~plugin) {
  | None => keep(db, ~plugin, current)
  | Some(logged) =>
    switch Reventless.EventShapes.start(~logged, ~current, ~where=`the ${plugin} logs hold`) {
    | Ok(record) => keep(db, ~plugin, record)
    | Error(findings) =>
      let refusal: Reventless.StartRefusal.t = {
        component: plugin,
        refusals: [StoredEventsUnreadable({plugin, findings, remedy})],
      }
      refusal->Reventless.StartRefusal.throw
    }
  }
}

/** The hook the plugin builder calls: compares where the store keeps its events on disk. */
let hook = (~plugin: string, current: Reventless.EventShapes.file) =>
  BackendState.getSqliteDb()->Option.forEach(db => check(db, ~plugin, current))
