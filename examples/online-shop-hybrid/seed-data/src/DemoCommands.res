// Adapter: online-shop-hybrid command values → GraphQL mutations.
//
// This is the only place that knows how this example's commands are exposed on
// the API — the mutation field names and how each variant's payload maps onto
// arguments. Everything above it works in plugin command types; everything
// below it (`ReventlessSeed`) works in generic mutations.
//
// Each encoder pattern-matches the real command variant, so a renamed field or
// a new payload member is a compile error here rather than a rejected mutation
// at seed time. That is the whole point of routing the seed through typed
// commands instead of hand-written GraphQL strings.

open ReventlessSeed

// Mutation fields are `<PluginName>_<CommandVariant>`; aggregates additionally
// carry the entity id as a separate `id` argument.
let catalog = (name: string): string => `Catalog_${name}`
let ordering = (name: string): string => `Ordering_${name}`

/** A `Money.t` argument is a GraphQL input object, and its currency is an
    *enum* rather than a string — the closed ReScript type reaches the API as a
    closed GraphQL type. Quoting it here would be rejected by the server, which
    is the one detail worth centralising in this file. */
let money = (m: Reventless.Money.t): Seed.value => Object([
  ("amount", Float(Reventless.Money.amount(m))),
  ("currency", Enum(Reventless.Currency.toString(m.currency))),
])

/** A `DateRange.t` argument is a GraphQL input object of two ISO instants. `end`
    is the wire field name (`@as("end")` in the type), so it is `end` here too —
    the composite reaches the API as one nested input, not a guessed field pair. */
let dateRange = (r: Reventless.DateRange.t): Seed.value => Object([
  ("start", String(r.start)),
  ("end", String(r.end_)),
])

/** Typed ids reach the API as the strings they are. */
let categoryIdArg = (id: CatalogPlugin.CategoryId.t): Seed.value => Id(
  id->CatalogPlugin.CategoryId.toString,
)
let productIdArg = (id: CatalogSpec.ProductId.t): Seed.value => Id(
  id->CatalogSpec.ProductId.toString,
)
let orderIdArg = (id: OrderingPlugin.OrderId.t): Seed.value => Id(
  id->OrderingPlugin.OrderId.toString,
)
let customerIdArg = (id: OrderingPlugin.CustomerId.t): Seed.value => Id(
  id->OrderingPlugin.CustomerId.toString,
)

// ── Catalog ─────────────────────────────────────────────────────────────────

let addCategory = (command: CatalogPlugin.AddCategory.command): Seed.mutation =>
  switch command {
  | AddCategory({categoryId, name}) =>
    Seed.mutation(
      catalog("AddCategory"),
      [("categoryId", categoryIdArg(categoryId)), ("name", String(name))],
    )
  }

// A category's single image. Only the arms the seed drives are encoded; the alt
// text is optional on the set command and sent only when present.
let categoryImages = (command: CatalogPlugin.CategoryImages.command): Seed.mutation =>
  switch command {
  | SetCategoryImage({categoryId, categoryImage, ?altText}) =>
    let base: array<(string, Seed.value)> = [
      ("categoryId", categoryIdArg(categoryId)),
      ("categoryImage", String(categoryImage)),
    ]
    let alt: array<(string, Seed.value)> = switch altText {
    | Some(text) => [("altText", String(text))]
    | None => []
    }
    Seed.mutation(catalog("SetCategoryImage"), Array.concat(base, alt))
  | RemoveCategoryImage(_) | SetCategoryImageAltText(_) =>
    throw(Seed.Failed("the seed does not drive RemoveCategoryImage / SetCategoryImageAltText"))
  }

