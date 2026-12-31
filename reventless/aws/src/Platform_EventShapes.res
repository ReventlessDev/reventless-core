/***
What an AWS deployment's logs hold: each plugin's record of its stored event shapes
(`Reventless.EventShapes`), in a table of the plugin stack beside its event logs, which
`seed:reset` empties with them. The record is read before the plugin is built (`load`),
compared outside any `Output.apply` by the hook the plugin builder calls, so a preview
refuses too, and written by the deploy itself once its functions are there (`write`). A
preview writes nothing.
*/

module EventShapes = Reventless.EventShapes
module Ddb = AwsSdk.DynamoDb

/** The table's name: fixed by the stack, so a deploy can read it before it builds anything. */
let tableName = (~project: string, ~stack: string): string =>
  `reventless-event-shapes-${project}-${stack}`
  ->String.replaceRegExp(/[^a-zA-Z0-9_.-]/g, "-")
  ->String.slice(~start=0, ~end=255)

/** What the deploy read: nothing yet (a program that did not call `load`), or the records
    by plugin. A table that is not there yet holds none. */
type state = NotLoaded | Loaded(dict<EventShapes.file>)

let state = ref(NotLoaded)

/** The records this deploy compared and will write, by plugin. */
let pending: dict<EventShapes.file> = Dict.make()

/** The table's rows (`id` the plugin, `record`). `None` where the table is not there yet. */
type read = string => promise<option<array<JSON.t>>>

let records = (rows: array<JSON.t>, ~table: string): dict<EventShapes.file> =>
  rows
  ->Array.filterMap(row =>
    switch row {
    | Object(d) =>
      switch (d->Dict.get("id"), d->Dict.get("record")) {
      | (Some(String(plugin)), Some(String(text))) =>
        switch EventShapes.parse(text) {
        | Ok(file) => Some((plugin, file))
        | Error(e) =>
          JsError.throwWithMessage(
            `The record of ${plugin}'s stored event shapes in ${table} cannot be read: ${e}`,
          )
        }
      | _ => None
      }
    | _ => None
    }
  )
  ->Dict.fromArray

/** Reads the records before the plugin is built. Refuses the deploy where the table is
    there and cannot be read: only a table that is not there yet holds no record. */
let load = async (~table: string, ~read: read): unit =>
  switch await read(table) {
  | None => state := Loaded(Dict.make())
  | Some(rows) => state := Loaded(records(rows, ~table))
  | exception exn =>
    JsError.throwWithMessage(
      `Cannot read what this deployment's logs hold (${table}): ${exn->Util_AwsError.describe}. ` ++ `The deploying principal needs dynamodb:Scan on it, so the deploy can compare the events stored with this code.`,
    )
  }

/** The table's rows through the SDK. */
let scan = (~region: option<string>): read =>
  async table => {
    let client =
      Ddb.DynamoDb.Raw.client(~options={region: ?region}, ())->Ddb.DocumentClient.Raw.client({}, ())
    let rec page = async (start, acc) => {
      let out = await Ddb.DocumentClient.ScanCommand.Raw.send(
        client,
        Ddb.DocumentClient.ScanCommand.make({tableName: table, exclusiveStartKey: ?start}),
      )
      let acc = acc->Array.concat(out.items->Option.getOr([]))
      switch out.lastEvaluatedKey {
      | Some(_) as next => await page(next, acc)
      | None => acc
      }
    }
    switch await page(None, []) {
    | rows => Some(rows)
    | exception exn if exn->Util_AwsError.isNotFound => None
    }
  }

// ── Which deployment this is ────────────────────────────────────────────────

/** What a refusal may offer, as the build decides it ([EH3]). */
type deployment =
  | Production
  /** A shared deployment of an app in production: its events are kept too. */
  | KeptShared(string)
  /** A deployment whose events can be reset. */
  | Resettable
  /** Where it cannot be read, with why. */
  | Unknown(string)

/** The app's folder: the nearest one above `dir` holding `environments.yaml`. */
let rec appDirOf = (dir: string): option<string> =>
  if NodePath.join([dir, Reventless.Environments.fileName])->NodeFs.existsSync {
    Some(dir)
  } else {
    let up = NodePath.dirname(dir)
    up == dir ? None : appDirOf(up)
  }

/** Whether a ref holds a shape record of any of the app's plugins. */
let holdsRecord = (~appDir: string, ref: string): option<bool> =>
  switch Reventless.DeploymentProvenance.run(~cwd=appDir, ["rev-parse", "--show-prefix"]) {
  | None => None
  | Some(prefix) =>
    Reventless.DeploymentProvenance.run(
      ~cwd=appDir,
      ["ls-tree", "-r", "--name-only", ref, "--", prefix->String.trim],
    )->Option.map(files =>
      files
      ->String.split("\n")
      ->Array.some(f => f->String.endsWith(Reventless.CheckEventShapes.fileName))
    )
  }

/** The deployment a stack is, read from the app's `environments.yaml` and the branches it
    names, as the build reads it. */
