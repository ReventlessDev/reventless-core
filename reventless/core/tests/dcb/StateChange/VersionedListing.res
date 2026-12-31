@@reventless.spec

// `ProductListed` once said `name` and had no `listed`: see the versions file.
@schema
type event = ProductListed({productId: string, title: string, listed: bool})

@schema
type consumedEvent = ProductListed({productId: string, title: string, listed: bool})

@schema
type command = ListProduct({productId: string, title: string})

@schema
type error = AlreadyListed