// Every arm of the product's set, unlike the category's. The seeded catalog is
// what the gallery is looked at on, and a gallery with one member per product
// exercises none of what the set is for — so the seed chooses a primary and
// captions the members it attaches.
let productImages = (command: CatalogPlugin.ProductImages.command): Seed.mutation =>
  switch command {
  | AttachProductImage({productId, productImage, ?altText}) =>
    let base: array<(string, Seed.value)> = [
      ("productId", productIdArg(productId)),
      ("productImage", String(productImage)),
    ]
    let alt: array<(string, Seed.value)> = switch altText {
    | Some(text) => [("altText", String(text))]
    | None => []
    }
    Seed.mutation(catalog("AttachProductImage"), Array.concat(base, alt))
  | SetPrimaryProductImage({productId, productImage}) =>
    Seed.mutation(
      catalog("SetPrimaryProductImage"),
      [("productId", productIdArg(productId)), ("productImage", String(productImage))],
    )
  | SetProductImageAltText({productId, productImage, altText}) =>
    Seed.mutation(
      catalog("SetProductImageAltText"),
      [
        ("productId", productIdArg(productId)),
        ("productImage", String(productImage)),
        ("altText", String(altText)),
      ],
    )
  | RemoveProductImage(_) => throw(Seed.Failed("the seed does not drive RemoveProductImage"))
  }

let renameCategory = (command: CatalogPlugin.RenameCategory.command): Seed.mutation =>
  switch command {
  | RenameCategory({categoryId, name}) =>
    Seed.mutation(
      catalog("RenameCategory"),
      [("categoryId", categoryIdArg(categoryId)), ("name", String(name))],
    )
  }

let archiveCategory = (command: CatalogPlugin.ArchiveCategory.command): Seed.mutation =>
  switch command {
  | ArchiveCategory({categoryId}) =>
    Seed.mutation(catalog("ArchiveCategory"), [("categoryId", categoryIdArg(categoryId))])
  }

let archiveProduct = (command: CatalogPlugin.ArchiveProduct.command): Seed.mutation =>
  switch command {
  | ArchiveProduct({productId}) =>
    Seed.mutation(catalog("ArchiveProduct"), [("productId", productIdArg(productId))])
  }

let discontinueProduct = (command: CatalogPlugin.DiscontinueProduct.command): Seed.mutation =>
  switch command {
  | DiscontinueProduct({productId}) =>
    Seed.mutation(catalog("DiscontinueProduct"), [("productId", productIdArg(productId))])
  }

let addProduct = (command: CatalogPlugin.AddProduct.command): Seed.mutation =>
  switch command {
  | AddProduct({productId, name, description, price, categoryId}) =>
    Seed.mutation(
      catalog("AddProduct"),
      [
        ("productId", productIdArg(productId)),
        ("name", String(name)),
        ("description", String(description)),
        ("price", money(price)),
        ("categoryId", categoryIdArg(categoryId)),
      ],
    )
  }

let changeProductPrice = (command: CatalogPlugin.ChangeProductPrice.command): Seed.mutation =>
  switch command {
  | ChangeProductPrice({productId, price}) =>
    Seed.mutation(
      catalog("ChangeProductPrice"),
      [("productId", productIdArg(productId)), ("price", money(price))],
    )
  }

let changeProductDescription = (
  command: CatalogPlugin.ChangeProductDescription.command,
): Seed.mutation =>
  switch command {
  | ChangeProductDescription({productId, description}) =>
    Seed.mutation(
      catalog("ChangeProductDescription"),
      [("productId", productIdArg(productId)), ("description", String(description))],
    )
  }

/** InboundTranslationSlice: the mutation arguments are the external input's
    fields, not a command payload — the slice translates them itself. */
let importProduct = (input: CatalogPlugin.ImportProduct.externalInput): Seed.mutation =>
  Seed.mutation(
    catalog("ImportProduct"),
    [
      ("sku", String(input.sku)),
      ("title", String(input.title)),
      ("desc", String(input.desc)),
      ("unitPrice", Int(input.unitPrice)),
      ("currency", String(input.currency)),
      ("category", Id(input.category)),
    ],
  )

// ── Ordering ────────────────────────────────────────────────────────────────

let shippingMethod = (method: OrderingPlugin.PlaceOrder.shippingMethod): Seed.value =>
  switch method {
  | Standard => Enum("Standard")
  | Express => Enum("Express")
  | Pickup => Enum("Pickup")
  }

