// The storefront's surface: what a customer of this shop can see and do.
//
// Platform-independent on purpose. This answers "what does the storefront
// offer?", which is a fact about the app and is the same whether the shop runs
// on the in-memory platform or on AWS. Where and whether to HOST a shell is the
// platform-specific half, so each platform root passes this record in its own
// `hostUiBundle` rather than restating its contents.
//
// Curation, not authorization. Leaving a component out of this list keeps it out
// of the shell's surface; it does not make it any less callable. The server
// decides what a caller may do, per query and per mutation, and it decides the
// same thing whether or not a component is named here.
//
// Catalog management, the demand view and the customer list are operator
// surfaces and simply do not appear below, so a shell reading this cannot render
// them. `AvailableProducts` is likewise absent yet still reaches the shell:
// `PlaceOrder` @refs it, so it rides along as a reference target for the product
// picker while staying out of the menu.
//
// `derived: []` answers the other half of the same question. A shell also builds
// pages ACROSS a plugin's views — a dashboard, a lifecycle diagram, a calendar —
// and those are operator surfaces too: a customer reading their own orders has
// no use for a state machine of every order status, and every one of them lands
// in a menu group named after the plugin, which is how a shop ends up offering
// "Ordering" beside "Shop". The storefront takes none of them; the roles that
// work those boards take the ones their job needs, below.
let manifest: ReventlessInfra.Platform.bakedManifest = {
  components: [
    {plugin: "Catalog", views: ["Products", "Categories"], commands: [], derived: []},
    // Both notification views are storefront surfaces, not operator ones: each
    // row is the caller's own — the kind × channel matrix they manage, and the
    // record of what was sent to them — and `Subscribe` / `Unsubscribe` are
    // commands a person aims at themselves.
    // `ShipOrder` and `ReopenOrder` are here for the EDGE each declares, not for
    // the button. A shopper runs neither — one is authorized to Admin and
    // Fulfilment, the other is `@noApi` — and the access filter drops what they
    // may not run before any of it reaches a menu. What survives is the
    // transitions, which is what a customer's order page is drawn from: the path
    // an order travels is `Placed → Shipped`, and a manifest carrying only the
    // commands a shopper may click hands the tracker one edge, `Placed →
    // Cancelled`, and lets it read as the journey. Curating a surface must not
    // curate the domain it is a picture of.
    {
      plugin: "Ordering",
      views: ["Orders", "NotificationSubscriptions", "NotificationDeliveries", "Notices"],
      commands: [
        "PlaceOrder",
        "CancelOrder",
        "ShipOrder",
        "ReopenOrder",
        "Subscribe",
        "Unsubscribe",
        "MarkNotificationRead",
      ],
      derived: [],
    },
  ],
  // One surface per role the shop has, beside the storefront every other caller
  // gets. Fulfilment is the reason this exists: it works a board of orders that
  // belong to customers, so it needs surfaces the storefront does not offer —
  // and it needs them from a file of its own, because a role elevated by
  // anything other than `Admin` has no admin API it may open.
  journeys: [
    {
      group: "Merchandiser",
      components: [
        {
          plugin: "Catalog",
          views: ["Products", "Categories", "ProductDemand"],
          commands: [
            "AddProduct",
            "ChangeProductPrice",
            "AddCategory",
            "RenameCategory",
            "SetCategoryImage",
          ],
          // A catalog has no lifecycle and no dated view, so nothing here is
          // generated today. Said anyway, because the alternative is that the
          // first `@metric` a product gains hands this role a dashboard nobody
          // asked for — an include-list that only lists what already exists is
          // an include-list in name.
          derived: [],
        },
      ],
    },
    {
      group: "Fulfilment",
      components: [
        // The notification views are here for the half of the job that is not
        // the board: a customer who says they heard nothing is answered by
        // reading what was sent to them and what they had asked for, and put
        // right with the same `Subscribe` / `Unsubscribe` the storefront offers.
        // The commands are the same ones and the difference is the caller —
        // elevation exempts this role from the `@owner` stamp, so its
        // `recipientId` is honored rather than overwritten. That is what makes
        // acting on somebody's behalf possible here and impossible from the
        // storefront, without a second pair of commands to keep in step.
        {
          plugin: "Ordering",
          views: ["Orders", "NotificationSubscriptions", "NotificationDeliveries"],
          // `ReopenOrder` for the diagram below rather than for the board: it is
          // the way back out of `Cancelled` and `@noApi`, so it is drawn as a
          // trigger and clicked by nobody. Leaving it out is what makes a
          // lifecycle picture end at a state the platform moves rows out of.
          commands: ["ShipOrder", "CancelOrder", "ReopenOrder", "Subscribe", "Unsubscribe"],
          // The board this role works: `Orders` carries a status and the
          // commands that move it, so the lifecycle diagram is a picture of the
          // job, and its delivery windows make a calendar of the same rows.
          // Both are what the storefront declines, which is the point of the
          // list being per-journey rather than per-deployment. `derived` is
          // per-plugin, so the diagram now covers `NotificationDeliveries`
          // outcomes too — the same picture for the same reason.
          derived: ["lifecycles", "canvas"],
        },
      ],
    },
  ],
}

