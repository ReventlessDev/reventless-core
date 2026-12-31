// Category aggregate specification.
// A named grouping of products (e.g. "Books", "Electronics").

@@reventless.spec

module Id = CategoryId

@schema
type command =
  | Add({name: string, featured?: bool})
  | Rename({name: string})
  | @authorize(AllowRoles([Admin])) Archive

@schema
type event =
  // `featured` came with version 2: Category_Versions.res reads the older ones.
  | Added({name: string, featured: bool})
  | Renamed({name: string})
  | Archived

@schema
type error =
  | CategoryAlreadyExists
  | CategoryNotFound
  | CategoryAlreadyArchived