let placeOrder = (command: OrderingPlugin.PlaceOrder.command): Seed.mutation =>
  switch command {
  | PlaceOrder({
      orderId,
      customerId,
      ?placedFrom,
      ?placedWith,
      ?placedIn,
      lineItems,
      shippingMethod: method,
      deliveryWindow: ?window,
    }) =>
    let base: array<(string, Seed.value)> = [
      ("orderId", orderIdArg(orderId)),
      ("customerId", customerIdArg(customerId)),
      // A list of input objects, which the transport renders as GraphQL literals
      // — the same road `deliveryWindow` takes, one level of nesting further in.
      (
        "lineItems",
        List(
          lineItems->Array.map(({productId, quantity}) => Seed.Object([
            ("productId", productIdArg(productId)),
            ("quantity", Int(quantity)),
          ])),
        ),
      ),
      ("shippingMethod", shippingMethod(method)),
    ]
    // The optional args are sent only when the order has them. Where it was placed
    // from is the platform's to fill; the seed sends its own, which an exempt
    // caller keeps.
    let optional: array<(string, Seed.value)> =
      [
        window->Option.map(w => ("deliveryWindow", dateRange(w))),
        placedFrom->Option.map(a => ("placedFrom", Seed.String(a))),
        placedWith->Option.map(b => ("placedWith", Seed.String(b))),
        placedIn->Option.map(l => ("placedIn", Seed.String(l))),
      ]->Array.keepSome
    Seed.mutation(ordering("PlaceOrder"), base->Array.concat(optional))
  }

let shipOrder = (command: OrderingPlugin.ShipOrder.command): Seed.mutation =>
  switch command {
  | ShipOrder({orderId}) => Seed.mutation(ordering("ShipOrder"), [("orderId", orderIdArg(orderId))])
  }

/** CancelOrder's ReopenOrder variant is `@noApi`, so it has no mutation field to
    encode to — reaching it here means the seed tried to drive an internal-only
    command through the public API. */
let cancelOrder = (command: OrderingPlugin.CancelOrder.command): Seed.mutation =>
  switch command {
  | CancelOrder({orderId}) =>
    Seed.mutation(ordering("CancelOrder"), [("orderId", orderIdArg(orderId))])
  | ReopenOrder(_) =>
    throw(Seed.Failed("ReopenOrder is @noApi — it cannot be seeded through the GraphQL API"))
  }

/** Aggregate commands are exposed as `<Plugin>_<Aggregate>_<Variant>` and take
    the aggregate id alongside the payload. */
let customer = (~id: string, command: OrderingPlugin.Customer.command): Seed.mutation =>
  switch command {
  | Register({email, address, ?customerType}) =>
    Seed.mutation(
      ordering("Customer_Register"),
      [
        ("id", Seed.Id(id)),
        ("email", String(email)),
        ("address", String(address)),
        ...switch customerType {
        | Some(t) => [("customerType", Seed.Enum((t :> string)))]
        | None => []
        },
      ],
    )
  | UpdateEmail({email}) =>
    Seed.mutation(ordering("Customer_UpdateEmail"), [("id", Id(id)), ("email", String(email))])
  | UpdateAddress({address}) =>
    Seed.mutation(
      ordering("Customer_UpdateAddress"),
      [("id", Id(id)), ("address", String(address))],
    )
  | SetAddressLocation({address, location}) =>
    Seed.mutation(
      ordering("Customer_SetAddressLocation"),
      [
        ("id", Id(id)),
        ("address", String(address)),
        ("location", Object([("lat", Float(location.lat)), ("lng", Float(location.lng))])),
      ],
    )
  | Deactivate => Seed.mutation(ordering("Customer_Deactivate"), [("id", Id(id))])
  | Reactivate => Seed.mutation(ordering("Customer_Reactivate"), [("id", Id(id))])
  // `@noApi` — the geocoding slice publishes these onto the command topic
  // directly; they are not mutations, so the seed cannot send them. Failing
  // loudly beats mapping to a field name the schema does not have.
  | SetLocation(_) | MarkAddressUnresolvable(_) =>
    failwith(
      "Customer.SetLocation / MarkAddressUnresolvable are internal (@noApi) — " ++ "seed a located customer with SetAddressLocation instead.",
    )
  // `@noApi` for a stronger reason than the two above: a client never asserts
  // that an address was proven, it presents a secret to the slice that issued
  // one. There is no seedable stand-in, because a command that could set this
  // would be the hole the verification exists to close.
  | MarkEmailVerified(_) =>
    failwith(
      "Customer.MarkEmailVerified is internal (@noApi) — it is a verification " ++ "verdict reported by the slice that issued the challenge, not a mutation.",
    )
  }
