// The view an automation works through, as the plugin's build checks it and its
// structure names it: the view, and the fields `rowsWhere` matches rows on.

type worksThrough = {view: string, fields: array<string>}

let of_ = (
  type item command,
  worksThrough: option<
    module(Reventless.AutomationSlice.WorksThrough with
      type item = item
      and type command = command
    ),
  >,
): option<worksThrough> =>
  worksThrough->Option.map((
    module(W: Reventless.AutomationSlice.WorksThrough with
      type item = item
      and type command = command
    ),
  ) => {view: W.view, fields: W.rowsWhere->Array.map(((field, _)) => field)})

/** The field an index is keyed by, where its key is one field. */
let keyField = (index: Reventless.ReadModel.indexConfig) =>
  switch index.pkFields {
  | Some(fields) if fields->Array.length > 0 => None
  | _ => Some(index.idField->Option.getOr(index.index))
  }

/** The view's index keyed by `field`. */
let indexFor = (indexes: array<Reventless.ReadModel.indexConfig>, field) =>
  indexes->Array.find(index => keyField(index) == Some(field))

/** Whether the plugin keeps the view and indexes every field: each read is then an
    index lookup. `views` holds the plugin's views and their indexes, by name. */
let check = (
  ~slice,
  {view, fields}: worksThrough,
  ~views: dict<array<Reventless.ReadModel.indexConfig>>,
): result<unit, string> =>
  switch views->Dict.get(view) {
  | None =>
    let names = views->Dict.keysToArray->Array.toSorted(String.compare)->Array.join(", ")
    Error(
      `AutomationSlice "${slice}" works through the rows of "${view}", which is no view of its plugin. Views: [${names}].`,
    )
  | Some(indexes) =>
    switch fields->Array.filter(field => indexFor(indexes, field)->Option.isNone) {
    | [] => Ok()
    | unindexed =>
      Error(
        `AutomationSlice "${slice}" matches the rows of "${view}" on ${unindexed->Array.join(
            ", ",
          )}, which "${view}" does not index. Mark each with @index in its state, so every read is an index lookup.`,
      )
    }
  }
