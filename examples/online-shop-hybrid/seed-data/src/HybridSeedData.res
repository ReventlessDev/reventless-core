// The online-shop-hybrid demo data set(s), exported as `Seed.dataSet` values.
//
// This is the shareable artifact: `dataSets` carries everything domain-specific
// — the phases, the view verification, and the summary board — behind the
// generic `Seed.dataSet` shape, so any platform script (this example's
// `platform-local`/`platform-aws`, or a downstream consumer) seeds it with just
// `Seed.Runner.seed(~sets=HybridSeedData.dataSets, ~connect=…)`.
//
// Because every phase drives the public GraphQL command API, a run doubles as a
// smoke test: it exercises the DCB append path, a deliberate command rejection,
// both extension points, and the AutoShipOrder automation. `DemoData.res` holds
// *what* to seed; `DemoCommands.res`
// maps command values onto mutations; the transport and reporting come from
// `ReventlessSeed`.

open ReventlessSeed

// The plugins' identities. `DemoData` is authored as strings; they become typed
// ids where they enter a command.
module CategoryId = CatalogPlugin.CategoryId
module ProductId = CatalogSpec.ProductId
module OrderId = OrderingPlugin.OrderId
module CustomerId = OrderingPlugin.CustomerId

// Every queryable view this example exposes. `Unfillable` is not a way to
// silence a gap — it records a view no volume of seed data can reach, with the
// reason, so a zero is never read as a seeding miss.
let views = [
  Seed.Runner.Seeded("Catalog_Categories"),
  Seed.Runner.Seeded("Catalog_Products"),
  Seed.Runner.Seeded("Catalog_ProductDemands"),
  Seed.Runner.Seeded("Catalog_ImportProductAudits"),
  Seed.Runner.Seeded("Ordering_AvailableProducts"),
  Seed.Runner.Seeded("Ordering_Orders"),
  Seed.Runner.Seeded("Ordering_Customers"),
  Seed.Runner.Seeded("Ordering_AutoShipOrderTodos"),
  // The notification chain, in the order the seeded commands drive it: every
  // registered customer is announced, every placed order asks for a
  // confirmation, and each answer opens a delivery row.
  Seed.Runner.Seeded("Ordering_AnnounceRecipientContactTodos"),
  Seed.Runner.Seeded("Ordering_NotificationIntakeTodos"),
  Seed.Runner.Seeded("Ordering_NotificationSubscriptions"),
  Seed.Runner.Seeded("Ordering_NotificationDeliveries"),
  Seed.Runner.Unfillable(
    "Ordering_Notices",
    "a notice is kept only for a recipient who chose the inbox, and no seeded one has",
  ),
  // Seeded, not `Unfillable`: a send TODO row is opened when the request is
  // collected, before any provider is asked. A platform with no mailer leaves
  // those rows Pending rather than leaving the view empty, which is the outcome
  // the sweep is there to show.
  Seed.Runner.Seeded("Ordering_SendNotificationTodos"),
]

// The fresh-store guard probes these before sending any command — the `Seeded`
// view names, so the pre-flight refusal stays in lockstep with `verifyViews`.
// `Catalog_Categories` leads, so a populated store aborts after one query.
let probeViews = views->Array.filterMap(v =>
  switch v {
  | Seed.Runner.Seeded(name) => Some(name)
  | Seed.Runner.Unfillable(_, _) => None
  }
)

// ── Phases ──────────────────────────────────────────────────────────────────

// Creation and the image are two facts, so two commands: the uploaded ref is set
// after the category exists. A category holds one image, so setting a second
// replaces the first rather than joining it — which is what the edit phase's
// re-image exercises.
let seedCategories = async (categories: array<DemoData.category>, ~client: Seed.Client.t) => {
  await client->Seed.Client.sendAll(
    categories->Array.map(c =>
      DemoCommands.addCategory(AddCategory({categoryId: CategoryId.make(c.id), name: c.name}))
    ),
  )
  let attached = categories->Array.filterMap(c =>
    c.categoryImage->Option.map(categoryImage =>
      DemoCommands.categoryImages(
        SetCategoryImage({
          categoryId: CategoryId.make(c.id),
          categoryImage,
          altText: `${c.name} banner`,
        }),
      )
    )
  )
  await client->Seed.Client.sendAll(attached)
  Seed.Runner.report(
    `categories: ${categories->Array.length->Int.toString} added, ${attached
      ->Array.length
      ->Int.toString} images set`,
  )
}

// The store a product image lives in: the qualified `{plugin}.{store}` the
// catalog plugin's `productImage` field derives, and the key the
// platform publishes that store's presign endpoint under. Naming it is what lets
// a deployment serving several stores put the image in the right one — a
// resolver that just took "the" upload endpoint would upload into whichever
// store came first, with a 2xx and a plausible-looking ref.
let productImageStore = "Catalog.productImages"

// The categories' own store. A separate store rather than a shared "images" one:
// the two asset kinds are wiped, permissioned and prefixed independently, and a
// store whose name describes half its contents is the kind of thing nobody
// renames once refs are in an append-only log.
let categoryImageStore = "Catalog.categoryImages"

// Upload each product's deterministic placeholder SVG through the store's
// upload endpoint and swap the image field for the returned served `/{prefix}/{key}`
// ref, so the demo image travels the real upload → store → serve loop (local
// dev store or AWS bucket) exactly like a user upload — no external image URL.
let uploadProductImages = async (
  products: array<DemoData.product>,
  ~client: Seed.Client.t,
  ~store: string,
): array<DemoData.product> => {
  let out = []
  for i in 0 to products->Array.length - 1 {
    switch products->Array.get(i) {
    | Some(p) =>
      let svg = DemoData.productSvg(~name=p.name, ~index=i)
      switch await Seed.Upload.uploadAsset(
        ~client,
        ~store,
        ~bytes=svg,
        ~fileName=`${p.id}.svg`,
        ~contentType="image/svg+xml",
      ) {
      | Ok(servedRef) => out->Array.push({...p, productImage: Some(servedRef)})
      | Error(msg) => throw(Seed.Failed(`product image upload for ${p.id} failed: ${msg}`))
      }
    | None => ()
    }
  }
  Seed.Runner.report(
    `product images: ${out->Array.length->Int.toString} uploaded to the served bucket`,
  )
  out
}