/**
How the storefront reads: nav labels and grouping, and the action that turns a
product card into a started order.

Beside the manifest for the reason the manifest is here — the shop's own
surface, stated once for every root that serves it. Presentation rather than
curation this time, and neither is a boundary: what a caller may see and do is
the server's answer, given per query and per mutation.

A path rather than a record because `uiHintsFile` takes one on both platforms —
the AWS deploy uploads the file's bytes and the local platform writes them into
the served bundle, so a deployment's hints reach the shell as the file it
fetches either way. Resolved from this module rather than from each root's
working directory, which differs per platform and would make the same
declaration two different files.
*/
let uiHintsFile = NodePath.resolve([NodeImportMeta.dirname, "../ui-hints.json"])

/**
The shop's own drawing, for the regions a hint can only point at.

Beside the hints for the same reason, and resolved the same way — but it answers
a different kind of question. A hint says *which* rendering a view gets; this
says what one region of that rendering looks like. A tile with the name over the
picture cannot be stated as a hint, and writing a whole view mode to get one
means owning paging, the window sentence, the action offers and the drill target
along with it.

The two files work together: the module registers what a region draws, and
`ui-hints.json` deciding a view opens as a gallery is what puts that region on
the screen.

**The bundle, not the source.** The browser imports this file straight from the
served origin, so what is declared has to be what a browser can run.
`StorefrontSlots.res` is ReScript and compiles to imports a browser cannot
follow, so `scripts/bundle-slot-modules.mjs` resolves them into one file and that
file is named here. `pnpm run check:slots` fails the build if a bare specifier
ever survives into it — including `react`, which would mean a second copy of it
in the page.
*/
let uiSlotsFile = NodePath.resolve([NodeImportMeta.dirname, "../dist/storefront-slots.js"])

/**
Groups whose members read across every customer.

Here for the same reason the manifest is: it is a fact about this shop, not about
the platform hosting it, and every root that serves the shop has to agree on it.
An operator who is elevated on one deployment and scoped on another is a bug
nobody can reproduce.

Unlike the manifest above, this one is **not** curation — it decides what the
server does. A group named here reads every customer's orders. Leaving it empty
would scope administrators too, which is the safe direction and also means the
back-office order board shows an operator nothing.

`Merchandiser` is deliberately absent and always will be: maintaining the catalog
means editing products, which record no owner and so cannot be scoped away from
anybody. Elevating a role that does not need it buys nothing and widens what a
stolen session reaches.

`Fulfilment` is here for the reason `Merchandiser` is not: shipping an order
means working a board of orders that belong to customers, so the role reads
across owners as its ordinary job rather than as an administrative exception.

It was held back for a while, and what held it back is worth keeping in view
because it was never about ownership. Being elevated used to decide *where the
shell looks for its surfaces* as well — any elevated caller was sent to the admin
API, which is gated on the group `Admin` specifically, so a role elevated by any
other name was routed to a door it could not open. The two questions now come
apart: the shell reads the admin gate from the group the server actually
enforces, and a role with a journey discovers from that journey's own file. So
naming a second group here answers only the question this list asks.

Stated as roles, the ordering plugin's own, for a root to pass to
`OwnerScope.setElevatedRoles`.
*/
let elevatedRoles: array<Reventless.Role.name> =
  [OrderingPlugin.Roles.Admin, Fulfilment]->Array.map(role =>
    Reventless.Role.make((role :> string))
  )

/** The same list as the groups that stand for those roles where a deployment
    renames none — for a root that states its elevated list as groups. */
let elevatedGroups: array<string> =
  elevatedRoles->Array.map(role => (role :> string))
