// Category aggregate decision.
// Implements the state machine for adding, renaming, and archiving categories.

@@reventless.decision

@schema
type state =
  | NotCreated
  | Active({name: string, featured: bool})
  | Archived

let initialState = NotCreated

let evolve = (state, event) =>
  switch (state, event) {
  | (NotCreated, Added({name, featured})) => Active({name, featured})
  | (Active(_), Added({name, featured})) => Active({name, featured})
  | (Active(s), Renamed({name})) => Active({...s, name})
  | (Active(_), Category.Archived) => Archived
  | (Archived, _) => state
  | (NotCreated, _) => state
  }

let decide = (state, command) =>
  switch (state, command) {
  | (NotCreated, Add({name, ?featured})) =>
    Ok([Added({name, featured: featured->Option.getOr(false)})])
  | (NotCreated, Rename(_)) => Error(CategoryNotFound)
  | (NotCreated, Archive) => Error(CategoryNotFound)
  | (Active(_), Add(_)) => Error(CategoryAlreadyExists)
  | (Active(s), Rename({name})) if name == s.name => Ok([])
  | (Active(_), Rename({name})) => Ok([Renamed({name: name})])
  | (Active(_), Archive) => Ok([Category.Archived])
  | (Archived, Add(_)) => Error(CategoryAlreadyArchived)
  | (Archived, Rename(_)) => Error(CategoryAlreadyArchived)
  | (Archived, Archive) => Ok([]) // idempotent
  }