// The category counterpart of `uploadProductImages`, and the same reason for
// existing: the demo image travels the real upload → store → serve loop rather
// than arriving as an external URL.
let uploadCategoryImages = async (
  categories: array<DemoData.category>,
  ~client: Seed.Client.t,
  ~store: string,
): array<DemoData.category> => {
  let out = []
  for i in 0 to categories->Array.length - 1 {
    switch categories->Array.get(i) {
    | Some(c) =>
      let svg = DemoData.categorySvg(~name=c.name, ~index=i)
      switch await Seed.Upload.uploadAsset(
        ~client,
        ~store,
        ~bytes=svg,
        ~fileName=`${c.id}.svg`,
        ~contentType="image/svg+xml",
      ) {
      | Ok(servedRef) => out->Array.push({...c, categoryImage: Some(servedRef)})
      | Error(msg) => throw(Seed.Failed(`category image upload for ${c.id} failed: ${msg}`))
      }
    | None => ()
    }
  }
  Seed.Runner.report(
    `category images: ${out->Array.length->Int.toString} uploaded to the served bucket`,
  )
  out
}

let seedProducts = async (products: array<DemoData.product>, ~client: Seed.Client.t) => {
  await client->Seed.Client.sendAll(
    products->Array.map(p =>
      DemoCommands.addProduct(
        AddProduct({
          productId: ProductId.make(p.id),
          name: p.name,
          description: p.description,
          price: p.price,
          categoryId: CategoryId.make(p.categoryId),
        }),
      )
    ),
  )
  let attached =
    products->Array.filterMap(p =>
      p.productImage->Option.map(productImage =>
        DemoCommands.productImages(
          AttachProductImage({productId: ProductId.make(p.id), productImage, altText: p.name}),
        )
      )
    )
  await client->Seed.Client.sendAll(attached)
  Seed.Runner.report(
    `products: ${products->Array.length->Int.toString} added, ${attached
      ->Array.length
      ->Int.toString} images attached`,
  )
}

// A product's set with more than one member in it, which no seeded product had
// before: one image each exercised the append arm and nothing else, so the
// gallery, the choice of primary and the per-member caption were all code no run
// ever reached. `extra` is `(productId, ref)` pairs — a second and third view of
// products the caller picked — and each pair is attached with its own caption,
// then the last of a product's extras is made the primary.
let seedProductGallery = async (
  ~client: Seed.Client.t,
  ~extra: array<(string, string, string)>,
) => {
  await client->Seed.Client.sendAll(
    extra->Array.map(((productId, productImage, altText)) =>
      DemoCommands.productImages(
        AttachProductImage({productId: ProductId.make(productId), productImage, altText}),
      )
    ),
  )
  // The primary is chosen rather than left to the first-attached fallback, so a
  // reader can tell the two apart: a row whose primary is its *second* image is
  // the only evidence the choice was honored.
  let chosen =
    extra
    ->Array.filterMap(((productId, productImage, _)) =>
      productImage->String.endsWith("-v2.svg") ? Some((productId, productImage)) : None
    )
    ->Array.map(((productId, productImage)) =>
      DemoCommands.productImages(
        SetPrimaryProductImage({productId: ProductId.make(productId), productImage}),
      )
    )
  await client->Seed.Client.sendAll(chosen)
  Seed.Runner.report(
    `product galleries: ${extra->Array.length->Int.toString} extra images attached, ${chosen
      ->Array.length
      ->Int.toString} primaries chosen`,
  )
}

// One command the domain must refuse, sent on purpose: re-adding a productId
// that already exists. It comes back as CommandRejected/ProductAlreadyExists and
// appends nothing, so the run shows the rejection path next to the accepted
// ones. Acceptance is the failure mode here — a duplicate that slipped through
// would leave two ProductAdded events on the same id — so any other answer
// aborts the seed instead of passing quietly.
let seedRejectedDuplicate = async (products: array<DemoData.product>, ~client: Seed.Client.t) =>
  switch products->Array.get(0) {
  | Some(p) =>
    let expect = Seed.Client.Refused("ProductAlreadyExists")
    let (answer, ok) = await client->Seed.Client.sendExpecting(
      DemoCommands.addProduct(
        AddProduct({
          productId: ProductId.make(p.id),
          name: p.name,
          description: p.description,
          price: p.price,
          categoryId: CategoryId.make(p.categoryId),
        }),
      ),
      ~expect,
    )
    let came = Seed.Client.answerWords(answer)
    if ok {
      Seed.Runner.report(`duplicate guard: re-adding ${p.id} was ${came} (expected)`)
    } else {
      throw(
        Seed.Failed(
          `duplicate guard: re-adding product ${p.id} was ${came}, not ${Seed.Client.expectedWords(
              expect,
            )}`,
        ),
      )
    }
  | None => ()
  }

// Price changes, as (productId, new price) pairs. A repricing crosses the Products
// extension point, so a later order is priced at the new figure.
let seedRepricing = async (
  ~client: Seed.Client.t,
  ~repriced: array<(string, Reventless.Money.t)>,
) => {
  await client->Seed.Client.sendAll(
    repriced->Array.map(((productId, price)) =>
      DemoCommands.changeProductPrice(
        ChangeProductPrice({productId: ProductId.make(productId), price}),
      )
    ),
  )
  Seed.Runner.report(`catalog: ${repriced->Array.length->Int.toString} repriced`)
}