let deploymentOf = (~cwd: string, ~stack: string): deployment =>
  switch appDirOf(cwd) {
  | None => Unknown(`no ${Reventless.Environments.fileName} above ${cwd} says what ${stack} is`)
  | Some(appDir) =>
    switch Reventless.Environments.parseFile(
      NodePath.join([appDir, Reventless.Environments.fileName]),
    ) {
    | Error(e) => Unknown(e)
    | Ok(environments) =>
      switch environments->Array.find(e =>
        switch e.feed {
        | Shared({stack: s}) => s == stack
        | ReviewOf(_) => false
        }
      ) {
      | Some({purpose: Production}) => Production
      | Some({name}) =>
        switch Reventless.CheckEventShapes.keptRefs(~appDir) {
        | Error(e) => Unknown(e)
        | Ok(refs) =>
          let held =
            refs->Array.filter(r => r.production)->Array.map(r => holdsRecord(~appDir, r.ref))
          if held->Array.some(h => h == Some(true)) {
            KeptShared(name)
          } else if held->Array.some(h => h == None) {
            Unknown(`whether the app is in production cannot be read in ${appDir}`)
          } else {
            Resettable
          }
        }
      | None => Resettable
      }
    }
  }

let reset = "`pnpm run seed:reset` in the platform's folder"

/** What a refusal says after its findings, by the deployment ([EH9]). */
let remedy = (deployment: deployment): string =>
  switch deployment {
  | Production => "Add an upcast, or pin the stored name."
  | KeptShared(_) =>
    `Add an upcast, or pin the stored name. If these versions were given up on purpose, reset this deployment: ${reset}.`
  | Resettable => `This deployment's events can be reset: ${reset}.`
  | Unknown(why) =>
    `Add an upcast, or pin the stored name. Only where this deployment is not production, and its app is not in production, can its events be reset instead: ${reset}. (Which applies is not known: ${why}.)`
  }

// ── The comparison ──────────────────────────────────────────────────────────

/** Compares a plugin's record with what its logs were last deployed with: the record to
    write once the deploy is through, or the refusal. Nothing recorded starts and records. */
let compare = (
  ~plugin: string,
  ~logged: option<EventShapes.file>,
  ~current: EventShapes.file,
  ~deployment: unit => deployment,
): result<EventShapes.file, Reventless.StartRefusal.t> =>
  switch logged {
  | None => Ok(current)
  | Some(logged) =>
    switch EventShapes.start(~logged, ~current, ~where=`the ${plugin} logs hold`) {
    | Ok(record) => Ok(record)
    | Error(findings) =>
      Error({
        component: plugin,
        refusals: [StoredEventsUnreadable({plugin, findings, remedy: remedy(deployment())})],
      })
    }
  }

/** The hook the plugin builder calls. A program that did not `load` compares nothing and
    records nothing. */
let hook = (~deployment: unit => deployment) =>
  (~plugin: string, current: EventShapes.file) =>
    switch state.contents {
    | NotLoaded => ()
    | Loaded(records) =>
      switch compare(~plugin, ~logged=records->Dict.get(plugin), ~current, ~deployment) {
      | Ok(record) => pending->Dict.set(plugin, record)
      | Error(refusal) => refusal->Reventless.StartRefusal.throw
      }
    }

/** A record as the table's item, in DynamoDB's attribute JSON. `deployedAt` differs at
    every deploy, so the item is written again after a reset emptied the table. */
let item = (~plugin: string, ~record: EventShapes.file, ~deployedAt: string): string =>
  Dict.fromArray([
    ("id", Dict.fromArray([("S", plugin->JSON.Encode.string)])->JSON.Encode.object),
    (
      "record",
      Dict.fromArray([("S", record->EventShapes.print->JSON.Encode.string)])->JSON.Encode.object,
    ),
    ("deployedAt", Dict.fromArray([("S", deployedAt->JSON.Encode.string)])->JSON.Encode.object),
  ])
  ->JSON.Encode.object
  ->JSON.stringify

// ── Writing ─────────────────────────────────────────────────────────────────

let table: ref<option<PulumiAws.DynamoDb.Table.t>> = ref(None)

/** The table, made once per program. */
let tableFor = (~name: string): PulumiAws.DynamoDb.Table.t =>
  switch table.contents {
  | Some(t) => t
  | None =>
    let t = PulumiAws.DynamoDb.Table.make(
      ~name="EventShapes",
      ~args={
        attributes: [{PulumiAws.DynamoDb.Table.name: "id", type_: "S"}]->Pulumi.Input.make,
        hashKey: "id"->Pulumi.Input.make,
        billingMode: PAY_PER_REQUEST,
        name: name->Pulumi.Input.make,
        tags: AWS.Tags.make(
          ~name="EventShapes",
          ~kind=ReventlessCore.ComponentType.Plugin,
          ~role=EventLog,
          ~scope=Plugin,
        ),
      },
    )
    table := Some(t)
    t
  }

/** Writes the records this deploy compared, once what `dependsOn` names is deployed:
    the functions that read the events. A deploy that fails before them writes nothing. */
let write = (~name: string, ~dependsOn: array<Pulumi.Resource.t>) =>
  pending->Dict.forEachWithKey((record, plugin) => {
    let t = tableFor(~name)
    let _: PulumiAws.DynamoDb.TableItem.t = PulumiAws.DynamoDb.TableItem.make(
      ~name=`EventShapes-${plugin}`,
      ~args={
        tableName: t.name->Pulumi.Output.asInput,
        hashKey: "id"->Pulumi.Input.make,
        item: item(~plugin, ~record, ~deployedAt=Date.make()->Date.toISOString)->Pulumi.Input.make,
      },
      ~opts={dependsOn: dependsOn->Pulumi.Input.make},
    )
    pending->Dict.delete(plugin)
  })
