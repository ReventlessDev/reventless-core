@@reventless.spec

// `ProductAdded({productId, name})` renamed in the code, its stored names pinned.
@schema
type event =
  | @as("ProductAdded") ItemListed({@as("productId") itemId: string, @as("name") title: string})

// A reader that pins the same names.
@schema
type consumedEvent =
  | @as("ProductAdded") ItemListed({@as("productId") itemId: string, @as("name") title: string})

@schema
type command = ListItem({@as("productId") itemId: string, @as("name") title: string})

@schema
type error = AlreadyListed