let seedRedescriptions = async (~client: Seed.Client.t, ~redescribed: array<(string, string)>) => {
  await client->Seed.Client.sendAll(
    redescribed->Array.map(((productId, description)) =>
      DemoCommands.changeProductDescription(
        ChangeProductDescription({productId: ProductId.make(productId), description}),
      )
    ),
  )
  Seed.Runner.report(`catalog: ${redescribed->Array.length->Int.toString} redescribed`)
}

let seedCategoryEdits = async (
  ~client: Seed.Client.t,
  ~renamed: array<(string, string)>,
  // (categoryId, a freshly uploaded ref) for a category that gets its image
  // replaced. Empty when uploads are off.
  ~reimage: array<(string, string)>,
  ~archived: array<string>,
) => {
  await client->Seed.Client.sendAll(
    renamed->Array.map(((categoryId, name)) =>
      DemoCommands.renameCategory(RenameCategory({categoryId: CategoryId.make(categoryId), name}))
    ),
  )
  // Re-image one live category, so the replacement path is exercised next to the
  // rename: one command, and the log shows the old ref leaving before the new one
  // arrives. The ref must differ from the first — setting the same ref is the
  // idempotent arm and appends nothing, which would leave this phase reporting
  // work it did not do.
  await client->Seed.Client.sendAll(
    reimage->Array.map(((categoryId, categoryImage)) =>
      DemoCommands.categoryImages(
        SetCategoryImage({
          categoryId: CategoryId.make(categoryId),
          categoryImage,
          altText: "updated banner",
        }),
      )
    ),
  )
  await client->Seed.Client.sendAll(
    archived->Array.map(id =>
      DemoCommands.archiveCategory(ArchiveCategory({categoryId: CategoryId.make(id)}))
    ),
  )
  Seed.Runner.report(
    `categories: ${renamed->Array.length->Int.toString} renamed, ${reimage
      ->Array.length
      ->Int.toString} re-imaged, ${archived->Array.length->Int.toString} archived`,
  )
}

let seedSupplierFeed = async (~client: Seed.Client.t) => {
  for i in 0 to DemoData.supplierFeed->Array.length - 1 {
    switch DemoData.supplierFeed->Array.get(i) {
    | Some(row) =>
      // One feed row is deliberately invalid, so a translation rejection is an
      // expected outcome here rather than a seeding failure.

      (
        await client->Seed.Client.send(
          DemoCommands.importProduct(row),
          ~tolerate=["TranslationFailed"],
        )
      )->ignore
    | None => ()
    }
  }
  // Cross-check the per-request outcomes against the slice's audit view. The
  // slice writes an audit row as it receives each feed row, but we read it back
  // over a separate, eventually-consistent query — so poll until the expected
  // tally appears rather than asserting on a single immediate read (which would
  // race the projection and spuriously report 0/0). Same pattern as the id waits
  // above.
  let countWith = (audits, status) =>
    audits->Array.filter(a => a->Seed.Client.nodeString("status") == Some(status))->Array.length
  let expectedSuccesses = (await DemoData.importedSkus())->Array.length
  let expectedFailures = DemoData.supplierFeed->Array.length - expectedSuccesses
  let expected = `${expectedSuccesses->Int.toString} Success / ${expectedFailures->Int.toString} Failure`
  let audits = await client->Seed.Client.queryAllNodesUntil(
    ~field="Catalog_ImportProductAudits",
    ~selection="status",
    ~satisfied=audits =>
      audits->countWith("Success") == expectedSuccesses &&
        audits->countWith("Failure") == expectedFailures,
    ~onTimeout=audits => {
      let successes = audits->countWith("Success")
      let failures = audits->countWith("Failure")
      let total = audits->Array.length
      total == 0
        ? `supplier feed: the import audit view (Catalog_ImportProductAudits) never became non-empty. All ${DemoData.supplierFeed
            ->Array.length
            ->Int.toString} import commands were accepted by the API, yet no audit rows appeared — the ImportProduct slice is not persisting its audit log (or it is not queryable through this view). Expected ${expected}.`
        : `supplier feed: the audit view settled on ${successes->Int.toString} Success / ${failures->Int.toString} Failure (${total->Int.toString} rows), expected ${expected} — the feed produced a different set of outcomes than the seed data describes.`
    },
  )
  let successes = audits->countWith("Success")
  let failures = audits->countWith("Failure")
  Seed.Runner.report(
    `supplier feed: ${successes->Int.toString} imported, ${failures->Int.toString} rejected (both shown in the audit view)`,
  )
}

let seedCustomers = async (customers: array<DemoData.customer>, ~client: Seed.Client.t) => {
  await client->Seed.Client.sendAll(
    customers->Array.map(c =>
      DemoCommands.customer(~id=c.id, Register({email: c.email, address: c.address}))
    ),
  )
  // Give every customer a map coordinate so the Customers map view renders a
  // pin per row. The seed is a client that already knows both halves, so it
  // sends them together — which is also what keeps the geocoding slice from
  // spending a request per seeded customer on addresses it was handed.
  await client->Seed.Client.sendAll(
    customers->Array.map(c =>
      DemoCommands.customer(
        ~id=c.id,
        SetAddressLocation({address: c.address, location: {lat: c.lat, lng: c.lng}}),
      )
    ),
  )
  Seed.Runner.report(`customers: ${customers->Array.length->Int.toString} registered`)
}

// Address changes, as (customerId, new address) pairs. Sent without a location,
// so the geocoding slice resolves each one.
let seedAddressMoves = async (~client: Seed.Client.t, ~moved: array<(string, string)>) => {
  await client->Seed.Client.sendAll(
    moved->Array.map(((id, next)) => DemoCommands.customer(~id, UpdateAddress({address: next}))),
  )
  Seed.Runner.report(`customers: ${moved->Array.length->Int.toString} moved`)
}

