/***
The key a read model is kept under while several systems share one process: its system and its
name (`Flexibility__TellChargerTodo`). Two systems may each have a read model of one name (a view
of *the sessions*, the to-do list of a step that tells the charger); one local platform runs every
system in one process, and kept by its name alone, the two would share rows, registrations and a
catch-up point. Deployed, every system is a process of its own, so the key names one read model
there either way.

A read model of no system (the platform's own stores) is kept by its name alone. A lookup that
does not know the system (`find` without `~plugin`) still finds a name only one system has.
*/

/** What joins the system to the name: no read model's or system's name has it, and it is a
    plain SQL identifier. */
let separator = "__"

/** The key of `name` in `plugin`; with no plugin, the name itself. */
let of_ = (~plugin: option<string>, name: string): string =>
  switch plugin {
  | Some(p) if p != "" => p ++ separator ++ name
  | _ => name
  }

/** The key of `name` in the system being built now (`ResourceAttribution.current`). */
let current = (name: string): string =>
  of_(~plugin=ResourceAttribution.current.contents.plugin, name)

/** The name a key keeps, without its system: for words a person reads. */
let nameOf = (key: string): string =>
  switch key->String.lastIndexOf(separator) {
  | -1 => key
  | at => key->String.slice(~start=at + String.length(separator))
  }

/** The key among `keys` that `name` names: its key in `plugin` when given, else `name` as it is,
    else the one key of any system that keeps `name`. None when several systems keep it and none
    is said: the wrong system's rows are worse than none. */
let resolve = (keys: array<string>, ~plugin: option<string>=?, name: string): option<string> => {
  let exact = k => keys->Array.includes(k) ? Some(k) : None
  switch plugin->Option.flatMap(p => exact(of_(~plugin=Some(p), name))) {
  | Some(k) => Some(k)
  | None =>
    switch exact(name) {
    | Some(k) => Some(k)
    | None =>
      switch keys->Array.filter(k => k->String.endsWith(separator ++ name)) {
      | [one] => Some(one)
      | _ => None
      }
    }
  }
}

/** The entry of `dict` that `name` names, as `resolve` finds its key. */
let find = (dict: dict<'a>, ~plugin: option<string>=?, name: string): option<'a> =>
  resolve(dict->Dict.keysToArray, ~plugin?, name)->Option.flatMap(k => dict->Dict.get(k))
