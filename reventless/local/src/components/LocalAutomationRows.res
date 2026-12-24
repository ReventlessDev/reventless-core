// How an automation that works through a view reads its rows on the local platform: the
// view's equality lookup on the first field, the rest compared on the rows it returns.
// The view is the one of the automation's own system (`ReadModelKey`), else the one view
// of that name. And how an automation or an outbound translation reads back its own
// stores when the platform starts.

module Make = (Bus: LocalBus.T) => {
  let holds = (row, (field, value)) =>
    row
    ->JSON.Decode.object
    ->Option.flatMap(d => d->Dict.get(field))
    ->Option.flatMap(JSON.Decode.string) == Some(value)

  let readerFor = (~slice as _): option<ReventlessCore.AutomationSlice_Callback.readRows> => {
    let plugin = ReventlessCore.ResourceAttribution.current.contents.plugin
    let at = (get, name) =>
      get(ReventlessCore.ReadModelKey.of_(~plugin, name))->Option.orElse(get(name))
    Some(
      async (~view, ~where) => {
        let scan = () =>
          switch at(Bus.getQueryDbScan, view) {
          | Some(scanAll) => scanAll()
          | None => JsError.throwWithMessage(`no view ${view} is kept on this platform`)
          }
        let candidates = switch where->Array.get(0) {
        | Some((field, value)) =>
          switch at(Bus.getQueryDbIndexLookup, view) {
          | Some(lookup) => lookup(field, value)
          | None => scan()
          }
        | None => scan()
        }
        candidates->Array.filter(row => where->Array.every(pair => holds(row, pair)))
      },
    )
  }

  let storedRows = (~store): option<unit => array<JSON.t>> => {
    let key = ReventlessCore.ReadModelKey.current(store)
    Some(() => Bus.getQueryDbScan(key)->Option.mapOr([], scan => scan()))
  }
}