let seedBrowser = "Mozilla/5.0 (Reventless demo seed)"

let seedOrders = async (orders: array<DemoData.order>, ~client: Seed.Client.t) => {
  for i in 0 to orders->Array.length - 1 {
    switch orders->Array.get(i) {
    | Some(order) =>
      (
        await client->Seed.Client.send(
          DemoCommands.placeOrder(
            PlaceOrder({
              orderId: OrderId.make(order.id),
              customerId: CustomerId.make(order.customerId),
              // A documentation address, a browser and a language of the seed's own.
              placedFrom: `192.0.2.${(mod(i, 254) + 1)->Int.toString}`,
              placedWith: seedBrowser,
              // The moment stays the platform's: an order placed in the past would be
              // cancelled as unshipped.
              placedIn: "en",
              lineItems: order.lineItems,
              shippingMethod: order.shippingMethod,
              deliveryWindow: ?order.deliveryWindow,
            }),
          ),
        )
      )->ignore
      if mod(i + 1, 50) == 0 {
        Seed.Runner.report(
          `orders: ${(i + 1)->Int.toString}/${orders->Array.length->Int.toString} placed`,
        )
      }
    | None => ()
    }
  }
  let countMethod = (method: OrderingPlugin.PlaceOrder.shippingMethod) =>
    orders->Array.filter(o => o.shippingMethod == method)->Array.length
  Seed.Runner.report(
    `orders: ${orders->Array.length->Int.toString} placed (Standard ${countMethod(
        Standard,
      )->Int.toString}, Express ${countMethod(Express)->Int.toString}, Pickup ${countMethod(
        Pickup,
      )->Int.toString}) — Express placements were auto-shipped on arrival`,
  )
}

let seedShipments = async (~client: Seed.Client.t, ~orderIds: array<string>) => {
  await client->Seed.Client.sendAll(
    orderIds->Array.map(id => DemoCommands.shipOrder(ShipOrder({orderId: OrderId.make(id)}))),
  )
  Seed.Runner.report(`shipments: ${orderIds->Array.length->Int.toString} Standard orders shipped`)
}

let seedCancellations = async (~client: Seed.Client.t, ~orderIds: array<string>) => {
  await client->Seed.Client.sendAll(
    orderIds->Array.map(id => DemoCommands.cancelOrder(CancelOrder({orderId: OrderId.make(id)}))),
  )
  Seed.Runner.report(`cancellations: ${orderIds->Array.length->Int.toString} orders cancelled`)
}

let seedDeactivations = async (~client: Seed.Client.t, ~customerIds: array<string>) => {
  await client->Seed.Client.sendAll(
    customerIds->Array.map(id => DemoCommands.customer(~id, Deactivate)),
  )
  Seed.Runner.report(`customers: ${customerIds->Array.length->Int.toString} deactivated`)
}

// The two ways a product leaves the shelf, run late for the reason the archived
// category is archived late: withdrawn before anything points at it, a product
// demonstrates nothing. Withdrawn after the orders exist, it shows an order still
// resolving a product the catalog no longer offers — which is the case the whole
// feature is for — and it shows the withdrawal crossing the extension point into
// Ordering, where the shopper's `AvailableProducts` drops the row.
let seedProductRetirements = async (
  ~client: Seed.Client.t,
  ~archived: array<string>,
  ~discontinued: array<string>,
  // How many products the shop holds retired once these land, counting any
  // retired before this run.
  ~expectedRetired: int,
) => {
  await client->Seed.Client.sendAll(
    archived->Array.map(id =>
      DemoCommands.archiveProduct(ArchiveProduct({productId: ProductId.make(id)}))
    ),
  )
  await client->Seed.Client.sendAll(
    discontinued->Array.map(id =>
      DemoCommands.discontinueProduct(DiscontinueProduct({productId: ProductId.make(id)}))
    ),
  )
  // Wait for the projection rather than reporting the commands as though they
  // had already landed. A line reading "1 archived" beside a shelf count of
  // "Archived 0" further down is the bug report the plan's own note warns about,
  // and it is produced by a race rather than by a fault.
  //
  // Read with `includeRetired` for the obvious reason: without it the rows this
  // is waiting for are precisely the ones the resolvers withhold.
  let retiredNow = nodes =>
    nodes
    ->Array.filter(n =>
      switch n->Seed.Client.nodeString("shelfStatus") {
      | Some("Archived") | Some("Discontinued") => true
      | _ => false
      }
    )
    ->Array.length
  let _ = await client->Seed.Client.queryAllNodesUntil(
    ~field="Catalog_Products",
    ~selection="shelfStatus",
    ~args="includeRetired: true",
    ~satisfied=nodes => retiredNow(nodes) >= expectedRetired,
    ~onTimeout=nodes =>
      `catalog retirements: expected ${expectedRetired->Int.toString} withdrawn products, saw ${retiredNow(
          nodes,
        )->Int.toString}`,
  )
  Seed.Runner.report(
    `catalog retirements: ${archived->Array.length->Int.toString} archived, ${discontinued
      ->Array.length
      ->Int.toString} discontinued`,
  )
}

// ── Demo owners ─────────────────────────────────────────────────────────────

// Resolve the two demo owners against the platform being seeded, and say what
// was resolved and from where. `DemoData` owns which account stands for which
// owner; the connection owns which accounts exist and who this run is. Reported
// on every run, warning included, because the failure this prevents is silent:
// the notification chain, the projection and the owner resolver all work, and
// the view is full for the seeder and empty for every human.
let resolveDemoOwners = (connection: Seed.connection): DemoData.owners => {
  let owners = DemoData.resolveOwners(
    ~accounts=connection.accounts,
    ~caller=connection.caller,
    ~callerId=connection.callerId,
  )
  Seed.Runner.heading("Demo owners:")
  owners->DemoData.all->Array.forEach(o => Seed.Runner.report(DemoData.describeOwner(o)))
  let warnings =
    owners
    ->DemoData.all
    ->Array.filterMap(o =>
      DemoData.ownerWarning(o, ~caller=connection.caller, ~callerId=connection.callerId)
    )
  if warnings->Array.length > 0 {
    Seed.Runner.heading("WARNING — the demo owners cannot be keyed to this platform:")
    warnings->Array.forEach(w => Console.log(`  - ${w}`))
  }
  owners
}

// ── Owner-scoped acceptance ─────────────────────────────────────────────────

// How many rows an owner-scoped view must hold for the account it belongs to.
// `Exactly` is the point: correct scoping and scoping that matches nothing are
// both satisfied by a non-zero total held elsewhere, so only a count that names
// the owner's share distinguishes them.
type owned = Exactly(int) | AtLeast(int)

let ownedSatisfied = (o: owned, n: int): bool =>
  switch o {
  | Exactly(k) => n == k
  | AtLeast(k) => n >= k
  }

let ownedDescribe = (o: owned): string =>
  switch o {
  | Exactly(k) => `exactly ${k->Int.toString}`
  | AtLeast(k) => `at least ${k->Int.toString}`
  }

let expectOwned = async (
  client: Seed.Client.t,
  ~field: string,
  ~expected: owned,
  ~who: string,
  ~ownerId: string,
) => {
  let _ = await client->Seed.Client.queryAllNodesUntil(
    ~field,
    ~selection="id",
    ~satisfied=nodes => expected->ownedSatisfied(nodes->Array.length),
    ~onTimeout=nodes => {
      let saw = nodes->Array.length->Int.toString
      let cause =
        nodes->Array.length == 0
          ? `Nothing in this view is keyed to "${ownerId}". The rows were seeded under a ` ++
            `different id than the one this account's bearer presents — see the demo-owner ` ++ `resolution reported at the start of the run.`
          : `The seeding account may not be exempt from owner scoping, in which case every row ` ++ `landed on it rather than on the owner the data set named.`
      `owner-scoped read: "${who}" sees ${saw} row(s) in ${field}, expected ${expected->ownedDescribe}.\n  ${cause}`
    },
  )
  Seed.Runner.report(`${field}: ${expected->ownedDescribe} for ${who} ✓`)
}

/**
 * Reads the owner-scoped views back as the demo shopper, under its own narrowed
 * token.
 *
 * `verifyViews` counts every view with the SEEDING client, which is elevated —
 * so it answers for all owners at once and reports success on a data set no
 * account on the deployment can read. That is the same "is it broken or is it
 * empty?" ambiguity the harness exists to remove, reproduced one layer up. This
 * is the assertion that fails when it regresses.
 *
 * Skipped per owner when no accounts file supplied that account's password: a
 * run on the non-interactive path has one identity and cannot mint a second.
 */
let verifyOwnerScopedRead = async (
  connection: Seed.connection,
  ~owner: DemoData.demoOwner,
  ~orderCount: int,
) =>
  switch connection.accounts->Array.find(u => u.username == owner.username) {
  | None =>
    Seed.Runner.report(
      `${owner.role}: skipped — no accounts file supplied a password for ` ++
      `"${owner.username}", so this run cannot read as it.`,
    )
  | Some(account) =>
    let client = await Seed.Connect.clientFor(connection, ~account)
    let who = `${account.username} (${owner.id})`
    switch Seed.Client.identitySummary(client) {
    | Some(summary) => Seed.Runner.report(`reading as ${who} — ${summary}`)
    | None => Seed.Runner.report(`reading as ${who}`)
    }
    let ownerId = owner.id
    await expectOwned(
      client,
      ~field="Ordering_Orders",
      ~expected=Exactly(orderCount),
      ~who,
      ~ownerId,
    )
    // One row per recipient, materialised in full by the subscriptions view.
    await expectOwned(
      client,
      ~field="Ordering_NotificationSubscriptions",
      ~expected=Exactly(1),
      ~who,
      ~ownerId,
    )
    // Not an exact count: how many notifications an order produces is the
    // notification domain's business, and pinning it here would make this
    // assertion fail on a change that has nothing to do with owner scoping.
    // Suppressed rows are `@retired` and withheld from this caller anyway.
    await expectOwned(
      client,
      ~field="Ordering_NotificationDeliveries",
      ~expected=AtLeast(1),
      ~who,
      ~ownerId,
    )
  }

// Every owner-scoped account, each under its own token. `admin` is checked too
// even though it is elevated — `Storefront.elevatedGroups` exempts it from the
// narrowing, so it should see EVERY order, and asserting its own 3 here would
// fail. What its row proves is the other half: that its customer, subscription
// and delivery rows exist at all, which is what its storefront screens render.
let verifyOwnerScopedReads = async (connection: Seed.connection, ~owners: DemoData.owners) => {
  Seed.Runner.heading("Owner-scoped reads, as each demo account:")
  await verifyOwnerScopedRead(
    connection,
    ~owner=owners.shopper,
    ~orderCount=DemoData.demoShopperOrderCount,
  )
  // The account that had a working login and an empty shop: it holds `Shopper`
  // but not an elevated group, so nothing but a row of its own fills its
  // storefront.
  await verifyOwnerScopedRead(
    connection,
    ~owner=owners.merchandiser,
    ~orderCount=DemoData.demoMerchandiserOrderCount,
  )
}

// ── Summary ─────────────────────────────────────────────────────────────────

let summarise = async (~client: Seed.Client.t, ~counts: dict<int>) => {
  // `lifecycle`, not `status`: the Orders view names its lifecycle field by the
  // convention rather than annotating it. The audit view above still reads
  // `status`, because a framework-generated row's field name is a published wire
  // name and stays as it is.
  let orders = await client->Seed.Client.queryAllNodes(
    ~field="Ordering_Orders",
    ~selection="lifecycle shippingMethod",
  )
  let lifecycles = ["Placed", "Shipped", "Cancelled"]
  let methods = ["Standard", "Express", "Pickup"]
  let countCell = (lifecycle, method) =>
    orders
    ->Array.filter(o =>
      o->Seed.Client.nodeString("lifecycle") == Some(lifecycle) &&
        o->Seed.Client.nodeString("shippingMethod") == Some(method)
    )
    ->Array.length
  let countLifecycle = lifecycle =>
    orders
    ->Array.filter(o => o->Seed.Client.nodeString("lifecycle") == Some(lifecycle))
    ->Array.length

  let demand = await client->Seed.Client.queryAllNodes(
    ~field="Catalog_ProductDemands",
    ~selection="name orderCount",
  )
  let orderCountOf = node =>
    switch node->Seed.Client.field("orderCount") {
    | Some(Number(n)) => n->Int.fromFloat
    | _ => 0
    }
  let ranked = demand->Array.toSorted((a, b) => Int.compare(orderCountOf(b), orderCountOf(a)))
  let withDemand = ranked->Array.filter(n => orderCountOf(n) > 0)
  let head =
    ranked
    ->Array.slice(~start=0, ~end=3)
    ->Array.map(n =>
      `${n->Seed.Client.nodeString("name")->Option.getOr("?")} (${orderCountOf(n)->Int.toString})`
    )
    ->Array.join(", ")

  // The retirements, read back and counted by state. This query runs as the seed's
  // own caller — `admin`, which the deployment lists as elevated — so it returns
  // retired rows and the view counts above do NOT drop. That is correct behavior
  // and reads exactly like a bug, so it is stated rather than left to be
  // rediscovered. The line below is what an elevated caller sees; a scoped one
  // sees neither of these rows.
  let shelved = await client->Seed.Client.queryAllNodes(
    ~field="Catalog_Products",
    ~selection="name shelfStatus",
    ~args="includeRetired: true",
  )
  let countShelf = state =>
    shelved
    ->Array.filter(p => p->Seed.Client.nodeString("shelfStatus") == Some(state))
    ->Array.length

  Seed.Runner.heading("Seeded:")
  Console.log(
    `  order lifecycle: ${lifecycles
      ->Array.map(s => `${s} ${countLifecycle(s)->Int.toString}`)
      ->Array.join(", ")}`,
  )
  Console.log(
    `  product shelf:   ${["Listed", "Archived", "Discontinued"]
      ->Array.map(s => `${s} ${countShelf(s)->Int.toString}`)
      ->Array.join(", ")} (elevated view — a scoped caller sees only the Listed ones)`,
  )
  Console.log(`  demand head:   ${head}`)
  Console.log(
    `  demand spread: ${withDemand->Array.length->Int.toString}/${ranked
      ->Array.length
      ->Int.toString} products ordered, tail min ${withDemand
      ->Array.last
      ->Option.mapOr(0, orderCountOf)
      ->Int.toString}`,
  )

  Console.log("")
  Console.log("  lifecycle × shippingMethod:")
  Console.log(
    `    ${" "->String.padEnd(10, " ")}${methods
      ->Array.map(m => m->String.padStart(10, " "))
      ->Array.join("")}`,
  )
  lifecycles->Array.forEach(lifecycle =>
    Console.log(
      `    ${lifecycle->String.padEnd(10, " ")}${methods
        ->Array.map(m => countCell(lifecycle, m)->Int.toString->String.padStart(10, " "))
        ->Array.join("")}`,
    )
  )

  let observedLifecycles = lifecycles->Array.filter(s => countLifecycle(s) > 0)
  let spreadWarning = if observedLifecycles->Array.length < 3 {
    [
      `the board shows only ${observedLifecycles
        ->Array.length
        ->Int.toString} of the 3 order lifecycle states (${observedLifecycles->Array.join(
          ", ",
        )}) — the shipping-method mix or the batch-dispatch share needs adjusting.`,
    ]
  } else {
    []
  }
  Seed.Runner.warn(Array.concat(spreadWarning, Seed.Runner.unfillableWarnings(~views, ~counts)))
}

// ── Run ─────────────────────────────────────────────────────────────────────

// The shared seed run, parameterized only by volume so every data set walks the
// same phases. Uploads no-op when `SEED_SKIP_UPLOADS` is set, keeping the image
// fields empty rather than failing.
let run = async (
  connection: Seed.connection,
  ~productCount: int,
  ~customerCount: int,
  ~orderCount: int,
): unit => {
  let client = connection.client
  // Before anything is built: the demo customers and the orders assigned to them
  // are both keyed by these ids, and an id resolved after the fact is an id the
  // commands already went out without.
  let owners = resolveDemoOwners(connection)

  let built = DemoData.buildProducts(~random=DemoData.firstRunRandom, ~count=productCount, ())
  let products = switch connection.uploadsSkipped {
  | false => await uploadProductImages(built, ~client, ~store=productImageStore)
  | true =>
    Seed.Runner.report(`product images: skipped (SEED_SKIP_UPLOADS) — productImage left absent`)
    built
  }
  let categories = switch connection.uploadsSkipped {
  | false => await uploadCategoryImages(DemoData.categories, ~client, ~store=categoryImageStore)
  | true =>
    Seed.Runner.report(`category images: skipped (SEED_SKIP_UPLOADS) — categoryImage left absent`)
    DemoData.categories
  }
  // A second, visibly different image for one live category, so the edit phase
  // has a ref to change *to*. Uploaded here rather than in the edit phase
  // because this is where the store and the skip flag already are.
  let reimage = switch (
    connection.uploadsSkipped,
    categories->Array.filter(c => !c.archive)->Array.get(2),
  ) {
  | (false, Some(c)) =>
    switch await Seed.Upload.uploadAsset(
      ~client,
      ~store=categoryImageStore,
      ~bytes=DemoData.categorySvg(~name=`${c.name} (updated)`, ~index=101),
      ~fileName=`${c.id}-v2.svg`,
      ~contentType="image/svg+xml",
    ) {
    | Ok(servedRef) => [(c.id, servedRef)]
    | Error(msg) => throw(Seed.Failed(`category re-image upload for ${c.id} failed: ${msg}`))
    }
  | _ => []
  }
  // Two more views of the first few products, so at least some rows have a
  // gallery rather than a single image. Uploaded here for `reimage`'s reason —
  // this is where the store and the skip flag already are — and deliberately a
  // subset: a catalog where every row has three images cannot show that the
  // one-image case still renders.
  let extraProductImages = switch connection.uploadsSkipped {
  | true => []
  | false =>
    let out = []
    let picked = products->Array.slice(~start=0, ~end=3)
    for i in 0 to picked->Array.length - 1 {
      switch picked->Array.get(i) {
      | Some(p) =>
        // `-v2` then `-v3`, and the suffix is read back by `seedProductGallery`
        // to decide which one becomes the primary.
        let views = [("v2", "back", 200 + i), ("v3", "detail", 300 + i)]
        for v in 0 to views->Array.length - 1 {
          switch views->Array.get(v) {
          | Some((suffix, angle, index)) =>
            switch await Seed.Upload.uploadAsset(
              ~client,
              ~store=productImageStore,
              ~bytes=DemoData.productSvg(~name=`${p.name} (${angle})`, ~index),
              ~fileName=`${p.id}-${suffix}.svg`,
              ~contentType="image/svg+xml",
            ) {
            | Ok(servedRef) => out->Array.push((p.id, servedRef, `${p.name}, ${angle}`))
            | Error(msg) =>
              throw(Seed.Failed(`extra product image upload for ${p.id} failed: ${msg}`))
            }
          | None => ()
          }
        }
      | None => ()
      }
    }
    Seed.Runner.report(
      `extra product images: ${out->Array.length->Int.toString} uploaded to the served bucket`,
    )
    out
  }
  let generatedCustomers = DemoData.buildCustomers(
    ~random=DemoData.firstRunRandom,
    ~count=customerCount,
    (),
  )
  // The demo logins are registered as customers but are deliberately NOT part of
  // the weighted draw below: their order counts are fixed by index, and letting
  // them also be sampled would make those counts approximate again.
  let customers = generatedCustomers->Array.concat(DemoData.demoCustomers(owners))
  let today = Date.now()
  let orders = DemoData.buildOrders(
    ~random=DemoData.firstRunRandom,
    ~productIds=products->Array.map(p => p.id),
    ~customerIds=generatedCustomers->Array.map(c => c.id),
    ~reserved=DemoData.demoOrderCustomers(owners),
    ~count=orderCount,
    ~today,
    (),
  )
  // Drawn after the orders, where the address draws have always come in the
  // shared stream, so the rest of the data set is unchanged by where they are sent.
  let moved =
    DemoData.movedCustomers(generatedCustomers)->Array.map(c => (
      c.id,
      DemoData.newAddress(~random=DemoData.firstRunRandom),
    ))

  await seedCategories(categories, ~client)
  await seedProducts(products, ~client)
  await seedProductGallery(~client, ~extra=extraProductImages)
  await seedRejectedDuplicate(products, ~client)
  await seedRepricing(
    ~client,
    ~repriced=DemoData.repricedProducts(products)->Array.map(p => (
      p.id,
      DemoData.discountedPrice(p),
    )),
  )
  await seedRedescriptions(
    ~client,
    ~redescribed=DemoData.redescribedProducts(products)->Array.map(p => (
      p.id,
      `${p.description} Updated listing copy.`,
    )),
  )
  await seedCategoryEdits(
    ~client,
    ~renamed=[(DemoData.renamedCategoryId, DemoData.renamedCategoryName)],
    ~reimage,
    ~archived=categories->Array.filter(c => c.archive)->Array.map(c => c.id),
  )
  await seedSupplierFeed(~client)
  await seedCustomers(customers, ~client)
  await seedAddressMoves(~client, ~moved)

  // Products reach Ordering asynchronously through the Products extension
  // point; PlaceOrder rejects until the shadow copy lands.
  let expected = Array.concat(products->Array.map(p => p.id), await DemoData.importedSkus())
  let available = await client->Seed.Client.waitForIds(
    ~field="Ordering_AvailableProductsByIds",
    ~ids=expected,
  )
  Seed.Runner.report(`ordering: ${available->Int.toString} products available`)

  await seedOrders(orders, ~client)
  // Every order but an Express one is still Placed: those ship on arrival.
  let placed = orders->Array.filter(o => o.shippingMethod != Express)->Array.map(DemoData.placedOf)
  let shipping = DemoData.dueForShipping(placed, ~today)
  await seedShipments(~client, ~orderIds=shipping)
  await seedCancellations(~client, ~orderIds=DemoData.cancellations(placed, ~shipping, ~max=2))
  await seedDeactivations(
    ~client,
    ~customerIds=DemoData.deactivatedCustomers(generatedCustomers)->Array.map(c => c.id),
  )
  let archived = DemoData.archivedProducts(products)->Array.map(p => p.id)
  let discontinued = DemoData.discontinuedProducts(products)->Array.map(p => p.id)
  await seedProductRetirements(
    ~client,
    ~archived,
    ~discontinued,
    ~expectedRetired=archived->Array.length + discontinued->Array.length,
  )

  let counts = await Seed.Runner.verifyViews(client, ~views)
  await verifyOwnerScopedReads(connection, ~owners)
  await summarise(~client, ~counts)
}

// ── Follow-up run ───────────────────────────────────────────────────────────

// The day a follow-up runs as. `SEED_RUN_DATE` (YYYY-MM-DD) changes the ids and
// the random choices, never the time the shop records for an event, which is
// always now.
let followUpToday = (): float =>
  switch Seed.Prompt.envValue("SEED_RUN_DATE") {
  | None => Date.now()
  | Some(raw) =>
    let t = Date.fromString(`${raw}T00:00:00Z`)->Date.getTime
    Float.isNaN(t)
      ? throw(Seed.Failed(`SEED_RUN_DATE="${raw}" is not a date — expected YYYY-MM-DD`))
      : t
  }

// Refused before anything is sent: an empty shop has nothing to follow up on.
let followUpPreflight = async (connection: Seed.connection) => {
  let snapshot = await ShopSnapshot.read(connection.client)
  if snapshot.products->Array.length == 0 {
    throw(
      Seed.Failed(
        `the shop is empty — a follow-up adds a day of activity to a shop that a first run ` ++ `filled. Seed "full" or "sample" first.`,
      ),
    )
  }
}

// Waits until a view holds at least `expected` rows. Views catch up with the
// commands asynchronously, so a single read right after sending can come up short.
let expectGrowth = async (
  client: Seed.Client.t,
  ~field: string,
  ~args: string="",
  ~before: int,
  ~added: int,
) => {
  let expected = before + added
  let _ = await client->Seed.Client.queryAllNodesUntil(
    ~field,
    ~selection="id",
    ~args,
    ~satisfied=nodes => nodes->Array.length >= expected,
    ~onTimeout=nodes =>
      `follow-up: ${field} holds ${nodes
        ->Array.length
        ->Int.toString} rows, expected ${expected->Int.toString} (${before->Int.toString} before, ${added->Int.toString} added)`,
  )
  Seed.Runner.report(`${field}: ${before->Int.toString} → ${expected->Int.toString} ✓`)
}

let runFollowUp = async (connection: Seed.connection) => {
  let client = connection.client
  let owners = resolveDemoOwners(connection)
  let today = followUpToday()
  let before = await ShopSnapshot.read(client)
  let f = DemoFollowUp.plan(
    before,
    ~today,
    ~demoCustomerIds=owners->DemoData.all->Array.map(o => o.id),
  )
  Seed.Runner.heading(`Follow-up for ${f.runDate}, run ${f.run->Int.toString}:`)

  let newProducts = switch (connection.uploadsSkipped, f.newProducts) {
  | (_, []) | (true, _) => f.newProducts
  | (false, products) => await uploadProductImages(products, ~client, ~store=productImageStore)
  }
  await seedProducts(newProducts, ~client)
  await seedRepricing(~client, ~repriced=f.repriced)
  await seedRedescriptions(~client, ~redescribed=f.redescribed)
  await seedCustomers(f.newCustomers, ~client)
  await seedAddressMoves(~client, ~moved=f.moved)
  await seedOrders(f.orders, ~client)
  await seedShipments(~client, ~orderIds=f.shipping)
  await seedCancellations(~client, ~orderIds=f.cancelled)
  await seedDeactivations(~client, ~customerIds=f.deactivated)
  await seedProductRetirements(
    ~client,
    ~archived=f.archived,
    ~discontinued=f.discontinued,
    ~expectedRetired=before.products->Array.filter(p => !p.listed)->Array.length +
    f.archived->Array.length +
    f.discontinued->Array.length,
  )

  Seed.Runner.heading("Growth:")
  let retired = "includeRetired: true"
  await expectGrowth(
    client,
    ~field="Catalog_Products",
    ~args=retired,
    ~before=before.products->Array.length,
    ~added=newProducts->Array.length,
  )
  await expectGrowth(
    client,
    ~field="Ordering_Customers",
    ~args=retired,
    ~before=before.customers->Array.length,
    ~added=f.newCustomers->Array.length,
  )
  await expectGrowth(
    client,
    ~field="Ordering_Orders",
    ~before=before.orders->Array.length,
    ~added=f.orders->Array.length,
  )
  await verifyOwnerScopedReads(connection, ~owners)
  let counts = await Seed.Runner.verifyViews(client, ~views)
  await summarise(~client, ~counts)
}

// Two first runs, so `Seed.Runner.seed` presents a selection: the full demo, and a
// compact sample for a quick end-to-end check. Both walk identical phases. `next`
// is the follow-up, for a later day.
let dataSets: array<Seed.dataSet> = [
  {
    name: "full",
    label: `full — ${DemoData.productCount->Int.toString} products, ${DemoData.customerCount->Int.toString} customers, ${DemoData.orderCount->Int.toString} orders`,
    seed: connection =>
      run(
        connection,
        ~productCount=DemoData.productCount,
        ~customerCount=DemoData.customerCount,
        ~orderCount=DemoData.orderCount,
      ),
    probeViews,
  },
  {
    name: "sample",
    label: "sample — 16 products, 8 customers, 40 orders",
    seed: connection => run(connection, ~productCount=16, ~customerCount=8, ~orderCount=40),
    probeViews,
  },
  {
    name: "next",
    label: "next — add a day of activity to a seeded shop",
    seed: runFollowUp,
    preflight: followUpPreflight,
    // Each run numbers its ids past the ones the shop holds, and waits for its
    // rows to reach the views before it ends, so the next run reads them.
    repeatable: true,
  },
  // Not a data set in the "fills a store" sense, and offered here anyway: this
  // is the menu an operator already reaches for, and a check nobody can find is
  // a check nobody runs. It asserts rather than seeds, and says so in its label.
  AuthzProbe.dataSet,
]
