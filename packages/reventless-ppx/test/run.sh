#!/usr/bin/env bash
# Integration tests for reventless-ppx.
# Creates mini ReScript packages, compiles them through the PPX,
# and verifies the generated JS output matches expectations.
#
# Usage: ./test/run.sh
# Requires: node, npx (rescript and sury must be available)

set -euo pipefail
cd "$(dirname "$0")/.."

PASS=0
FAIL=0
PPX_DIR="$(pwd)"
# Binary the fixtures compile through. Defaults to the launcher (which resolves
# the installed per-platform package or a local build). Override with
# REVENTLESS_PPX_BIN to pin a specific binary — publish-ppx.yml's drift guard sets
# it to the just-published binary to prove it produces the same output as source.
PPX_BIN="${REVENTLESS_PPX_BIN:-$PPX_DIR/bin}"
REPO_ROOT="$(cd ../.. && pwd)"

pass() { echo "  ✓ $1"; PASS=$((PASS + 1)); }
fail() { echo "  ✗ $1: $2"; FAIL=$((FAIL + 1)); }

# ─── node_modules for the temp packages (linker-agnostic) ───────────
#
# The temp ReScript packages resolve their dependencies through a node_modules that we link
# into each one. The healthy layout is pnpm's *hoisted* linker (.npmrc → node-linker=hoisted),
# where every dep — including `sury` — sits in $REPO_ROOT/node_modules, so a single symlink to
# it is enough. But when `pnpm install` runs without NPM_TOKEN (e.g. a fork PR, where the
# project .npmrc that references ${NPM_TOKEN} is discarded), pnpm falls back to the *isolated*
# linker and `sury` is NOT hoisted to the root — rescript's upward traversal then fails with
# "did not find 'sury'". To stay correct under either linker we detect that case and build a
# real node_modules that mirrors the root and adds the un-hoisted deps individually.

# Deps the fixtures declare (or reach via ppx-flags like "sury-ppx/bin"). Extra entries are
# harmless: a temp package only builds what its own rescript.json lists.
REQUIRED_DEPS=(sury sury-ppx @reventlessdev/reventless-spec @reventlessdev/reventless-infra)

# Print a package's directory, resolved under either linker. Workspace @reventlessdev/* live at
# known repo paths; external deps go through node's resolver, anchored at dirs that can see them
# (the root and the workspace packages that depend on sury).
resolve_dep_dir() {
  local dep="$1"
  case "$dep" in
    @reventlessdev/*)
      local short="${dep#@reventlessdev/}"
      for cand in "$REPO_ROOT/reventless/$short" "$REPO_ROOT/packages/$short"; do
        [ -f "$cand/package.json" ] && { echo "$cand"; return 0; }
      done
      ;;
  esac
  node -e 'try { console.log(require("path").dirname(require.resolve(process.argv[1] + "/package.json", { paths: process.argv.slice(2) }))); } catch { process.exit(1); }' \
    "$dep" "$REPO_ROOT" "$REPO_ROOT/reventless/spec" "$REPO_ROOT/reventless/infra" "$PPX_DIR"
}

# Give $1/node_modules a layout where every REQUIRED_DEP resolves.
link_node_modules() {
  local target="$1" nm="$1/node_modules"
  # Fast path (unchanged): hoisted root already contains sury → one symlink covers everything.
  if [ -e "$REPO_ROOT/node_modules/sury" ]; then
    ln -s "$REPO_ROOT/node_modules" "$nm"
    return
  fi
  # Fallback (isolated linker): mirror the root node_modules so rescript + @rescript/* + the
  # workspace packages still resolve, then symlink the deps the root is missing (sury, …).
  echo "  (note: 'sury' not hoisted in \$REPO_ROOT/node_modules — linking deps individually)"
  mkdir -p "$nm"
  for entry in "$REPO_ROOT"/node_modules/*; do
    local base; base="$(basename "$entry")"
    if [[ "$base" == @* ]]; then
      mkdir -p "$nm/$base"
      for scoped in "$entry"/*; do
        [ -e "$scoped" ] && ln -sfn "$scoped" "$nm/$base/$(basename "$scoped")"
      done
    else
      ln -sfn "$entry" "$nm/$base"
    fi
  done
  for dep in "${REQUIRED_DEPS[@]}"; do
    [ -e "$nm/$dep" ] && continue
    local dir; dir="$(resolve_dep_dir "$dep")" || { echo "  ✗ could not resolve dependency '$dep'"; exit 1; }
    [[ "$dep" == @*/* ]] && mkdir -p "$nm/${dep%/*}"
    ln -sfn "$dir" "$nm/$dep"
  done
}

assert_js_contains() {
  local file="$1" pattern="$2" label="$3"
  if grep -q "$pattern" "$file" 2>/dev/null; then
    pass "$label"
  else
    fail "$label" "expected '$pattern' in $(basename "$file")"
  fi
}

assert_js_not_contains() {
  local file="$1" pattern="$2" label="$3"
  if grep -q "$pattern" "$file" 2>/dev/null; then
    fail "$label" "unexpected '$pattern' in $(basename "$file")"
  else
    pass "$label"
  fi
}

# ─── Setup temp workspace ───────────────────────────────────────────

TMPDIR=$(mktemp -d)
trap "rm -rf $TMPDIR" EXIT

# ─── Fixture: plugin package (has reventless-spec dependency) ───────

PLUGIN="$TMPDIR/plugin"
mkdir -p "$PLUGIN/src/Aggregate" "$PLUGIN/src/ReadModel"

cat > "$PLUGIN/package.json" <<'EOF'
{ "name": "@test/my-plugin" }
EOF

cat > "$PLUGIN/rescript.json" <<EOF
{
  "name": "@test/my-plugin",
  "namespace": "TestPlugin",
  "ppx-flags": ["$PPX_BIN", "sury-ppx/bin"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": [
    "sury",
    "@reventlessdev/reventless-spec",
    "@reventlessdev/reventless-infra"
  ]
}
EOF

link_node_modules "$PLUGIN"

# Spec file — no @schema needed, just test PPX injections
cat > "$PLUGIN/src/Aggregate/Product.res" <<'EOF'
@@reventless.spec

type command = Create
type event = Created
type error = unit
EOF

# Decision file
cat > "$PLUGIN/src/Aggregate/ProductDecision.res" <<'EOF'
@@reventless.decision

type state = bool
let initialState = false
let evolve = (_s, _e: event) => true
let decide = (_s, _c: command) => Ok([Created])
EOF

# Snapshot-enabled decision — @@reventless.snapshots(N) injects
# Some({interval: N, stateSchema}); needs @schema type state for sury.
cat > "$PLUGIN/src/Aggregate/Snapped.res" <<'EOF'
@@reventless.spec

type command = Create
type event = Created
type error = unit
EOF

cat > "$PLUGIN/src/Aggregate/SnappedDecision.res" <<'EOF'
@@reventless.decision
@@reventless.snapshots(25)

@schema
type state = {count: int}
let initialState = {count: 0}
let evolve = (s, _e: event) => {count: s.count + 1}
let decide = (_s, _c: command) => Ok([Created])
EOF

# ReadModel — strips "ReadModel" suffix, auto-injects ReadModel defaults
cat > "$PLUGIN/src/ReadModel/ProductsReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { productName: string }
EOF

# @owner on a read-model state — the explicitly-`option`-typed form, which needs
# a whole-field schema (Owner.optionString) because @s.matches on an
# `option<X>` field replaces the wrapper too. Outside a slice folder, so nothing
# else claims the field and the bare constructor is what should land.
cat > "$PLUGIN/src/ReadModel/OwnedRowsReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id rowId: string, @owner customerId: option<string> }
EOF

# The index @owner derives. Four shapes, because each answers a different
# question about which read the list door ends up making:
#   OwnedRows…      → no @subId, so `id` is the sort key (a total order)
#   OwnedVersioned… → the record's own @subId orders the caller's rows
#   OwnedSmall…     → @owner({index: false}) declines it
#   OwnedIndexed…   → the author's own @index on the field wins; one config, not two
cat > "$PLUGIN/src/ReadModel/OwnedVersionedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { @owner tenantId: string, @subId version: string, data: string }
EOF

cat > "$PLUGIN/src/ReadModel/OwnedSmallReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, @owner({index: false}) customerId: string }
EOF

cat > "$PLUGIN/src/ReadModel/OwnedIndexedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, @index @owner customerId: string, name: string }
EOF

# Authorization injection — per-constructor @authorize plus file-level default.
# The roles are the plugin's own `Roles.t`, found by ordinary scoping.
cat > "$PLUGIN/src/Roles.res" <<'EOF'
type t =
  | Admin
  | Catalog
EOF

cat > "$PLUGIN/src/Aggregate/Category.res" <<'EOF'
@@reventless.spec
@@reventless.authorize(AllowRoles([Catalog]))

@schema
type command =
  | Add({name: string})
  | Rename({name: string})
  | @authorize(AllowRoles([Admin])) Archive
  | @as("Purge") @authorize(AllowRoles([Admin, Catalog])) Remove

@schema
type event =
  | Added({name: string})
  | Renamed({name: string})
  | Archived

@schema
type error = unit
EOF

# Explicit name
cat > "$PLUGIN/src/Aggregate/Order.res" <<'EOF'
@@reventless.spec("CustomOrder")

type command = Place
type event = Placed
type error = unit
EOF

# @offload shorthand — rewrites the field type X -> Reventless.Offload.payload<X>
# and emits the matching untagged codec, deriving the inner schema by sury
# convention (blob -> blobSchema). Optional field -> optionSchema; non-optional ->
# forStore. Resolves Reventless.Offload because reventless-spec's namespace IS
# Reventless (same mechanism as @storageRef's Reventless.StorageRef).
cat > "$PLUGIN/src/OffloadHost.res" <<'EOF'
@@reventless.spec

@schema
type blob = { data: string, size: int }

@schema
type command = Store({ @offload({store: "blobs", threshold: 4096}) payload: option<blob> })

@schema
type event = Stored({ @offload("blobs") raw: blob })

@schema
type error = unit
EOF

# Uploadable semantic types — the store is the field's name pluralised, so the
# type takes no store argument. The explicit `@storageRef` on a typed field is
# the documented override and must keep the type's semantic rather than
# downgrading the field to a bare storage ref.
cat > "$PLUGIN/src/UploadHost.res" <<'EOF'
@@reventless.spec

@schema
type command =
  | Upload({
      productImage: Reventless.UploadableImage.t,
      categoryImage?: Reventless.UploadableImage.t,
      datasheets: array<Reventless.UploadableFile.t>,
      @storageRef("branding.logos") logo: Reventless.UploadableImage.t,
      @plural("addresses") address: Reventless.UploadableFile.t,
      plain: string,
    })

@schema
type event = Uploaded({productImage: Reventless.UploadableImage.t})

@schema
type error = unit
EOF

# Note: `@reventless.projections` was retired — projection mappings now live
# in slice-local `<Plural>_Projections.res` files with `@@reventless.mappings`
# (covered by the multi-source ReadModel fixture below).

# ─── Fixture: spec package (no reventless-spec, namespace ends in Spec) ──

SPEC="$TMPDIR/spec"
mkdir -p "$SPEC/src"

cat > "$SPEC/package.json" <<'EOF'
{ "name": "@test/my-spec" }
EOF

cat > "$SPEC/rescript.json" <<EOF
{
  "name": "@test/my-spec",
  "namespace": "CatalogSpec",
  "ppx-flags": ["$PPX_BIN"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": []
}
EOF

link_node_modules "$SPEC"

# EP spec — derives "Catalog.Products" from CatalogSpec namespace
cat > "$SPEC/src/ProductsExtensionPoint.res" <<'EOF'
@@reventless.spec

type command = unit
type event = ProductAdded
type directive = unit
EOF

# ─── Fixture: spec package that depends on reventless-spec ────────────
# It declares an identity for its plugin's consumers, and must not grow a
# `module Id` in its extension-point contracts for having the dependency.

IDSPEC="$TMPDIR/idspec"
mkdir -p "$IDSPEC/src"

cat > "$IDSPEC/package.json" <<'EOF'
{ "name": "@test/id-spec" }
EOF

cat > "$IDSPEC/rescript.json" <<EOF
{
  "name": "@test/id-spec",
  "namespace": "ShopSpec",
  "ppx-flags": ["$PPX_BIN", "sury-ppx/bin"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": ["sury", "@reventlessdev/reventless-spec"]
}
EOF

link_node_modules "$IDSPEC"

cat > "$IDSPEC/src/ProductId.res" <<'EOF'
include Reventless.Id.Make({
  let key = "productId"
})
EOF

cat > "$IDSPEC/src/Products_ExtensionPoint.res" <<'EOF'
@@reventless.spec

@schema type command = unit
@schema type event = ProductAdded({productId: ProductId.t, name: string})
@schema type directive = unit
EOF

# ─── Build PPX ──────────────────────────────────────────────────────

# ─── Fixture: DCB package (tests @@reventless.dcbTags) ──────────────

DCB="$TMPDIR/dcb"
mkdir -p "$DCB/src"

cat > "$DCB/package.json" <<'EOF'
{ "name": "@test/my-dcb" }
EOF

cat > "$DCB/rescript.json" <<EOF
{
  "name": "@test/my-dcb",
  "namespace": "TestDcb",
  "ppx-flags": ["$PPX_BIN", "sury-ppx/bin"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": ["sury", "@reventlessdev/reventless-spec", "@reventlessdev/reventless-infra"]
}
EOF

link_node_modules "$DCB"

# DCB StateChangeSlice — *Id fields should get auto-annotated (explicit @@reventless.dcbTags)
cat > "$DCB/src/AddItem.res" <<'EOF'
@@reventless.spec
@@reventless.dcbTags

@schema
type command = AddItem({itemId: string, name: string, count: int, tagIds: array<string>})

@schema
type event = ItemAdded({itemId: string, name: string, count: int, tagIds: array<string>})

@schema
type error = AlreadyExists
EOF

# Identities: one type per entity, marked with the key the runtime tags by.
cat > "$DCB/src/CustomerId.res" <<'EOF'
include Reventless.Id.Make({
  let key = "customerId"
})
EOF
cat > "$DCB/src/ProductId.res" <<'EOF'
include Reventless.Id.Make({
  let key = "productId"
})
EOF

# Every DCB marker on identity-typed fields. `buyer` is not named `*Id`: the type
# is what makes it a tag, and without the ppx accepting it the field would lose
# its tag with no error.
cat > "$DCB/src/RegisterBuyer.res" <<'EOF'
@@reventless.spec
@@reventless.dcbTags

@schema
type command = RegisterBuyer({@partitionTag buyer: CustomerId.t, name: string})

@schema
type event =
  BuyerRegistered({
    @partitionTag buyer: CustomerId.t,
    @dcbTag("sellerId") seller: CustomerId.t,
    @crossPartition watchers: array<CustomerId.t>,
    wishlist: array<ProductId.t>,
    @ref("Products") favourite: ProductId.t,
    @dcbTag("giftSku") @ref("Products") gift: ProductId.t,
    previous: option<CustomerId.t>,
  })

@schema
type error = AlreadyRegistered
EOF

# A view that declares its identity: the one state field of that type becomes its
# @id. With two such fields it is ambiguous and nothing is inferred.
mkdir -p "$DCB/src/StateView"
cat > "$DCB/src/StateView/BuyerBoard.res" <<'EOF'
@@reventless.spec

module Id = CustomerId

@schema
type state = {buyer: CustomerId.t, favourite: ProductId.t, name: string}

@schema
type consumedEvent = Seen({buyer: CustomerId.t, favourite: ProductId.t, name: string})

let project = event => switch event {
  | Seen({buyer, favourite, name}) => [Set(buyer, {buyer, favourite, name})]
}
EOF
cat > "$DCB/src/StateView/PairBoard.res" <<'EOF'
@@reventless.spec

module Id = CustomerId

@schema
type state = {buyer: CustomerId.t, seller: CustomerId.t}

@schema
type consumedEvent = Paired({buyer: CustomerId.t, seller: CustomerId.t})

let project = event => switch event {
  | Paired({buyer, seller}) => [Set(buyer, {buyer, seller})]
}
EOF

# @id and @owner on identity-typed state fields.
mkdir -p "$DCB/src/ReadModel"
cat > "$DCB/src/ReadModel/Buyers.res" <<'EOF'
@@reventless.spec

@schema
type state = {@id buyer: CustomerId.t, @owner owner: CustomerId.t, name: string}
EOF

# DCB Delegate module — @@reventless.spec auto-detects module Delegate, no @reventless.delegate needed
cat > "$DCB/src/ItemMapping.res" <<'EOF'
@@reventless.spec

module Delegate = {
  let name = "ItemCatalog"
  @schema
  type event =
    | ItemAdded({itemId: string, name: string})
    | ItemRemoved({itemId: string})
}

let mapOutgoingEvent = None
EOF

# ExtensionPointMapping — open ReventlessInfra.ExtensionPointMapping auto-injected by filename
cat > "$DCB/src/ItemExtensionPointMapping.res" <<'EOF'
@@reventless.spec

module ExtensionPoint = {
  let name = "Test.Items"
  let moduleUrl = "test"
  @schema
  type command =
    | PublishItem({itemId: string})
    | WithdrawItem({itemId: string})
    | AuditItem({itemId: string})
  @schema
  type event =
    | ItemPublished({itemId: string})
    | ItemWithdrawn({itemId: string})
    | ItemReplenished({itemId: string})
  @schema type directive = unit
}

module Delegate = {
  let name = "ItemCatalog"
  @schema
  type command =
    | AddItem({itemId: string})
    | ArchiveItem({itemId: string})
  @schema
  type event =
    | ItemAdded({itemId: string, name: string})
    | ItemArchived({itemId: string})
    | ItemDiscontinued({itemId: string})
    | ItemRenamed({itemId: string, name: string})
    | ItemsBatched({itemIds: array<string>})
    | ItemRestocked({itemId: string, count: int})
}

let mapIncomingCommand = (_id, command: ExtensionPoint.command, _meta) =>
  switch command {
  | PublishItem({itemId}) => [PublishCommand(itemId, Delegate.AddItem({itemId: itemId}))]
  | WithdrawItem({itemId}) => [PublishCommand(itemId, Delegate.ArchiveItem({itemId: itemId}))]
  // Arrives, routes nothing — no row, and the port's own check calls it out.
  | AuditItem(_) => []
  }

let mapOutgoingEvent = Some((_id, event, _meta, _queryEngine) =>
  switch event {
  | Delegate.ItemAdded({itemId, name: _}) => [
      PublishEvent(itemId, ExtensionPoint.ItemPublished({itemId: itemId})),
    ]
  // Two internal events, one published fact.
  | Delegate.ItemArchived({itemId}) => [
      PublishEvent(itemId, ExtensionPoint.ItemWithdrawn({itemId: itemId})),
    ]
  | Delegate.ItemDiscontinued({itemId}) => [
      PublishEvent(itemId, ExtensionPoint.ItemWithdrawn({itemId: itemId})),
    ]
  // Fans out through a lambda, and stops at the port.
  | Delegate.ItemsBatched({itemIds}) =>
    itemIds->Array.map(id => PublishEvent(id, ExtensionPoint.ItemPublished({itemId: id})))
  // Builds part of its result under a name and merges it in.
  | Delegate.ItemRestocked({itemId, count}) =>
    let alsoPublish = if count > 0 {
      [PublishEvent(itemId, ExtensionPoint.ItemReplenished({itemId: itemId}))]
    } else {
      []
    }
    Array.concat(
      [PublishEvent(itemId, ExtensionPoint.ItemPublished({itemId: itemId}))],
      alsoPublish,
    )
  | Delegate.ItemRenamed(_) => []
  }
)
EOF

# An aliased delegate compiles to an empty export; the URL is how it is found.
cat > "$DCB/src/AliasedExtensionPointMapping.res" <<'EOF'
@@reventless.spec

module Delegate = ItemMapping.Delegate

let mapOutgoingEvent = None
EOF

# A hand-written delegateModuleUrl is left as it is.
cat > "$DCB/src/OwnUrlExtensionPointMapping.res" <<'EOF'
@@reventless.spec

module Delegate = ItemMapping.Delegate

let delegateModuleUrl = "hand-written"

let mapOutgoingEvent = None
EOF

# File in a StateChange/ folder — dcbTags auto-applied;
# *Id: array<string> and *Ids: array<string> also annotated on inner element
mkdir -p "$DCB/src/StateChange"
cat > "$DCB/src/StateChange/TransferItems.res" <<'EOF'
@@reventless.spec

@schema
type command = Transfer({fromId: string, toId: string,
  productId: array<string>, itemIds: array<string>})

@schema
type event = Transferred({fromId: string, toId: string,
  productId: array<string>, itemIds: array<string>})

@schema
type error = NotFound
EOF

# A rename that pins the stored names, beside the same event under its old names:
# the passes read the stored name, so both give the same schema.
cat > "$DCB/src/StateChange/ListUnpinned.res" <<'EOF'
@@reventless.spec

@schema
type event = ProductAdded({productId: string, tagIds: array<string>, ownerId: string,
  @pii({subject: "ownerId"}) name: string})

@schema
type command = Add({productId: string})

@schema
type error = NotFound
EOF

cat > "$DCB/src/StateChange/ListPinned.res" <<'EOF'
@@reventless.spec

@schema
type event = | @as("ProductAdded") ItemListed({@as("productId") item: string,
  @as("tagIds") labels: array<string>, @as("ownerId") owner: string,
  @as("name") @pii({subject: "owner"}) title: string})

@schema
type command = Add({@as("productId") item: string})

@schema
type error = NotFound
EOF

# @partitionTag + @noTag + @dcbTag: in a slice folder (dcbTags auto-enabled)
cat > "$DCB/src/StateChange/RecordDemand.res" <<'EOF'
@@reventless.spec

@schema
type event =
  | DemandRecorded({
      @partitionTag productId: string,
      @noDcbTag orderId: string,
    })

@schema
type command = Record({
  @partitionTag productId: string,
  orderId: string,
})

@schema
type error = unit
EOF

# @partitionTag / @crossPartition beside @ref: the marker wraps the reference
# rather than replacing it, on identities, strings and arrays of either, in
# either attribute order.
cat > "$DCB/src/StateChange/RecordReferencedDemand.res" <<'EOF'
@@reventless.spec

@schema
type command = RecordReferenced({@partitionTag productId: ProductId.t, orderId: string})

@schema
type event =
  | ByIdentity({@partitionTag @ref("Products") productId: ProductId.t})
  | ByIdentityRefFirst({@ref("Products") @partitionTag productId: ProductId.t})
  | ByString({@partitionTag @ref("Shelves") shelfId: string})
  | CrossByIdentity({@crossPartition @ref("Buyers") buyer: CustomerId.t})
  | CrossByString({@crossPartition @ref("Courses") courseId: string})
  | CrossByIdentities({@crossPartition @ref("Buyers") watchers: array<CustomerId.t>})
  | CrossByStrings({@crossPartition @ref("Courses") courseIds: array<string>})

@schema
type error = unit
EOF

# @crossPartition: marks a tag as a cross-partition (secondary-tag) read, in a
# slice folder (dcbTags auto-enabled). courseId is the partition; studentId is
# cross-partition.
cat > "$DCB/src/StateChange/SubscribeStudent.res" <<'EOF'
@@reventless.spec

@schema
type command = Subscribe({
  @partitionTag courseId: string,
  @crossPartition studentId: string,
})

@schema
type event =
  | StudentSubscribed({
      @partitionTag courseId: string,
      @crossPartition studentId: string,
    })

@schema
type error = unit
EOF

# @readWhole: a consumed case read whole, beside what the command's tags read.
# Named on the wire, so @as wins over the constructor.
cat > "$DCB/src/StateChange/QuoteOrder.res" <<'EOF'
@@reventless.spec

@schema
type command = QuoteOrder({orderId: string})

@schema
type consumedEvent =
  | OrderOpened({orderId: string})
  | @readWhole DeliveryFeeSet({deliveryOption: string, fee: float})
  | @readWhole @as("TaxRateSet") TaxRateChanged({rate: float})

@schema
type event = OrderQuoted({orderId: string})

@schema
type error = unit
EOF

# Slice file whose name ends in a top-level-only suffix (Plugin)
# Entity name must retain the suffix
cat > "$DCB/src/StateChange/SyncPlugin.res" <<'EOF'
@@reventless.spec

@schema
type command = Sync
@schema
type event = Synced
@schema
type error = unit
EOF

# @noDcbTag: suppresses auto-tagging on *Id field that is not a DCB key
cat > "$DCB/src/StateChange/OrderPlacement.res" <<'EOF'
@@reventless.spec

@schema
type command = PlaceOrder({orderId: string, @noDcbTag customerId: string})
@schema
type event = OrderPlaced({@partitionTag orderId: string, customerId: string})
@schema
type error = unit
EOF

# @ref: cross-entity reference annotation in a slice folder (dcbTags auto-on).
# - scalar @ref keeps DCB-tag semantics with the field name as the tag key
# - plural *Ids array @ref must singularise the tag key (productIds → productId)
#   so it shares a key with singular-named producers (Reference.to_ ~key)
# - @ref + @noDcbTag drops the DCB tag (toWithoutDcbTag), so no key is emitted
# - @ref + @dcbTag("k") keeps the explicit key, on a scalar and on an array
cat > "$DCB/src/StateChange/OrderPicker.res" <<'EOF'
@@reventless.spec

@schema
type command = Pick({
  @partitionTag orderId: string,
  @ref("Customer") customerId: string,
  @ref("AvailableProducts") productIds: array<string>,
  @ref("Warehouse") @noDcbTag warehouseIds: array<string>,
  @dcbTag("shopper") @ref("Customer") buyer: string,
  @dcbTag("sku") @ref("AvailableProducts") skus: array<string>,
})

@schema
type event = Picked({@partitionTag orderId: string})

@schema
type error = unit
EOF

# @owner: names the field that ties a row or command to its caller. Runs after
# every DCB-tag pass and *composes* rather than replaces, so each field below
# checks a different thing the marker must not subtract:
# - customerId  → auto-*Id tag survives      (Owner.mark(DcbTag.string))
# - orderId     → @partitionTag survives     (Owner.mark(DcbTag.partition))
# - sellerId    → @ref survives              (Owner.mark(Reference.to_(...)))
# - agentId     → @noDcbTag leaves it bare   (Owner.string)
# - onBehalfOf? → optional field             (S.option(Owner.string))
cat > "$DCB/src/StateChange/OwnedOrder.res" <<'EOF'
@@reventless.spec

@schema
type command =
  | Place({@partitionTag orderId: string, @owner customerId: string})
  | Import({@partitionTag orderId: string, @noDcbTag @owner agentId: string})
  | Quote({@partitionTag orderId: string, @ref("Seller") @owner sellerId: string})

@schema
type event = Placed({@partitionTag orderId: string, @owner onBehalfOf?: string})

@schema
type error = unit
EOF

# @issued, @dcbTag, @crossPartition and @partitionTag on a reference code: the
# command field the platform fills, a command that presents the code, one whose
# decision reads the code across every driver, one kept per code, and the event it
# is found by.
cat > "$DCB/src/StateChange/IssuedCode.res" <<'EOF'
@@reventless.spec

@schema
type command =
  | SignUp({@partitionTag driverId: string, @issued chargingToken: Reventless.ReferenceCode.t})
  | Present({@partitionTag sessionId: string, chargingToken: Reventless.ReferenceCode.t})
  | Issue({@partitionTag driverId: string, @crossPartition chargingToken: Reventless.ReferenceCode.t})
  | Redeem({@partitionTag voucherCode: Reventless.ReferenceCode.t})

@schema
type event =
  | SignedUp({@partitionTag driverId: string, @dcbTag chargingToken: Reventless.ReferenceCode.t})

@schema
type error = unit
EOF

# A value the app declares, its base text: the ppx cannot see the base in the
# other file, so the field says it with @reventless.text, as codegen writes it.
# The markers then compose onto the value's schema, as for core's own types.
cat > "$DCB/src/SiteCode.res" <<'EOF'
include Reventless.Value.Make({
  type t = string
  let name = "siteCode"
  let base = Reventless.ValueRule.Text
  let rules: array<Reventless.ValueRule.rule> = [Pattern("^[A-Z]{2}-[0-9]{3}$")]
  let sample = "AT-001"
  let words = {Reventless.Semantic.one: "site code", other: "site codes"}
})
EOF
cat > "$DCB/src/StateChange/DeclaredText.res" <<'EOF'
@@reventless.spec

@schema
type command =
  | Open({@partitionTag siteCode: @s.matches(SiteCode.schema) @reventless.text SiteCode.t})
  | Move({
      @partitionTag moveId: string,
      @crossPartition toSite: @s.matches(SiteCode.schema) @reventless.text SiteCode.t,
    })
  | Close({@partitionTag closeId: string, @crossPartition fromSite: @s.matches(SiteCode.schema) SiteCode.t})

@schema
type event = Opened({@partitionTag siteCode: @s.matches(SiteCode.schema) @reventless.text SiteCode.t})

@schema
type error = unit
EOF

# @sourceAddress, @userAgent, @sentAt and @pageLanguage: command fields the platform
# fills from the request, required and optional.
cat > "$DCB/src/StateChange/RequestOrigin.res" <<'EOF'
@@reventless.spec

@schema
type command =
  | GiveConsent({
      @partitionTag memberId: string,
      @sourceAddress givenFrom: string,
      @userAgent givenWith?: string,
      @sentAt givenAt?: Reventless.DateTime.t,
      @pageLanguage shownIn: Reventless.Language.t,
    })

@schema
type event =
  | ConsentGiven({@partitionTag memberId: string, givenFrom: string, givenWith?: string})

@schema
type error = unit
EOF

# readConsistency: @@reventless.consistency(AlwaysStrong) build-time override
cat > "$DCB/src/StateChange/ConsistencyStrong.res" <<'EOF'
@@reventless.spec
@@reventless.consistency(AlwaysStrong)

@schema
type command = Bump({widgetId: string})
@schema
type event = Bumped({widgetId: string})
@schema
type error = unit
EOF

# The folder spelling that predates the `Slice`-suffix drop still classifies as
# a StateChange slice: dcbTags auto-enabled, readConsistency injected.
mkdir -p "$DCB/src/StateChangeSlice"
cat > "$DCB/src/StateChangeSlice/LegacyFolderSpelling.res" <<'EOF'
@@reventless.spec

@schema
type command = Bump({widgetId: string})
@schema
type event = Bumped({widgetId: string})
@schema
type error = unit
EOF

# @dcbTag: outside a slice folder (no dcbTags auto-enabled), non-*Id field name
cat > "$DCB/src/SkuCatalog.res" <<'EOF'
@@reventless.spec
@@reventless.dcbTags

@schema
type event =
  | SkuAdded({
      @dcbTag sku: string,
      name: string,
    })
EOF

# @dcbTag("explicitKey"): payload form remaps the tag key on a non-*Id field.
# Also covers an array<string> body: @dcbTag("productId") productSkus: array<string>.
cat > "$DCB/src/SkuRemap.res" <<'EOF'
@@reventless.spec
@@reventless.dcbTags

@schema
type event =
  | ScalarRemapped({
      @dcbTag("productSku") sku: string,
      name: string,
    })
  | ArrayRemapped({
      @dcbTag("productId") productSkus: array<string>,
    })
EOF

# StateView slice — View suffix should still be stripped inside slice folder
mkdir -p "$PLUGIN/src/StateView"
cat > "$PLUGIN/src/StateView/ProductsView.res" <<'EOF'
@@reventless.spec

@schema
type state = { count: int }
EOF

# ─── Fixture: @subId on ReadModel ──────────────────────────────────

cat > "$PLUGIN/src/ReadModel/VersionedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { itemId: string, @subId version: string, data: string }
EOF

# ─── Fixture: @compositeSubId on ReadModel ─────────────────────────

cat > "$PLUGIN/src/ReadModel/CompositeReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  itemId: string,
  @compositeSubId region: string,
  @compositeSubId date: string,
  value: float,
}
EOF

# ─── Fixture: @compositeSubId with custom sep ─────────────────────

cat > "$PLUGIN/src/ReadModel/CustomSepReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  itemId: string,
  @compositeSubId(":") tenantId: string,
  @compositeSubId location: string,
  data: string,
}
EOF

# ─── Fixture: no sub-ID annotation → subIdConfig = None ──────────

# (ProductsReadModel.res already defined above — has no @subId)

# ─── Fixture: StateView slice with @subId ──────────────────────────

mkdir -p "$PLUGIN/src/StateView"
cat > "$PLUGIN/src/StateView/TimelineView.res" <<'EOF'
@@reventless.spec

@schema
type state = { userId: string, @subId timestamp: string, action: string }

@schema
type consumedEvent = ActionPerformed({userId: string, timestamp: string, action: string})

let project = event => switch event {
  | ActionPerformed({userId, timestamp, action}) =>
    [Set(userId, {userId, timestamp, action})]
}
EOF

# ─── Fixture: standalone @index on ReadModel ─────────────────────

cat > "$PLUGIN/src/ReadModel/IndexedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, @index category: string, name: string }
EOF

# ─── Fixture: named @index + @indexSubId ──────────────────────────

cat > "$PLUGIN/src/ReadModel/OwnerReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @index("byOwner") ownerId: string,
  @indexSubId("byOwner") createdAt: string,
  name: string,
}
EOF

# ─── Fixture: no index annotations → config() empty ──────────────

# (ProductsReadModel.res above has no @index)

# ─── Fixture: @id on ReadModel ───────────────────────────────────

cat > "$PLUGIN/src/ReadModel/EntityReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id entityId: string, name: string }
EOF

# ─── Fixture: @compositeId on ReadModel ──────────────────────────

cat > "$PLUGIN/src/ReadModel/CompositeKeyReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @compositeId environment: string,
  @compositeId platformName: string,
  name: string,
}
EOF

# ─── Fixture: @compositeId with custom sep ───────────────────────

cat > "$PLUGIN/src/ReadModel/CustomIdSepReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @compositeId(":") tenantId: string,
  @compositeId region: string,
  count: int,
}
EOF

# ─── Fixture: composite @index pk (2 fields → _name_pk) ──────────

cat > "$PLUGIN/src/ReadModel/CompositePkIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @index("byRegion") countryId: string,
  @index("byRegion") regionId: string,
  name: string,
}
EOF

# ─── Fixture: composite @indexSubId sk (2 fields → _name_sk) ─────

cat > "$PLUGIN/src/ReadModel/CompositeSkIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @index("byDate") categoryId: string,
  @indexSubId("byDate") year: string,
  @indexSubId("byDate") month: string,
  name: string,
}
EOF

# ─── Fixture: @index with KEYS_ONLY projection ───────────────────

cat > "$PLUGIN/src/ReadModel/KeysOnlyIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @index({name: "byCategory", projection: "KEYS_ONLY"}) categoryId: string,
  name: string,
}
EOF

# ─── Fixture: @index with authorization (group + authTable) ──────

cat > "$PLUGIN/src/ReadModel/AuthIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @index({name: "byOwner", group: "Admins", authTable: "AuthTable"}) ownerId: string,
  name: string,
}
EOF

# ─── Fixture: @index with INCLUDE projection ─────────────────────

cat > "$PLUGIN/src/ReadModel/IncludeIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @index({name: "byTag", projection: "INCLUDE", fields: ["id", "name"]}) tagId: string,
  name: string,
}
EOF

# ─── Fixture: @resolves on ReadModel ────────────────────────────────

cat > "$PLUGIN/src/ReadModel/ResolvedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @resolves({table: "Orders", field: "order"}) orderId: string,
  name: string,
}
EOF

# ─── Fixture: @resolves with via (index target) ─────────────────

cat > "$PLUGIN/src/ReadModel/IndexResolvedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @resolves({table: "Products", field: "product", via: "byOwner"}) productId: string,
  name: string,
}
EOF

# ─── Fixture: @resolvesMany on ReadModel ─────────────────────────

cat > "$PLUGIN/src/ReadModel/MultiResolvedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @resolvesMany({table: "Tags", field: "tags"}) tagIds: array<string>,
  name: string,
}
EOF

# ─── Fixture: @compositeId + @resolves on same type ──────────────

cat > "$PLUGIN/src/ReadModel/CompositeKeyResolvedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @compositeId tenantId: string,
  @compositeId productId: string,
  @resolves({table: "Orders", field: "order"}) orderId: string,
  name: string,
}
EOF

# ─── Fixture: @hidden + @summary (visibility annotations) ───────

cat > "$PLUGIN/src/ReadModel/VisibilityReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @summary pluginName: string,
  @hidden deploymentId: string,
  description: string,
}
EOF

# ─── Fixture: @@reventless.visibility on ReadModel + StateViewSlice ─

# Default → visibility = Public
cat > "$PLUGIN/src/ReadModel/VisibilityDefaultReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id id: string, name: string }
EOF

# @@reventless.visibility(Internal) on a ReadModel
cat > "$PLUGIN/src/ReadModel/VisibilityInternalReadModel.res" <<'EOF'
@@reventless.spec
@@reventless.visibility(Internal)

@schema
type state = { @id id: string, name: string }
EOF

# @@reventless.visibility(Internal) on a StateViewSlice
cat > "$PLUGIN/src/StateView/VisibilityInternalView.res" <<'EOF'
@@reventless.spec
@@reventless.visibility(Internal)

@schema
type state = { id: string, name: string }

@schema
type consumedEvent = Created({id: string, name: string})

let project = event => switch event {
  | Created({id, name}) => [Set(id, {id, name})]
}
EOF

# ─── Fixture: a command carrier that declares no edge ──────────────────

# Declares all its own constructors and no `commandTransition`, so the PPX
# injects the standing-aside default. The path every spec that guards nothing
# is on.
cat > "$PLUGIN/src/Aggregate/TransitionOrder.res" <<'EOF'
@@reventless.spec

type lifecycle = Placed | Shipped | Cancelled

@schema
type state = { @id orderId: string, note: string }

let initialState = { orderId: "", note: "" }

@schema
type command =
  | Ship({orderId: string})
  | Cancel({orderId: string})
  | Rename({orderId: string, note: string})
  | Open({orderId: string})
  | Place({orderId: string})

@schema
type event = Shipped2({orderId: string})

@schema
type error = NotFound

let decide = (_state, _command): result<array<event>, error> => Ok([])
let evolve = (state, _event) => state
EOF

# ─── Fixture: a variant spread beside the two command-policy seams ─────

# The one shape a trait graft makes and nothing else in this suite does. Both
# command-policy seams are values here rather than attributes, and this asserts
# that both reach a constructor the host did not declare: `@authorize` lowers to
# a generated `switch`, and `commandTransition` is one the host writes.

cat > "$PLUGIN/src/Aggregate/SpreadOrder.res" <<'EOF'
@@reventless.spec

type lifecycle = Placed | Shipped

@schema
type reportCommands =
  | @noApi Reported({orderId: string})
  | @noApi Failed({orderId: string})

@schema
type state = { @id orderId: string }

let initialState = { orderId: "" }

@schema
type command =
  | @authorize(AllowRoles([Admin])) Ship({orderId: string})
  | ...reportCommands

@schema
type event = Shipped2({orderId: string})

@schema
type error = NotFound

// Required, not optional: this command type splices, so the PPX refuses the
// standing-aside default. The two spliced constructors have to be answered for,
// and the compiler names them until they are.
type lifecycleState = SpreadView.rowStatus

let commandTransition = (command: command): Reventless.Transition.t<lifecycleState> => {
  open Reventless.Transition
  switch command {
  | Ship(_) => Guards([SpreadView.Open])
  | Reported(_) | Failed(_) => Unrestricted
  }
}

// A command carrier naming its view's lifecycle enum as REAL constructors —
// what a hand-written `commandTransition` needs. The view spec holds no
// reference back, so it is acyclic, and the arms are payload-less, so it erases
// to plain strings and imports nothing.
let probeStates: array<SpreadView.rowStatus> = [Open, Closed]

let decide = (_state, _command): result<array<event>, error> => Ok([])
let evolve = (state, _event) => state
EOF

cat > "$PLUGIN/src/ReadModel/SpreadView.res" <<'EOF'
@@reventless.spec

@schema
type rowStatus = Open | Closed

@schema
type state = { @id orderId: string, @lifecycle rowStatus: rowStatus }
EOF

# ─── Fixture: @live on the state declaration (live-updates hint) ──

# @live(false) on a ReadModel state declaration
cat > "$PLUGIN/src/ReadModel/LiveOffReadModel.res" <<'EOF'
@@reventless.spec

@live(false)
@schema
type state = { @id id: string, name: string }
EOF

# @live(true) on a StateViewSlice state declaration (no field annotations —
# the metadata binding must be emitted from @live alone)
cat > "$PLUGIN/src/StateView/LiveOnView.res" <<'EOF'
@@reventless.spec

@live(true)
@schema
type state = { id: string, name: string }

@schema
type consumedEvent = Created({id: string, name: string})

let project = event => switch event {
  | Created({id, name}) => [Set(id, {id, name})]
}
EOF

# ─── Fixture: @plural on the state declaration ────────────────────

cat > "$PLUGIN/src/ReadModel/Person.res" <<'EOF'
@@reventless.spec

@plural("People")
@schema
type state = { @id id: string, name: string }
EOF

cat > "$PLUGIN/src/ReadModel/Status.res" <<'EOF'
@@reventless.spec

@singular("Status")
@schema
type state = { @id id: string, label: string }
EOF

# ─── Fixture: @scan + @scanSort (server-query opt-in) ─────────────

cat > "$PLUGIN/src/ReadModel/ScanReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @scan status: string,
  @scanSort name: string,
  description: string,
}
EOF

# ─── Fixture: @groupBy (list-view section key) ────────────────────

cat > "$PLUGIN/src/ReadModel/GroupByReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @groupBy kind: string,
  name: string,
}
EOF

# ─── Fixture: a tagged union as a state field ─────────────────────
#
# The union has to carry its own name: the SDL emitter reaches a field through a
# path and the write-time `__typename` stamp has only the schema, so the name
# both must agree on lives on the schema. The enum beside it is the control —
# an enum is a different emission and must stay untouched.

cat > "$PLUGIN/src/ReadModel/UnionReadModel.res" <<'EOF'
@@reventless.spec

@schema
type geolocation =
  | Pending({requestedFor: string})
  | Located({lat: float, lng: float})
  | Unresolvable({reason: string})

@schema
type accountStatus =
  | Active
  | Deactivated

@schema
type state = {
  @id customerId: string,
  geolocation: geolocation,
  @lifecycle accountStatus: accountStatus,
}
EOF

# ─── Fixture: an optional union and an array of them ──────────────

cat > "$PLUGIN/src/ReadModel/UnionWrappedReadModel.res" <<'EOF'
@@reventless.spec

@schema
type outcome =
  | Settled({amount: float})
  | Refunded({reason: string})

@schema
type state = {
  @id orderId: string,
  outcome: option<outcome>,
  attempts: array<outcome>,
}
EOF

# ─── Fixture: @retired on a lifecycle state, named from the field ─
#
# The form that survives for an enum this per-file PPX cannot reach to annotate.
# `accountStatus` is declared here, so the name IS checked — see the error
# package for the misspelling that check catches.

cat > "$PLUGIN/src/ReadModel/RetiredStateReadModel.res" <<'EOF'
@@reventless.spec

@schema
type accountStatus =
  | Active
  | Deactivated

@schema
type state = {
  @id customerId: string,
  @retired(Deactivated) @lifecycle accountStatus: accountStatus,
}
EOF

# ─── Fixture: @retired on the constructors, one state ─────────────
#
# The marker's home. One retired state must be the ordinary case rather than a
# special one, so it is asserted beside the two-state fixture below.

cat > "$PLUGIN/src/ReadModel/RetiredCtorReadModel.res" <<'EOF'
@@reventless.spec

@schema
type accountStatus =
  | Active
  | @retired Deactivated

@schema
type state = {
  @id customerId: string,
  @lifecycle accountStatus: accountStatus,
}
EOF

# ─── Fixture: two retired states on one lifecycle ─────────────────
#
# A lifecycle may end in more than one way. Both withdraw the row identically;
# what differs is the way back, which `@allowedStates` reads elsewhere.

cat > "$PLUGIN/src/ReadModel/RetiredStatesReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | @retired Archived
  | @retired Discontinued

@schema
type state = {
  @id productId: string,
  @lifecycle shelfStatus: shelfStatus,
}
EOF

# ─── Fixture: @namedWhenRetired (a retired row keeps its name) ────
#
# On the record, not on a state: `Archived` and `Discontinued` do not get to
# disagree about whether the product has a public name.

cat > "$PLUGIN/src/ReadModel/NamedWhenRetiredReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | @retired Archived

@schema
@namedWhenRetired
type state = {
  @id productId: string,
  name: string,
  @lifecycle shelfStatus: shelfStatus,
}
EOF

# ─── Fixture: @lifecycle (the enum commands branch on) ────────────

cat > "$PLUGIN/src/ReadModel/LifecycleReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase =
  | Open
  | Closed

@schema
type state = {
  @id id: string,
  @lifecycle phase: phase,
  name: string,
}
EOF

# ─── Fixture: @trail (states the server filters and sorts by) ─────

cat > "$PLUGIN/src/ReadModel/TrailIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase =
  | Placed
  | Shipped
  | Cancelled

@schema
type state = {
  @id id: string,
  @lifecycle phase: phase,
  @trail({index: [Placed, Shipped]}) trail: Reventless.Lifecycle.Trail.t<phase>,
}
EOF

cat > "$PLUGIN/src/ReadModel/TrailLifecycleIndexReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase =
  | Placed
  | Shipped

@schema
type state = {
  @id id: string,
  @lifecycle phase: phase,
  @trail({index: true}) trail: Reventless.Lifecycle.Trail.t<phase>,
}
EOF

# ─── Fixture: @retired (row withdrawn from ordinary reads) ────────

cat > "$PLUGIN/src/ReadModel/RetiredReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  name: string,
  @retired deactivated: bool,
}
EOF

# The record payload form, on an option<bool> field — both variations at once,
# since they are independent of each other and of the bare form above.
cat > "$PLUGIN/src/ReadModel/RetiredLabelledReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  name: string,
  @retired({label: "Archived", showWhenFalse: true}) archived: option<bool>,
}
EOF

# ─── Fixture: @drillTarget + @collapsed (hierarchical rendering hints) ────

cat > "$PLUGIN/src/ReadModel/DrillReadModel.res" <<'EOF'
@@reventless.spec

@schema
type componentEntry = { kind: string, name: string }

@schema
type primaryResource = { resourceId: string, label: string }

@schema
type state = {
  @id id: string,
  @drillTarget("ResourceInventory") components: array<componentEntry>,
  @drillTarget({slice: "ResourceInventory", key: "kind/name"})
  componentsByKey: array<componentEntry>,
  @collapsed primaryResource: primaryResource,
  description: string,
}
EOF

# ─── Fixture: StateView slice without @subId ───────────────────────

cat > "$PLUGIN/src/StateView/SimpleView.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, name: string }

@schema
type consumedEvent = Created({id: string, name: string})

let project = event => switch event {
  | Created({id, name}) => [Set(id, {id, name})]
}
EOF

# ─── Fixture: split-form StateView slice (@@reventless.projection) ──

# Spec — types only, no project function
cat > "$PLUGIN/src/StateView/SplitView.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, count: int }

@schema
type consumedEvent = Counted({ id: string, count: int })
EOF

# Implementation — @@reventless.projection auto-injects:
#   open SplitView; module Spec = SplitView; let moduleUrl = ...
# and (because the file lives inside a StateView* folder)
#   open Reventless.Projection (so Set/Update/etc. constructors are in scope).
cat > "$PLUGIN/src/StateView/SplitView_Projection.res" <<'EOF'
@@reventless.projection

let project = (event: consumedEvent) => switch event {
  | Counted({id, count}) => [Set(id, {id: id, count: count})]
}
EOF

# Only compiles when the injected row key is a plain string and the spec has no
# second Id.
cat > "$PLUGIN/src/SplitViewCheck.res" <<'EOF'
module Checked: Reventless.StateViewSlice.Spec = SplitView
let plain: SplitView.Id.t = "row-1"
EOF

# Explicit Spec module name form
cat > "$PLUGIN/src/StateView/AltView.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string }

@schema
type consumedEvent = Created({ id: string })
EOF

cat > "$PLUGIN/src/StateView/AltProjection.res" <<'EOF'
@@reventless.projection(AltView)

let project = (event: consumedEvent) => switch event {
  | Created({id}) => [Set(id, {id: id})]
}
EOF

# ─── Fixture: split-form Automation slice (@@reventless.automation) ──

mkdir -p "$PLUGIN/src/Automation"
cat > "$PLUGIN/src/Automation/Sweep.res" <<'EOF'
@@reventless.spec

@schema
type consumedEvent = Triggered({ id: string })

@schema
type todoItem = { id: string }

@schema
type command = DoIt({ id: string })

let maxRetries = 3
let heartbeatInterval = 60
let targetName = "Doer"
EOF

cat > "$PLUGIN/src/Automation/Sweep_Automation.res" <<'EOF'
@@reventless.automation

let collect = (event: consumedEvent) => switch event {
  | Triggered({id}) => [(id, ({id: id}: todoItem))]
}
let resolve = (_event: consumedEvent) => None
let process = (id, item: todoItem) => Some((id, DoIt({id: item.id})))
EOF

# ─── Fixture: split-form InboundTranslation slice ────────────────────

mkdir -p "$PLUGIN/src/InboundTranslation"
cat > "$PLUGIN/src/InboundTranslation/Hook.res" <<'EOF'
@@reventless.spec

@schema
type externalInput = { id: string, value: int }

@schema
type command = Apply({ id: string, value: int })
EOF

cat > "$PLUGIN/src/InboundTranslation/Hook_Translation.res" <<'EOF'
@@reventless.translation

let translate = (input: externalInput) =>
  Ok([(input.id, Apply({id: input.id, value: input.value}))])
EOF

# A pure webhook receiver: `@noApi` on a record input keeps its fields, and a
# declared endpoint is not overwritten by the injected default.
cat > "$PLUGIN/src/InboundTranslation/Relay.res" <<'EOF'
@@reventless.spec

@noApi @schema
type externalInput = { relayId: string, amount: int }

@schema
type command = Forward({ id: string, amount: int })

let endpoint = Some({Reventless.InboundTranslationSlice.path: "relay", auth: Open})
EOF

cat > "$PLUGIN/src/InboundTranslation/Relay_Translation.res" <<'EOF'
@@reventless.translation

let translate = (input: externalInput) =>
  Ok([(input.relayId, Forward({id: input.relayId, amount: input.amount}))])
EOF

# ─── Fixture: split-form OutboundTranslation slice ───────────────────

mkdir -p "$PLUGIN/src/OutboundTranslation"
cat > "$PLUGIN/src/OutboundTranslation/Notify.res" <<'EOF'
@@reventless.spec

@schema
type consumedEvent = Triggered({ id: string })

@schema
type outboundItem = { id: string }

@schema
type inboundCommand = Done({ id: string })
EOF

cat > "$PLUGIN/src/OutboundTranslation/Notify_Translation.res" <<'EOF'
@@reventless.translation

let collect = (event: consumedEvent) => switch event {
  | Triggered({id}) => [(id, ({id: id}: outboundItem))]
}
let translate = async (id, item: outboundItem) =>
  Ok(Some((id, Done({id: item.id}))))
EOF

# ─── Fixture: @@reventless.mappings — ReadModel/<Stem>_Projections.res ──

# Source module — satisfies Reventless.Projection.Source via the spec PPX.
cat > "$PLUGIN/src/Aggregate/Source.res" <<'EOF'
@@reventless.spec

@schema
type command = Touch
@schema
type event = Touched({sourceId: string})
@schema
type error = unit
EOF

# A ReadModel target with a state schema and an explicit string @id field.
# Filename includes "ReadModel" so the @@reventless.spec PPX auto-generates
# config + subIdConfig (today's convention; renamed in Phase 3.3).
cat > "$PLUGIN/src/ReadModel/MirrorReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id mirrorId: string, name: string }
EOF

# The Projections file under ReadModel/. The PPX should inject:
#   open Reventless.Projection
#   open Reventless.Message
#   module Target = MirrorReadModel
#   module M = Reventless.Projection.Mappings.Make(MirrorReadModel)
#   module type Mapping = M.Mapping
#   let moduleUrl
cat > "$PLUGIN/src/ReadModel/MirrorReadModel_Projections.res" <<'EOF'
@@reventless.mappings

module SourceMapping = Mapping.Make(
  Source,
  MirrorReadModel,
  {
    open Source
    let project = ({event, id, _}: Reventless.Message.event'<Source.Id.t, Source.event>) =>
      switch event {
      | Touched({sourceId}) =>
        Set(id, ({mirrorId: sourceId, name: "demo"}: MirrorReadModel.state))
      }
  },
)

let mappings: array<module(Mapping)> = [module(SourceMapping)]
EOF

# ─── Fixture: @@reventless.mappings — Aggregate/<Stem>_Mappings.res ──

# Aggregate Spec satisfying EventMapping.Source AND EventMapping.Target.
cat > "$PLUGIN/src/Aggregate/Echo.res" <<'EOF'
@@reventless.spec

@schema
type command = Send({echoId: string})
@schema
type event = Sent({echoId: string})
@schema
type error = unit
EOF

# The Aggregate _Mappings.res — uses Echo as both source and target (self-mapping).
# PPX should inject:
#   open Reventless.EventMapping
#   module Target = Echo
#   module M = Reventless.EventMapping.Mappings.Make(Echo)
#   module type Mapping = M.Mapping
#   let counter = None       (Aggregate-only)
#   let moduleUrl
cat > "$PLUGIN/src/Aggregate/Echo_Mappings.res" <<'EOF'
@@reventless.mappings

module SelfMapping = {
  module Source = Echo
  module Target = Echo
  let map = (id, event, _q) => switch event {
    | Echo.Sent(_) => [Publish(id, Echo.Send({echoId: "x"}))]
  }
}

let mappings: array<module(Mapping)> = [module(SelfMapping)]
EOF

# ─── Fixture: @@reventless.mappings — DCB Source module scan ─────────

# A Projections file with an inner "DCB Source" module (let name + @schema type event).
# The PPX should inject `module Id = Reventless.Id.String` + apply dcbTags inside.
cat > "$PLUGIN/src/ReadModel/SourceScanReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id sourceScanId: string, name: string }
EOF

cat > "$PLUGIN/src/ReadModel/SourceScanReadModel_Projections.res" <<'EOF'
@@reventless.mappings

// Inner module that LOOKS like a DCB source — the PPX should auto-inject
// `module Id = Reventless.Id.String` and apply dcbTags on `*Id` event fields.
module DcbScannedSource = {
  let name = "ScannedDcbEventLog"
  @schema
  type event = | Scanned({scanId: string})
}

let mappings: array<module(Mapping)> = []
EOF

# ─── Fixture: @@reventless.automation extension — merged form ────────

# A merged AutomationSlice file with process + a per-source Mapping.Make call
# + let mappings. The PPX should inject the AutomationSlice.Mappings.Make
# wrapper alongside the existing classic injections.
cat > "$PLUGIN/src/Automation/MergedAutomation.res" <<'EOF'
@@reventless.spec

@schema
type todoItem = { mergedId: string }
@schema
type command = MergedDo({mergedId: string})

let maxRetries = 1
let heartbeatInterval = 1
let targetName = "MergedTarget"
EOF

cat > "$PLUGIN/src/Automation/MergedAutomation_Automation.res" <<'EOF'
@@reventless.automation

// Inner DCB Source — `module Id` and dcbTags should be auto-injected.
module MergedAutomationDcbSource = {
  let name = "MergedDcbEventLog"
  @schema
  type event = | Triggered({mergedId: string})
}

module FromDcb = Mapping.Make(
  MergedAutomationDcbSource,
  MergedAutomation,
  {
    open MergedAutomationDcbSource
    let collect = (event, ~sourceId as _, _ctx) => switch event {
      | Triggered({mergedId}) =>
        [(mergedId, ({mergedId: mergedId}: MergedAutomation.todoItem))]
    }
    let resolve = _event => None
  },
)

let mappings: array<module(Mapping)> = [module(FromDcb)]

let process = (id, item: MergedAutomation.todoItem) =>
  Some((id, MergedDo({mergedId: item.mergedId})))

let onExhausted = (_id, _item) => None
EOF

# A process that already takes ~now keeps its own, and is not given a second.
cat > "$PLUGIN/src/Automation/NowAware.res" <<'EOF'
@@reventless.spec

@schema
type todoItem = { nowId: string, dueAt: float }
@schema
type command = NowDo({nowId: string})

let maxRetries = 1
let heartbeatInterval = 1
let targetName = "NowTarget"
EOF

cat > "$PLUGIN/src/Automation/NowAware_Automation.res" <<'EOF'
@@reventless.automation

module NowAwareDcbSource = {
  let name = "NowAwareDcbEventLog"
  @schema
  type event = | Due({nowId: string, dueAt: float})
}

module FromDcb = Mapping.Make(
  NowAwareDcbSource,
  NowAware,
  {
    open NowAwareDcbSource
    let collect = (event, ~sourceId as _, _ctx) => switch event {
      | Due({nowId, dueAt}) => [(nowId, ({nowId, dueAt}: NowAware.todoItem))]
    }
    let resolve = _event => None
  },
)

let mappings: array<module(Mapping)> = [module(FromDcb)]

let process = (id, item: NowAware.todoItem, ~now) =>
  now >= item.dueAt ? Some((id, NowDo({nowId: item.nowId}))) : None

let onExhausted = (id, _item, ~lastError) => lastError->Option.map(_ => (id, NowDo({nowId: id})))
EOF

# An automation that works through a view's rows: `module Rows`, `rowsWhere` and
# `processRows` become `worksThrough`, and `process` a stub that sends nothing.
cat > "$PLUGIN/src/Automation/SaleRows.res" <<'EOF'
@@reventless.spec

@schema
type todoItem = { saleId: string, categoryId: string, ends: float }
@schema
type command = PriceBasket({saleId: string, basketId: string})

let maxRetries = 1
let targetName = "Basket"
EOF

cat > "$PLUGIN/src/Automation/SaleRows_Automation.res" <<'EOF'
@@reventless.automation

module SaleRowsDcbSource = {
  let name = "SaleRowsDcbEventLog"
  @schema
  type event = | SaleAnnounced({saleId: string, categoryId: string, ends: float})
}

module FromDcb = Mapping.Make(
  SaleRowsDcbSource,
  SaleRows,
  {
    open SaleRowsDcbSource
    let collect = (event, ~sourceId as _, _ctx) => switch event {
      | SaleAnnounced({saleId, categoryId, ends}) =>
        [(saleId, ({saleId, categoryId, ends}: SaleRows.todoItem))]
    }
    let resolve = _event => None
  },
)

let mappings: array<module(Mapping)> = [module(FromDcb)]

module Rows = {
  let name = "OpenBaskets"
  @schema
  type state = { basketId: string, categoryId: string }
}

let openUntil = (item: SaleRows.todoItem) => Some(item.ends)

let rowsWhere = [("categoryId", (item: SaleRows.todoItem) => item.categoryId)]

let processRows = (_id, item: SaleRows.todoItem, rows: array<Rows.state>) =>
  rows->Array.map(r => (r.basketId, PriceBasket({saleId: item.saleId, basketId: r.basketId})))

let onExhausted = (_id, _item) => None
EOF

# ─── Fixture: @@reventless.extension — Extension/<Name>_Extension.res ─

mkdir -p "$DCB/src/Extension"
cat > "$DCB/src/Extension/Demo_Extension.res" <<'EOF'
@@reventless.extension

module Mapping = {
  module ExtensionPoint = {
    let name = "Test.Demo"
    let moduleUrl = "test"
    @schema
    type command =
      | AckDemo({demoId: string})
      | RejectDemo({demoId: string})
    @schema
    type event =
      | DemoPublished({demoId: string})
      | DemoWithdrawn({demoId: string})
    @schema type directive = unit
  }

  // Inner Delegate — should get dcbTags + module Id injected by the PPX
  // (the same auto-transform spec files apply to a `module Delegate`).
  module Delegate = {
    let name = "DemoDelegate"
    @schema
    type command =
      | SyncDemo({demoId: string})
      | DropDemo({demoId: string})
    @schema
    type event = | DemoEvent({demoId: string})
  }

  let mapIncomingEvent = (_id, event: ExtensionPoint.event, _meta, _pluginDef, _queryEngine) =>
    switch event {
    | DemoPublished({demoId}) => [
        ReventlessInfra.ExtensionMapping.PublishStateChangeSliceCommand(
          Delegate.SyncDemo({demoId: demoId}),
        ),
      ]
    | DemoWithdrawn({demoId}) => [
        ReventlessInfra.ExtensionMapping.PublishStateChangeSliceCommand(
          Delegate.DropDemo({demoId: demoId}),
        ),
      ]
    }

  // The command direction: what this extension sends back to the port.
  let mapOutgoingEvent = Some(
    (_id, event: Delegate.event, _meta, _pluginDef) =>
      switch event {
      | DemoEvent({demoId}) => [
          ReventlessInfra.ExtensionMapping.PublishExtensionPointCommand(
            demoId,
            ExtensionPoint.AckDemo({demoId: demoId}),
          ),
        ]
      },
  )
}
EOF

# ─── Fixture: @@reventless.task — Task/<Name>.res ────────────────────

mkdir -p "$PLUGIN/src/Task"
cat > "$PLUGIN/src/Task/CleanupJob.res" <<'EOF'
@@reventless.task

let setup = (_queryEngine, _queryBucketName, _opts) =>
  ({Task.buckets: []}: Task.config)
EOF

# ─── Build PPX ──────────────────────────────────────────────────────

# Self-test that the source still compiles. Skipped when exercising an
# externally supplied binary (REVENTLESS_PPX_SKIP_SELF_BUILD=1) — e.g. the drift
# guard, which runs the just-published binary and needs no OCaml toolchain.
if [ -z "${REVENTLESS_PPX_SKIP_SELF_BUILD:-}" ]; then
  echo "Building PPX..."
  # Bare `dune`, on purpose: the caller supplies the switch. CI runs
  # `opam exec -- npm test`; run this script the same way by hand. Without it
  # dune resolves outside the switch and fails on a ppxlib/OCaml version
  # mismatch, which reads like a source error and is not one.
  # `@runtest` also runs the OCaml unit tests under src/test_*.
  (cd src && dune build @default @runtest 2>&1) || {
    echo "PPX build or unit tests failed — if the error mentions ppxlib or 'not a compiled interface',"
    echo "you are outside the opam switch: re-run as 'opam exec -- ./test/run.sh'."
    exit 1
  }
fi

# ─── Compile plugin package ─────────────────────────────────────────

echo "Compiling plugin package..."
if ! (cd "$PLUGIN" && npx rescript build 2>&1); then
  echo "Plugin build FAILED"
  exit 1
fi

echo ""
echo "=== Test: @@reventless.spec (filename-derived name) ==="
JS="$PLUGIN/src/Aggregate/Product.res.mjs"
assert_js_contains "$JS" 'let name = "Product"'           "derives name from filename"
assert_js_contains "$JS" '@test/my-plugin/src/Aggregate/Product.res.mjs' "correct moduleUrl specifier"

echo ""
echo "=== Test: @@reventless.decision (auto open + module Spec) ==="
JS="$PLUGIN/src/Aggregate/ProductDecision.res.mjs"
assert_js_contains "$JS" '@test/my-plugin/src/Aggregate/ProductDecision.res.mjs' "decision moduleUrl"
# open + module Spec are compile-time only — success proves they were injected correctly
pass "decision compiles (open + module Spec injected correctly)"
# Default snapshot injection: `let snapshot = None` (None compiles to an
# undefined binding, exported by name)
assert_js_contains "$JS" 'snapshot'                        "decision: default let snapshot = None injected"

echo ""
echo "=== Test: @@reventless.snapshots(N) (Some config injection) ==="
JS="$PLUGIN/src/Aggregate/SnappedDecision.res.mjs"
assert_js_contains "$JS" 'interval: 25'                    "snapshots: interval from attribute payload"
assert_js_contains "$JS" 'stateSchema'                     "snapshots: references generated stateSchema"

echo ""
echo "=== Test: @authorize per-constructor + @@reventless.authorize file default ==="
JS="$PLUGIN/src/Aggregate/Category.res.mjs"
# File-level default lifted into the switch's wildcard branch
assert_js_contains "$JS" '"Catalog"'                       "@authorize: file-level default group present"
# Per-constructor rule lifted into a Archive case
assert_js_contains "$JS" '"Admin"'                         "@authorize: per-ctor Admin group present"
# Both rules are AllowRoles, their roles coerced to plain strings
assert_js_contains "$JS" 'AllowRoles'                      "@authorize: AllowRoles constructor used"
# The coercion is type-level only: no `Roles` import or lookup survives
assert_js_not_contains "$JS" 'Roles.res.mjs'               "@authorize: a role is its name at runtime"
# Generated switch is keyed by the constructor's name, not by a command value
assert_js_contains "$JS" 'function authorizationOf(name)'  "@authorize: switch on the constructor name"
assert_js_contains "$JS" 'case "Archive"'                    "@authorize: per-ctor case keyed by its name"
assert_js_contains "$JS" 'case "Purge"'                      "@authorize: a pinned case keyed by its stored name"
assert_js_not_contains "$JS" 'commandAuthorization'        "@authorize: the replaced member is not emitted"
# Sanity: @authorize attribute stripped from the AST so sury-ppx doesn't see it
assert_js_not_contains "$JS" 'authorize'                   "@authorize: attribute stripped from output"

echo ""
echo "=== Test: @@reventless.spec (ReadModel suffix stripped + defaults auto-injected) ==="
JS="$PLUGIN/src/ReadModel/ProductsReadModel.res.mjs"
assert_js_contains "$JS" 'let name = "Products"'          "strips ReadModel suffix"
assert_js_contains "$JS" 'config'                         "ReadModel config auto-injected"
assert_js_contains "$JS" 'subIdConfig'                    "ReadModel subIdConfig auto-injected"

echo ""
echo "=== Test: @@reventless.spec with explicit name ==="
JS="$PLUGIN/src/Aggregate/Order.res.mjs"
assert_js_contains "$JS" 'let name = "CustomOrder"'       "explicit name preserved"
assert_js_not_contains "$JS" 'let name = "Order"'         "does not inject derived name"

echo ""
echo "=== Test: @offload shorthand (type rewrite + Offload codec, marker stripped) ==="
JS="$PLUGIN/src/OffloadHost.res.mjs"
# The optional field compiles to Reventless.Offload.optionSchema(~store, blobSchema);
# the non-optional field to Reventless.Offload.forStore(~store, blobSchema).
assert_js_contains "$JS" 'optionSchema'                   "@offload: optional field emits Offload.optionSchema"
assert_js_contains "$JS" 'forStore'                       "@offload: non-optional field emits Offload.forStore"
assert_js_contains "$JS" 'blobSchema'                     "@offload: inner schema derived (blob -> blobSchema)"
assert_js_contains "$JS" '"blobs"'                        "@offload: store name threaded into codec"
assert_js_contains "$JS" '4096'                           "@offload: per-field threshold threaded into codec"

echo ""
echo "=== Test: @owner on a read-model state (option<string> form) ==="
JS="$PLUGIN/src/ReadModel/OwnedRowsReadModel.res.mjs"
assert_js_contains "$JS" 'customerId: s.m(Owner$Reventless.optionString)' \
  "@owner: option<string> field emits Owner.optionString"
# The unannotated sibling must stay bare — a pass that marked every field would
# scope correctly on this fixture and wrongly on every real one.
assert_js_contains "$JS" 'rowId: s.m(Sury.string)' \
  "@owner: unmarked sibling field left untouched"

echo ""
echo "=== Test: @owner derives the index its scoped read is served from ==="
JS="$PLUGIN/src/ReadModel/OwnedRowsReadModel.res.mjs"
assert_js_contains "$JS" 'index: "_owner"'          "@owner index: named _owner"
assert_js_contains "$JS" 'idField: "customerId"'    "@owner index: partitioned by the owner field"
assert_js_contains "$JS" 'subIdField: "id"'         "@owner index: sorts on id when no @subId"
assert_js_contains "$JS" 'projectionType: "ALL"'    "@owner index: projects every attribute"
assert_js_contains "$JS" 'derived: true'            "@owner index: marked derived (carries no SDL door)"

JS="$PLUGIN/src/ReadModel/OwnedVersionedReadModel.res.mjs"
assert_js_contains "$JS" 'idField: "tenantId"'      "@owner + @subId: partitioned by the owner field"
assert_js_contains "$JS" 'subIdField: "version"'    "@owner + @subId: the record's own sub-id orders it"

JS="$PLUGIN/src/ReadModel/OwnedSmallReadModel.res.mjs"
assert_js_not_contains "$JS" '_owner'               "@owner({index: false}): no index derived"
assert_js_not_contains "$JS" 'derived'              "@owner({index: false}): nothing marked derived"
assert_js_contains "$JS" 'Owner$Reventless.string'  "@owner({index: false}): still marks the field"

# An author who indexed the field already gets ONE index, not two: the derived
# one would be a second write per projection write on the same key.
JS="$PLUGIN/src/ReadModel/OwnedIndexedReadModel.res.mjs"
assert_js_contains "$JS" 'index: "customerId"'      "@index + @owner: the author's index is emitted"
assert_js_not_contains "$JS" '_owner'               "@index + @owner: no second index on the same key"
assert_js_not_contains "$JS" 'derived'              "@index + @owner: nothing marked derived"

echo ""
echo "=== Test: uploadable types (store derived from the field name) ==="
JS="$PLUGIN/src/UploadHost.res.mjs"
assert_js_contains "$JS" 'productImage: s.m(UploadableImage$Reventless.forField(undefined, "productImages"))' \
  "uploadable: store derived as the field name pluralised"
assert_js_contains "$JS" 'categoryImage: s.m(Sury.$option(UploadableImage$Reventless.forField(undefined, "categoryImages")))' \
  "uploadable: optional field derives through the option wrapper"
# The array marker goes on the ELEMENT: attached to the array itself it collects
# nothing, which is the same silence as never declaring a store.
assert_js_contains "$JS" 'datasheets: s.m(Sury.array(UploadableFile$Reventless.forField(undefined, "datasheets")))' \
  "uploadable: array field marks its element, store already plural"
assert_js_contains "$JS" 'logo: s.m(UploadableImage$Reventless.forField("branding", "logos"))' \
  "uploadable: explicit @storageRef overrides the derived store"
# The override must not fall through to StorageRefInference, which would emit
# StorageRef.forStore and lose the field's image semantic.
assert_js_not_contains "$JS" 'StorageRef$Reventless' \
  "uploadable: an overridden field keeps its own semantic"
assert_js_contains "$JS" 'plain: s.m(Sury.string)' \
  "uploadable: an untyped sibling field is left untouched"
assert_js_contains "$JS" 'address: s.m(UploadableFile$Reventless.forField(undefined, "addresses"))' \
  "uploadable: @plural names the store a name ending in ss cannot derive"
assert_js_contains "$JS" 'productImage: s.m(UploadableImage$Reventless.forField(undefined, "productImages"))' \
  "uploadable: the event field derives the same store as the command field"

# Note: `@reventless.projections` was retired — its replacement is
# `@@reventless.mappings` covered by the multi-source ReadModel fixture below.

# ─── Compile spec package ───────────────────────────────────────────

echo ""
echo "Compiling spec package..."
if ! (cd "$SPEC" && npx rescript build 2>&1); then
  echo "Spec build FAILED"
  exit 1
fi

echo ""
echo "=== Test: @@reventless.spec in *Spec namespace (dotted name) ==="
JS="$SPEC/src/ProductsExtensionPoint.res.mjs"
assert_js_contains "$JS" 'let name = "Catalog.Products"'  "derives dotted name from namespace"
assert_js_contains "$JS" '@test/my-spec/src/ProductsExtensionPoint.res.mjs' "spec moduleUrl"

echo ""
echo "=== Test: no module Id in spec package (no reventless-spec dep) ==="
assert_js_not_contains "$JS" 'Reventless' "no Reventless reference in output"

echo ""
echo "Compiling identity-declaring spec package..."
if ! (cd "$IDSPEC" && npx rescript build 2>&1); then
  echo "Identity spec build FAILED"
  exit 1
fi

echo ""
echo "=== Test: a spec package with reventless-spec gets no module Id ==="
JS="$IDSPEC/src/Products_ExtensionPoint.res.mjs"
assert_js_not_contains "$JS" 'Id$Reventless' "no injected module Id in an extension-point contract"
assert_js_contains "$JS" 'ProductId$ShopSpec.schema' "the contract's event carries the declared identity"

# ─── Compile DCB package ────────────────────────────────────────────

echo ""
echo "Compiling DCB package..."
if ! (cd "$DCB" && npx rescript build 2>&1); then
  echo "DCB build FAILED"
  exit 1
fi

echo ""
echo "=== Test: @@reventless.dcbTags (*Id + *Ids auto-annotation) ==="
JS="$DCB/src/AddItem.res.mjs"
assert_js_contains "$JS" 'DcbTag'                         "DcbTag referenced in output (auto-injected)"
assert_js_contains "$JS" 'let name = "AddItem"'           "DCB spec name derived from filename"
# itemId (x2 types) + tagIds element (x2 types) + import = DcbTag refs
DCB_COUNT=$(grep -c 'DcbTag' "$JS" 2>/dev/null || echo 0)
if [ "$DCB_COUNT" -ge 4 ]; then
  pass "*Id and *Ids fields annotated (found $DCB_COUNT DcbTag refs)"
else
  fail "DcbTag injection count" "expected >=4 DcbTag refs for itemId+tagIds, got $DCB_COUNT"
fi
assert_js_contains "$JS" 'let moduleUrl'                   "DCB moduleUrl injected"

echo ""
echo "=== Test: identity-typed fields keep their DCB markers ==="
JS="$DCB/src/RegisterBuyer.res.mjs"
assert_js_contains "$JS" 'DcbTag$Reventless.markPartition(CustomerId$TestDcb.schema)' "@partitionTag on an identity composes onto its schema"
assert_js_contains "$JS" 'DcbTag$Reventless.markDeclaredForKey(CustomerId$TestDcb.schema, "sellerId")' "@dcbTag(key) on an identity keeps the explicit key"
assert_js_contains "$JS" 'DcbTag$Reventless.markCrossPartition(CustomerId$TestDcb.schema)' "@crossPartition on an array of identities marks the element"
assert_js_contains "$JS" 'DcbTag$Reventless.mark(ProductId$TestDcb.schema)' "an array of identities is auto-tagged per element"
assert_js_contains "$JS" 'Reference$Reventless.mark(ProductId$TestDcb.schema' "@ref on an identity composes onto its schema"
assert_js_contains "$JS" 'Reference$Reventless.mark(ProductId$TestDcb.schema, undefined, "giftSku", "Products")' \
  "@ref + @dcbTag(key) on an identity keeps the explicit key, not the identity's"
assert_js_contains "$JS" 'Sury.$option(CustomerId$TestDcb.schema)' "an optional identity is left as it is, like option<string>"

echo ""
echo "=== Test: @partitionTag / @crossPartition wrap a @ref instead of dropping it ==="
JS="$DCB/src/StateChange/RecordReferencedDemand.res.mjs"
REF_PRODUCT='Reference$Reventless.mark(ProductId$TestDcb.schema, undefined, undefined, "Products")'
REF_BUYER='Reference$Reventless.mark(CustomerId$TestDcb.schema, undefined, undefined, "Buyers")'
PART_COUNT=$(grep -cF "DcbTag\$Reventless.markPartition($REF_PRODUCT)" "$JS" 2>/dev/null || echo 0)
if [ "$PART_COUNT" -eq 2 ]; then
  pass "@partitionTag + @ref on an identity keeps the reference, in either order"
else
  fail "@partitionTag + @ref on an identity" "expected 2 wrapped references, got $PART_COUNT"
fi
assert_js_contains "$JS" 'DcbTag$Reventless.markPartition(Reference$Reventless.to_(undefined, undefined, "Shelves"))' \
  "@partitionTag + @ref on a string keeps the reference"
CROSS_BUYER=$(grep -cF "DcbTag\$Reventless.markCrossPartition($REF_BUYER)" "$JS" 2>/dev/null || echo 0)
if [ "$CROSS_BUYER" -eq 2 ]; then
  pass "@crossPartition + @ref on an identity and an array of them keeps the reference"
else
  fail "@crossPartition + @ref on identities" "expected 2 wrapped references, got $CROSS_BUYER"
fi
assert_js_contains "$JS" 'DcbTag$Reventless.markCrossPartition(Reference$Reventless.to_(undefined, undefined, "Courses"))' \
  "@crossPartition + @ref on a string keeps the reference"
assert_js_contains "$JS" 'DcbTag$Reventless.markCrossPartition(Reference$Reventless.to_(undefined, "courseId", "Courses"))' \
  "@crossPartition + @ref on a string array keeps the reference and its singular key"
assert_js_contains "$JS" 'DcbTag$Reventless.markPartition(ProductId$TestDcb.schema)' \
  "@partitionTag without @ref still replaces the auto-applied tag"

echo ""
echo "=== Test: @id and @owner on identity-typed state fields ==="
JS="$DCB/src/ReadModel/Buyers.res.mjs"
assert_js_contains "$JS" 'state => state.buyer'               "@id on an identity generates makeId"
assert_js_contains "$JS" 'Owner$Reventless.mark(CustomerId$TestDcb.schema)' "@owner on an identity composes onto its schema"

echo ""
echo "=== Test: module Id = <Identity> marks that identity's state field @id ==="
JS="$DCB/src/StateView/BuyerBoard.res.mjs"
assert_js_contains "$JS" 'ids: \["buyer"\]'                  "Id: the one CustomerId.t field is recorded as the id"
JS="$DCB/src/StateView/PairBoard.res.mjs"
assert_js_not_contains "$JS" 'ids: \["buyer"\]'              "Id: two fields of the identity's type infer nothing"

echo ""
echo "=== Test: module Delegate auto-detected via @@reventless.spec (no @reventless.delegate needed) ==="
JS="$DCB/src/ItemMapping.res.mjs"
assert_js_contains "$JS" 'DcbTag'                         "delegate: DcbTag injected on *Id event fields"
assert_js_contains "$JS" 'moduleUrl'                      "delegate: moduleUrl injected"
pass "delegate: auto-detected by module name (no @reventless.delegate attr, compiles)"

echo ""
echo "=== Test: *ExtensionPointMapping filename — open ReventlessInfra.ExtensionPointMapping auto-injected ==="
JS="$DCB/src/ItemExtensionPointMapping.res.mjs"
# PublishEvent is used without explicit open — compiles proves PPX injected the open
pass "EP mapping: compiles using PublishEvent without explicit open (PPX auto-injected)"
assert_js_contains "$JS" 'moduleUrl'                      "EP mapping: moduleUrl injected"
assert_js_contains "$JS" 'let delegateModuleUrl = ' "EP mapping: delegateModuleUrl injected for an inline delegate"
assert_js_contains "$DCB/src/AliasedExtensionPointMapping.res.mjs" 'let delegateModuleUrl = ' \
  "EP mapping: delegateModuleUrl injected for an aliased delegate"
assert_js_contains "$DCB/src/OwnUrlExtensionPointMapping.res.mjs" 'let delegateModuleUrl = "hand-written"' \
  "EP mapping: a hand-written delegateModuleUrl is kept"
assert_js_not_contains "$DCB/src/OwnUrlExtensionPointMapping.res.mjs" 'Delegate.moduleUrl' \
  "EP mapping: no second delegateModuleUrl beside a hand-written one"
# The translation table is read off the arms — no author-written strings.
assert_js_contains "$JS" 'publishedEvents'                "EP mapping: publishedEvents derived"
TABLE=$(node -e '
  const m = require("fs").readFileSync(process.argv[1], "utf8");
  const i = m.indexOf("let publishedEvents = [");
  process.stdout.write(i < 0 ? "" : m.slice(i, m.indexOf("];", i)));
' "$JS")
# Two internal retirements collapsing into one published fact is exactly what a
# consumer joining the two name lists by hand gets wrong.
case "$TABLE" in
  *ItemArchived*ItemDiscontinued*)
    pass "EP mapping: many-to-one arms collapse into one published event" ;;
  *) fail "EP mapping many-to-one" "ItemWithdrawn did not carry both source events" ;;
esac
case "$TABLE" in
  *ItemsBatched*) pass "EP mapping: a fan-out through Array.map is read" ;;
  *) fail "EP mapping fan-out" "ItemsBatched missing from the derived table" ;;
esac
case "$TABLE" in
  *ItemRenamed*) fail "EP mapping swallowed arm" "ItemRenamed should not appear in the table" ;;
  *) pass "EP mapping: an arm that publishes nothing adds no row" ;;
esac
# An edge reachable only through a let-bound name merged in with Array.concat.
# Passed over as data, it would be lost in silence — the one shape where "no
# edge" and "did not look" could read alike.
case "$TABLE" in
  *ItemReplenished*) pass "EP mapping: a let-bound action array merged in is followed" ;;
  *) fail "EP mapping let-bound arm" "ItemReplenished missing — the merged branch was dropped" ;;
esac
# The command direction, off the same file's `mapIncomingCommand`.
assert_js_contains "$JS" 'acceptedCommands'               "EP mapping: acceptedCommands derived"
ACCEPTED=$(node -e '
  const m = require("fs").readFileSync(process.argv[1], "utf8");
  const i = m.indexOf("let acceptedCommands = [");
  process.stdout.write(i < 0 ? "" : m.slice(i, m.indexOf("];", i)));
' "$JS")
case "$ACCEPTED" in
  *PublishItem*AddItem*WithdrawItem*ArchiveItem*)
    pass "EP mapping: each arriving command carries the delegate command it routes to" ;;
  *) fail "EP mapping acceptedCommands" "unexpected derived table: $ACCEPTED" ;;
esac
case "$ACCEPTED" in
  *AuditItem*) fail "EP mapping unrouted command" "AuditItem routes nothing and should add no row" ;;
  *) pass "EP mapping: a command that routes nothing adds no row" ;;
esac

echo ""
echo "=== Test: Phase 8 — slice folder auto-applies dcbTags (no @@reventless.dcbTags needed) ==="
JS="$DCB/src/StateChange/TransferItems.res.mjs"
assert_js_contains "$JS" 'DcbTag'                         "slice folder: DcbTag auto-injected"
# fromId + toId each in command+event = 4 *Id refs; itemIds element in command+event = 2 more
# fromId+toId (x2 types) + productId array elems (x2 types) + itemIds array elems (x2 types)
SLICE_COUNT=$(grep -c 'DcbTag' "$JS" 2>/dev/null || echo 0)
if [ "$SLICE_COUNT" -ge 6 ]; then
  pass "slice folder: *Id scalar, *Id array, *Ids array all annotated (found $SLICE_COUNT)"
else
  fail "slice folder DcbTag count" "expected >=6 for fromId+toId+productId[]+itemIds[], got $SLICE_COUNT"
fi

echo ""
echo "=== Test: slice folder — top-level-only suffix NOT stripped (Plugin retained) ==="
JS="$DCB/src/StateChange/SyncPlugin.res.mjs"
assert_js_contains "$JS" 'let name = "SyncPlugin"'  "Plugin suffix retained inside slice folder"

echo ""
echo "=== Test: readConsistency — StateChangeSlice default is EscalateOnRetry ==="
JS="$DCB/src/StateChange/TransferItems.res.mjs"
assert_js_contains "$JS" 'readConsistency'  "slice: readConsistency binding injected"
assert_js_contains "$JS" 'EscalateOnRetry'  "slice: default readConsistency is EscalateOnRetry"

echo ""
echo "=== Test: readConsistency — @@reventless.consistency(AlwaysStrong) override ==="
JS="$DCB/src/StateChange/ConsistencyStrong.res.mjs"
assert_js_contains     "$JS" 'readConsistency'  "override: readConsistency binding present"
assert_js_contains     "$JS" 'AlwaysStrong'     "override: AlwaysStrong emitted"
assert_js_not_contains "$JS" 'EscalateOnRetry'  "override: default not emitted when overridden"
assert_js_not_contains "$JS" 'consistency'      "override: @@reventless.consistency attribute stripped"

echo ""
echo "=== Test: the legacy StateChangeSlice/ folder spelling still classifies ==="
JS="$DCB/src/StateChangeSlice/LegacyFolderSpelling.res.mjs"
assert_js_contains "$JS" 'readConsistency' "legacy folder: readConsistency binding injected"
assert_js_contains "$JS" 'DcbTag'          "legacy folder: dcbTags auto-enabled"

echo ""
echo "=== Test: readConsistency — NOT injected on an Aggregate (slice-only field) ==="
assert_js_not_contains "$PLUGIN/src/Aggregate/Category.res.mjs" 'readConsistency' \
  "aggregate: readConsistency absent (field is StateChangeSlice-only)"

echo ""
echo "=== Test: @partitionTag injects DcbTag.partition; @noTag suppresses auto-tag ==="
JS="$DCB/src/StateChange/RecordDemand.res.mjs"
assert_js_contains    "$JS" 'partition'  "@partitionTag: DcbTag.partition injected"
assert_js_not_contains "$JS" 'partitionTag' "@partitionTag: field attr stripped"
# orderId ends in Id but has @noTag — should NOT appear as DcbTag.string
# productId has @partitionTag — count of 'partition' refs covers it
# orderId should not produce a 'string' schema beyond the plain S.string
assert_js_not_contains "$JS" 'noDcbTag'  "@noDcbTag: field attr stripped"
# Check orderId is NOT tagged: no DcbTag.string ref for orderId
# (partition ref covers productId; orderId must not add another DcbTag ref)
PARTITION_COUNT=$(grep -c 'DcbTag' "$JS" 2>/dev/null || echo 0)
if [ "$PARTITION_COUNT" -ge 1 ]; then
  pass "@partitionTag: DcbTag referenced in output"
else
  fail "@partitionTag DcbTag count" "expected >=1 DcbTag refs, got $PARTITION_COUNT"
fi
# Verify DcbTag.string is NOT present (orderId was suppressed, productId uses partition)
assert_js_not_contains "$JS" 'DcbTag.string' "@noTag: DcbTag.string absent (orderId suppressed)"

echo ""
echo "=== Test: @crossPartition injects DcbTag.crossPartition ==="
JS="$DCB/src/StateChange/SubscribeStudent.res.mjs"
assert_js_contains     "$JS" 'crossPartition' "@crossPartition: DcbTag.crossPartition injected"
assert_js_not_contains "$JS" 'partitionTag'   "@crossPartition: @partitionTag field attr stripped (courseId)"
# studentId ends in Id but is @crossPartition — must use crossPartition, not plain DcbTag.string
assert_js_contains     "$JS" '.partition'            "@crossPartition: courseId still DcbTag.partition"
assert_js_not_contains "$JS" 'DcbTag.string'         "@crossPartition: studentId uses crossPartition, not string"

echo ""
echo "=== Test: @readWhole marks the cases on the consumedEvent schema ==="
JS="$DCB/src/StateChange/QuoteOrder.res.mjs"
assert_js_contains "$JS" 'readWhole(consumedEventSchema, ' "@readWhole: the schema is shadowed by DcbTag.readWhole"
assert_js_contains "$JS" '"DeliveryFeeSet",' "@readWhole: a marked case is named"
assert_js_contains "$JS" '"TaxRateSet"' "@readWhole: a case is named as it is on the wire (@as)"

echo ""
echo "=== Test: @noDcbTag suppresses auto-tagging on *Id field ==="
JS="$DCB/src/StateChange/OrderPlacement.res.mjs"
assert_js_not_contains "$JS" 'noDcbTag'  "@noDcbTag: annotation stripped from output"
# customerId ends in Id but has @noDcbTag — must not produce a DcbTag.string ref
# orderId has @partitionTag — produces a DcbTag.partition ref
assert_js_contains    "$JS" 'DcbTag'     "@noDcbTag: orderId still tagged via @partitionTag"
assert_js_not_contains "$JS" 'DcbTag.string' "@noDcbTag: customerId NOT tagged (suppressed)"

echo ""
echo "=== Test: @dcbTag injects DcbTag.string on non-*Id field ==="
JS="$DCB/src/SkuCatalog.res.mjs"
assert_js_contains    "$JS" 'DcbTag'    "@dcbTag: DcbTag referenced for non-*Id field"
assert_js_contains    "$JS" 'DcbTag$Reventless.declared' "@dcbTag: tag marked as declared"
assert_js_not_contains "$JS" 'dcbTag'   "@dcbTag: field attr stripped"

echo ""
echo "=== Test: a pinned name is the name every pass uses ==="
schemas_of() { sed -n '/^let eventSchema/,/^let errorSchema/p' "$1"; }
PINNED_SCHEMAS=$(schemas_of "$DCB/src/StateChange/ListPinned.res.mjs")
if [ -n "$PINNED_SCHEMAS" ] && [ "$PINNED_SCHEMAS" = "$(schemas_of "$DCB/src/StateChange/ListUnpinned.res.mjs")" ]; then
  pass "pinned fields and case give the schemas of the old names (tags, list key, @pii subject)"
else
  fail "pinned names" "the schemas differ from the unpinned event's"
fi

echo ""
echo "=== Test: *Ids: array<string> auto-singularises tag key via stringForKey ==="
JS="$DCB/src/StateChange/TransferItems.res.mjs"
# itemIds should be tagged via DcbTag.stringForKey(~key="itemId")
assert_js_contains "$JS" 'stringForKey' "*Ids array: stringForKey constructor emitted"
assert_js_contains "$JS" '"itemId"'      "*Ids array: singularised key 'itemId' present in output"

echo ""
echo "=== Test: @ref composes with DCB tag — scalar field-name key, plural *Ids singularised, @noDcbTag drops tag ==="
JS="$DCB/src/StateChange/OrderPicker.res.mjs"
assert_js_contains     "$JS" 'Reference'           "@ref: Reference module referenced in output"
assert_js_contains     "$JS" '"AvailableProducts"' "@ref: array ref entity 'AvailableProducts' present"
# productIds is a plural *Ids array — its DCB tag key MUST be singularised to
# productId so it correlates with singular-named producer events (the bug fix).
assert_js_contains     "$JS" '"productId"'          "@ref: plural *Ids array singularised to tag key 'productId'"
assert_js_not_contains "$JS" '"productIds"'         "@ref: plural field name NOT used as tag key"
assert_js_contains     "$JS" '"Customer"'           "@ref: scalar ref entity 'Customer' present"
# warehouseIds is @ref + @noDcbTag → toWithoutDcbTag, no DCB tag, no key override
assert_js_contains     "$JS" 'toWithoutDcbTag'      "@ref + @noDcbTag: toWithoutDcbTag emitted (no DCB tag)"
assert_js_not_contains "$JS" '"warehouseId"'        "@ref + @noDcbTag: no tag key emitted for warehouseIds"
assert_js_not_contains "$JS" 'noDcbTag'             "@ref: @noDcbTag field attr stripped"
# @dcbTag("k") beside @ref: the reference pass runs first and the explicit-tag pass
# skips a field it already marked, so the key has to be passed through @ref.
assert_js_contains     "$JS" 'Reference$Reventless.to_(undefined, "shopper", "Customer")' \
  "@ref + @dcbTag(key): the explicit key survives on a scalar"
assert_js_contains     "$JS" 'Reference$Reventless.to_(undefined, "sku", "AvailableProducts")' \
  "@ref + @dcbTag(key): the explicit key survives on an array"

echo ""
echo "=== Test: @owner composes with the DCB passes instead of replacing them ==="
JS="$DCB/src/StateChange/OwnedOrder.res.mjs"
# The whole point of running last: an owner field keeps whatever schema it would
# otherwise have had. If this pass ran early, the auto-*Id tagger would skip the
# field (it skips anything already carrying @s.matches) and customerId would
# lose its tag silently — a decision read that misses events, reported by nobody.
assert_js_contains "$JS" 'Owner$Reventless.mark(DcbTag$Reventless.string)' \
  "@owner + auto-*Id: DCB tag survives the marker"
assert_js_contains "$JS" 'DcbTag$Reventless.partition' \
  "@owner sibling: @partitionTag unaffected"
assert_js_contains "$JS" 'Owner$Reventless.mark(Reference$Reventless.to_' \
  "@owner + @ref: reference survives the marker"
assert_js_contains "$JS" '"Seller"' \
  "@owner + @ref: reference target still reaches the codec"
# agentId is @noDcbTag + @owner: nothing else claimed the field, so the bare
# constructor lands rather than a wrap of something.
assert_js_contains "$JS" 'agentId: s.m(Owner$Reventless.string)' \
  "@owner + @noDcbTag: bare Owner.string emitted"
# The optional form needs no separate constructor — sury wraps the annotated
# inner schema itself, and Owner.isFieldOwner looks through that wrapper.
assert_js_contains "$JS" 'onBehalfOf: s.m(Sury.$option(Owner$Reventless.string))' \
  "@owner on f?: string — marker lands inside the option wrapper"
assert_js_not_contains "$JS" 'noDcbTag' "@owner: @noDcbTag field attr stripped"

echo ""
echo "=== Test: @issued, @dcbTag, @crossPartition and @partitionTag on a reference code ==="
JS="$DCB/src/StateChange/IssuedCode.res.mjs"
assert_js_contains "$JS" 'chargingToken: s.m(ReferenceCode$Reventless.issued)' \
  "@issued: the issued schema on the making command's field"
assert_js_contains "$JS" 'DcbTag$Reventless.markDeclared(ReferenceCode$Reventless.schema)' \
  "@dcbTag on ReferenceCode.t: the tag composes onto the code's schema"
assert_js_contains "$JS" 'DcbTag$Reventless.markCrossPartition(ReferenceCode$Reventless.schema)' \
  "@crossPartition on ReferenceCode.t: the marker composes onto the code's schema"
assert_js_not_contains "$JS" 'crossPartition' "@crossPartition on ReferenceCode.t: field attr stripped"
assert_js_contains "$JS" 'voucherCode: s.m(DcbTag$Reventless.markPartition(ReferenceCode$Reventless.schema))' \
  "@partitionTag on ReferenceCode.t: the marker composes onto the code's schema"
assert_js_not_contains "$JS" 'partitionTag' "@partitionTag on ReferenceCode.t: field attr stripped"

echo ""
echo "=== Test: a declared text value marked @reventless.text ==="
JS="$DCB/src/StateChange/DeclaredText.res.mjs"
assert_js_contains "$JS" 'siteCode: s.m(DcbTag$Reventless.markPartition(SiteCode$TestDcb.schema))' \
  "@partitionTag on a declared text value: the marker composes onto the value's schema"
assert_js_contains "$JS" 'toSite: s.m(DcbTag$Reventless.markCrossPartition(SiteCode$TestDcb.schema))' \
  "@crossPartition on a declared text value: the marker composes onto the value's schema"
assert_js_contains "$JS" 'fromSite: s.m(SiteCode$TestDcb.schema)' \
  "without @reventless.text the ppx does not know the value is text"

echo ""
echo "=== Test: @sourceAddress, @userAgent, @sentAt and @pageLanguage ==="
JS="$DCB/src/StateChange/RequestOrigin.res.mjs"
assert_js_contains "$JS" 'givenFrom: s.m(RequestOrigin$Reventless.sourceAddress)' \
  "@sourceAddress: the marker on a required field"
assert_js_contains "$JS" 'RequestOrigin$Reventless.userAgent' \
  "@userAgent: the marker on an optional field"
assert_js_contains "$JS" 'RequestOrigin$Reventless.sentAt' \
  "@sentAt: the marker on a DateTime.t field"
assert_js_contains "$JS" 'shownIn: s.m(RequestOrigin$Reventless.pageLanguage)' \
  "@pageLanguage: the marker on a Language.t field"

echo ""
echo "=== Test: @dcbTag(\"key\") payload form — scalar and array<string> ==="
JS="$DCB/src/SkuRemap.res.mjs"
assert_js_contains "$JS" 'declaredForKey' "@dcbTag(key): declaredForKey constructor emitted"
assert_js_contains "$JS" '"productSku"'  "@dcbTag(key): scalar override key 'productSku' present"
assert_js_contains "$JS" '"productId"'   "@dcbTag(key): array override key 'productId' present"
assert_js_not_contains "$JS" 'dcbTag'    "@dcbTag(key): field attr stripped"

echo ""
echo "=== Test: slice folder — slice-layer suffix View still stripped ==="
JS="$PLUGIN/src/StateView/ProductsView.res.mjs"
assert_js_contains "$JS" 'let name = "Products"'  "View suffix still stripped inside slice folder"

echo ""
echo "=== Test: @subId on ReadModel → subIdConfig with direct accessor ==="
JS="$PLUGIN/src/ReadModel/VersionedReadModel.res.mjs"
assert_js_contains "$JS" 'subIdConfig'             "@subId: subIdConfig generated"
assert_js_contains "$JS" 'subIdField'              "@subId: subIdField present in config"
assert_js_contains "$JS" '"version"'               "@subId: field name 'version' in config"
assert_js_contains "$JS" 'getSubId'                "@subId: getSubId accessor generated"
assert_js_not_contains "$JS" '@subId'               "@subId: annotation stripped from output"
assert_js_contains "$JS" 'stateAnnotationsId'      "@subId: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'subIds: \["version"\]'   "@subId: 'version' recorded in subIds array"

echo ""
echo "=== Test: @compositeSubId → subIdConfig with composite accessor ==="
JS="$PLUGIN/src/ReadModel/CompositeReadModel.res.mjs"
assert_js_contains "$JS" 'subIdConfig'             "@compositeSubId: subIdConfig generated"
assert_js_contains "$JS" '"_subId"'                "@compositeSubId: subIdField = '_subId'"
assert_js_contains "$JS" 'getSubId'                "@compositeSubId: getSubId accessor generated"
assert_js_not_contains "$JS" '@compositeSubId'     "@compositeSubId: annotation stripped from output"
assert_js_contains "$JS" 'stateAnnotationsId'      "@compositeSubId: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'compositeSubIds:'        "@compositeSubId: compositeSubIds key present in metadata"

echo ""
echo "=== Test: @compositeSubId with custom sep ==="
JS="$PLUGIN/src/ReadModel/CustomSepReadModel.res.mjs"
assert_js_contains "$JS" 'subIdConfig'             "@compositeSubId(sep): subIdConfig generated"
assert_js_contains "$JS" '"_subId"'                "@compositeSubId(sep): subIdField = '_subId'"
assert_js_contains "$JS" '":"'                     "@compositeSubId(sep): custom separator ':' in output"

echo ""
echo "=== Test: no sub-ID annotation → subIdConfig = None ==="
JS="$PLUGIN/src/ReadModel/ProductsReadModel.res.mjs"
assert_js_not_contains "$JS" 'getSubId'            "no annotation: no getSubId"
# subIdConfig should be undefined (None compiles to undefined)
assert_js_contains "$JS" 'subIdConfig'             "no annotation: subIdConfig still defined"

echo ""
echo "=== Test: StateViewSlice with @subId ==="
JS="$PLUGIN/src/StateView/TimelineView.res.mjs"
assert_js_contains "$JS" 'subIdConfig'             "SV @subId: subIdConfig generated"
assert_js_contains "$JS" '"timestamp"'             "SV @subId: field name 'timestamp' in config"
assert_js_contains "$JS" 'getSubId'                "SV @subId: getSubId accessor generated"
assert_js_contains "$JS" 'let name = "Timeline"'   "SV @subId: View suffix stripped"
assert_js_not_contains "$JS" 'config()'            "SV @subId: no ReadModel config injected"
assert_js_not_contains "$JS" 'Reventless_Projection' "SV @subId: Projection auto-opened, no qualified refs"

echo ""
echo "=== Test: StateViewSlice without @subId → subIdConfig = None ==="
JS="$PLUGIN/src/StateView/SimpleView.res.mjs"
assert_js_contains "$JS" 'subIdConfig'             "SV no annotation: subIdConfig defined"
assert_js_not_contains "$JS" 'getSubId'            "SV no annotation: no getSubId"
assert_js_contains "$JS" 'let name = "Simple"'     "SV no annotation: View suffix stripped"
assert_js_not_contains "$JS" 'config()'            "SV no annotation: no ReadModel config injected"
assert_js_not_contains "$JS" 'Reventless_Projection' "SV no annotation: Projection auto-opened, no qualified refs"

echo ""
echo "=== Test: standalone @index → standalone index entry ==="
JS="$PLUGIN/src/ReadModel/IndexedReadModel.res.mjs"
assert_js_contains "$JS" 'config'                  "@index: config generated"
assert_js_contains "$JS" '"category"'              "@index: field name as index name"
assert_js_contains "$JS" '"S"'                     "@index: type_ inferred as S for string"
assert_js_contains "$JS" '"ALL"'                   "@index: projectionType ALL"
assert_js_not_contains "$JS" 'Reventless_ReadModel.index' "@index: not a field access (annotation stripped)"
assert_js_contains "$JS" 'stateAnnotationsId'      "@index: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'indexes:'                "@index: indexes key present in metadata"

echo ""
echo "=== Test: named @index + @indexSubId → index with pk + sk ==="
JS="$PLUGIN/src/ReadModel/OwnerReadModel.res.mjs"
assert_js_contains "$JS" '"byOwner"'               "@index(name): index name in config"
assert_js_contains "$JS" '"ownerId"'               "@index(name): idField = ownerId"
assert_js_contains "$JS" '"createdAt"'             "@indexSubId: subIdField = createdAt"
assert_js_not_contains "$JS" 'indexSubId'          "@indexSubId: annotation stripped"
assert_js_contains "$JS" 'indexes:'                "@index(name): indexes key present in metadata"

echo ""
echo "=== Test: no @index → config() with no indexes ==="
JS="$PLUGIN/src/ReadModel/ProductsReadModel.res.mjs"
assert_js_contains "$JS" 'config'                  "no @index: config still generated"
assert_js_not_contains "$JS" 'stateAnnotationsId'  "no annotations: stateAnnotations metadata absent"

echo ""
echo "=== Test: @id on ReadModel → makeId with direct accessor ==="
JS="$PLUGIN/src/ReadModel/EntityReadModel.res.mjs"
assert_js_contains "$JS" 'makeId'                    "@id: makeId generated"
assert_js_contains "$JS" 'entityId'                  "@id: field name in accessor"
assert_js_not_contains "$JS" '@id'                    "@id: annotation stripped from output"
assert_js_contains "$JS" 'stateAnnotationsId'        "@id: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'ids: \["entityId"\]'       "@id: 'entityId' recorded in ids array"
assert_js_contains "$JS" 'compositeIds: \[\]'        "@id: empty compositeIds array"

echo ""
echo "=== Test: @compositeId on ReadModel → makeId with composite accessor ==="
JS="$PLUGIN/src/ReadModel/CompositeKeyReadModel.res.mjs"
assert_js_contains "$JS" 'makeId'                    "@compositeId: makeId generated"
assert_js_contains "$JS" 'environment'               "@compositeId: first field in accessor"
assert_js_contains "$JS" 'platformName'              "@compositeId: second field in accessor"
assert_js_not_contains "$JS" '@compositeId'           "@compositeId: annotation stripped from output"
assert_js_contains "$JS" 'stateAnnotationsId'        "@compositeId: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'compositeIds:'             "@compositeId: compositeIds key present in metadata"

echo ""
echo "=== Test: @compositeId with custom sep ==="
JS="$PLUGIN/src/ReadModel/CustomIdSepReadModel.res.mjs"
assert_js_contains "$JS" 'makeId'                    "@compositeId(sep): makeId generated"
assert_js_contains "$JS" '":"'                       "@compositeId(sep): custom separator ':' in output"

echo ""
echo "=== Test: composite @index pk → synthetic _name_pk + pkFields ==="
JS="$PLUGIN/src/ReadModel/CompositePkIndexReadModel.res.mjs"
assert_js_contains "$JS" '"_byRegion_pk"'             "@index composite pk: synthetic idField name"
assert_js_contains "$JS" '"countryId"'                "@index composite pk: first source field in pkFields"
assert_js_contains "$JS" '"regionId"'                 "@index composite pk: second source field in pkFields"

echo ""
echo "=== Test: composite @indexSubId sk → synthetic _name_sk + skFields ==="
JS="$PLUGIN/src/ReadModel/CompositeSkIndexReadModel.res.mjs"
assert_js_contains "$JS" '"_byDate_sk"'               "@indexSubId composite sk: synthetic subIdField name"
assert_js_contains "$JS" '"year"'                     "@indexSubId composite sk: first source field in skFields"
assert_js_contains "$JS" '"month"'                    "@indexSubId composite sk: second source field in skFields"

echo ""
echo "=== Test: @index with KEYS_ONLY projection ==="
JS="$PLUGIN/src/ReadModel/KeysOnlyIndexReadModel.res.mjs"
assert_js_contains "$JS" '"byCategory"'              "@index(KEYS_ONLY): index name in config"
assert_js_contains "$JS" '"KEYS_ONLY"'               "@index(KEYS_ONLY): KEYS_ONLY value in output"
assert_js_not_contains "$JS" '"ALL"'                 "@index(KEYS_ONLY): ALL not present"

echo ""
echo "=== Test: @index with authorization (group + authTable) ==="
JS="$PLUGIN/src/ReadModel/AuthIndexReadModel.res.mjs"
assert_js_contains "$JS" '"byOwner"'                 "@index(auth): index name in config"
assert_js_contains "$JS" '"Admins"'                  "@index(auth): group in authorization"
assert_js_contains "$JS" '"AuthTable"'               "@index(auth): tableName in authorization"

echo ""
echo "=== Test: @index with INCLUDE projection ==="
JS="$PLUGIN/src/ReadModel/IncludeIndexReadModel.res.mjs"
assert_js_contains "$JS" '"byTag"'                   "@index(INCLUDE): index name in config"
assert_js_contains "$JS" '"id"'                      "@index(INCLUDE): first included field"
assert_js_contains "$JS" '"name"'                    "@index(INCLUDE): second included field"

echo ""
echo "=== Test: @resolves → idResolverConfig generated ==="
JS="$PLUGIN/src/ReadModel/ResolvedReadModel.res.mjs"
assert_js_contains "$JS" '"Orders"'                  "@resolves: tableName in config"
assert_js_contains "$JS" '"order"'                   "@resolves: resolvedField in config"
assert_js_contains "$JS" '"orderId"'                 "@resolves: idField in source config"
assert_js_not_contains "$JS" 'resolves'              "@resolves: annotation stripped"

echo ""
echo "=== Test: @resolves with ~via → Index target ==="
JS="$PLUGIN/src/ReadModel/IndexResolvedReadModel.res.mjs"
assert_js_contains "$JS" '"byOwner"'                 "@resolves via: index name in target"
assert_js_contains "$JS" '"Products"'                "@resolves via: tableName in config"
assert_js_contains "$JS" '"productId"'               "@resolves via: idField in source config"

echo ""
echo "=== Test: @resolvesMany → idsResolverConfig generated ==="
JS="$PLUGIN/src/ReadModel/MultiResolvedReadModel.res.mjs"
assert_js_contains "$JS" '"Tags"'                    "@resolvesMany: tableName in config"
assert_js_contains "$JS" '"tags"'                    "@resolvesMany: resolvedField in config"
assert_js_contains "$JS" '"tagIds"'                  "@resolvesMany: idsField in source config"
assert_js_not_contains "$JS" 'resolvesMany'          "@resolvesMany: annotation stripped"

echo ""
echo "=== Test: @compositeId + @resolves on same type → both outputs independent ==="
JS="$PLUGIN/src/ReadModel/CompositeKeyResolvedReadModel.res.mjs"
assert_js_contains "$JS" 'tenantId'                  "@compositeId+@resolves: tenantId in makeId"
assert_js_contains "$JS" 'productId'                 "@compositeId+@resolves: productId in makeId"
assert_js_contains "$JS" '"Orders"'                  "@compositeId+@resolves: tableName in resolver config"
assert_js_contains "$JS" '"orderId"'                 "@compositeId+@resolves: idField in resolver source"
assert_js_not_contains "$JS" '@compositeId'          "@compositeId+@resolves: @compositeId annotation stripped"
assert_js_not_contains "$JS" '@resolves'             "@compositeId+@resolves: @resolves annotation stripped"

echo ""
echo "=== Test: @hidden + @summary → metadata fields populated ==="
JS="$PLUGIN/src/ReadModel/VisibilityReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'      "@hidden/@summary: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'hidden: \["deploymentId"\]' "@hidden: 'deploymentId' recorded in hidden array"
assert_js_contains "$JS" 'summary: \["pluginName"\]'  "@summary: 'pluginName' recorded in summary array"
assert_js_not_contains "$JS" '@hidden'              "@hidden: annotation stripped from output"
assert_js_not_contains "$JS" '@summary'             "@summary: annotation stripped from output"

echo ""
echo "=== Test: @scan + @scanSort → metadata fields populated ==="
JS="$PLUGIN/src/ReadModel/ScanReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'        "@scan/@scanSort: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'scan: \["status"\]'        "@scan: 'status' recorded in scan array"
assert_js_contains "$JS" 'scanSort: \["name"\]'      "@scanSort: 'name' recorded in scanSort array"
assert_js_not_contains "$JS" '@scan'                 "@scan: annotation stripped from output"
assert_js_not_contains "$JS" '@scanSort'             "@scanSort: annotation stripped from output"

echo ""
echo "=== Test: @groupBy → metadata field populated ==="
JS="$PLUGIN/src/ReadModel/GroupByReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'        "@groupBy: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'groupBy: "kind"'           "@groupBy: 'kind' recorded in groupBy field"
assert_js_not_contains "$JS" '@groupBy'              "@groupBy: annotation stripped from output"

echo ""
echo "=== Test: a union state field is named on its schema ==="
JS="$PLUGIN/src/ReadModel/UnionReadModel.res.mjs"
# `Test` from the namespace, `Union` from the filename minus its `ReadModel`
# suffix — the same spec name every other injection here is derived from.
assert_js_contains "$JS" 'TaggedUnion.*named("Test_UnionGeolocation"' \
  "union: schema shadowed with <Plugin>_<Spec><Type>"
# The shadow has to be what `type state` closes over — a binding emitted after
# the state record would name a union nothing is using.
assert_js_contains "$JS" 'geolocation: s.m(geolocationSchema\$1)' \
  "union: the state field uses the named schema"
assert_js_not_contains "$JS" 'accountStatusSchema\$1' \
  "union: the enum beside it is left alone"

echo ""
echo "=== Test: an optional union and an array of them are named too ==="
JS="$PLUGIN/src/ReadModel/UnionWrappedReadModel.res.mjs"
assert_js_contains "$JS" 'TaggedUnion.*named("Test_UnionWrappedOutcome"' \
  "union: named through option<> and array<>"
assert_js_contains "$JS" 'outcome: s.m(Sury.\$option(outcomeSchema\$1))' \
  "union: option field uses the named schema"
assert_js_contains "$JS" 'attempts: s.m(Sury.array(outcomeSchema\$1))' \
  "union: array field uses the named schema"

echo ""
echo "=== Test: @lifecycle → metadata field populated ==="
JS="$PLUGIN/src/ReadModel/LifecycleReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'        "@lifecycle: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'lifecycle: "phase"'        "@lifecycle: 'phase' recorded in lifecycle field"
assert_js_not_contains "$JS" '@lifecycle'            "@lifecycle: annotation stripped from output"

echo ""
echo "=== Test: @trail → the opted-in states in the metadata ==="
JS="$PLUGIN/src/ReadModel/TrailIndexReadModel.res.mjs"
assert_js_contains "$JS" 'trailIndex: \['           "@trail: trailIndex recorded"
assert_js_contains "$JS" '"Placed"'                  "@trail: first state recorded"
assert_js_contains "$JS" '"Shipped"'                 "@trail: second state recorded"
assert_js_not_contains "$JS" '@trail'                "@trail: annotation stripped from output"
JS="$PLUGIN/src/ReadModel/TrailLifecycleIndexReadModel.res.mjs"
assert_js_contains "$JS" 'trailIndex: \[\]'         "@trail({index: true}): the lifecycle index alone"

echo ""
echo "=== Test: @retired on a state → the set in the metadata ==="
JS="$PLUGIN/src/ReadModel/RetiredStateReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'         "@retired(state): metadata emitted"
assert_js_contains "$JS" 'field: "accountStatus"'     "@retired(state): field recorded"
assert_js_contains "$JS" 'values: \["Deactivated"\]'  "@retired(state): named state recorded as a one-element set"
assert_js_contains "$JS" 'lifecycle: "accountStatus"' "@retired(state): pairs with @lifecycle"
assert_js_not_contains "$JS" '@retired'               "@retired(state): annotation stripped"

echo ""
echo "=== Test: @retired on a constructor → the field that holds it ==="
# The marker is on a type and the schema entry is on a field; the correlation
# pass is what joins them, with no annotation on the field at all.
JS="$PLUGIN/src/ReadModel/RetiredCtorReadModel.res.mjs"
assert_js_contains "$JS" 'field: "accountStatus"'     "@retired ctor: correlated to the field holding the enum"
assert_js_contains "$JS" 'values: \["Deactivated"\]'  "@retired ctor: one retired state recorded"
assert_js_contains "$JS" 'lifecycle: "accountStatus"' "@retired ctor: pairs with @lifecycle"
assert_js_not_contains "$JS" '@retired'               "@retired ctor: attribute stripped from the constructor"

echo ""
echo "=== Test: two @retired constructors → both states ==="
JS="$PLUGIN/src/ReadModel/RetiredStatesReadModel.res.mjs"
assert_js_contains "$JS" 'field: "shelfStatus"'  "@retired ×2: field recorded"
# A multi-element array is emitted one entry per line, so the members are matched
# individually rather than as one bracketed literal (which is how the one-state
# case above can be, and is).
assert_js_contains "$JS" '"Archived"'            "@retired ×2: first state recorded"
assert_js_contains "$JS" '"Discontinued"'        "@retired ×2: second state recorded"
assert_js_not_contains "$JS" '@retired'          "@retired ×2: attributes stripped"

echo ""
echo "=== Test: @retired → metadata field populated ==="
JS="$PLUGIN/src/ReadModel/RetiredReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'        "@retired: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'field: "deactivated"'      "@retired: 'deactivated' recorded as the retired field"
assert_js_contains "$JS" 'showWhenFalse: false'      "@retired: showWhenFalse defaults to false"
assert_js_not_contains "$JS" '@retired'              "@retired: annotation stripped from output"

JS="$PLUGIN/src/ReadModel/RetiredLabelledReadModel.res.mjs"
assert_js_contains "$JS" 'field: "archived"'         "@retired: record payload names the field"
assert_js_contains "$JS" 'label: "Archived"'         "@retired: record payload carries the label"
assert_js_contains "$JS" 'showWhenFalse: true'       "@retired: record payload carries showWhenFalse"

echo ""
echo "=== Test: @namedWhenRetired → carried on the retirement it is about ==="
JS="$PLUGIN/src/ReadModel/NamedWhenRetiredReadModel.res.mjs"
assert_js_contains "$JS" 'namedWhenRetired: true'  "@namedWhenRetired: recorded on the retirement"
assert_js_contains "$JS" 'field: "shelfStatus"'    "@namedWhenRetired: rides the record's own retirement"
assert_js_not_contains "$JS" '@namedWhenRetired'   "@namedWhenRetired: attribute stripped from output"

# The default every record said before the opt-in existed, and still says.
JS="$PLUGIN/src/ReadModel/RetiredReadModel.res.mjs"
assert_js_contains "$JS" 'namedWhenRetired: false' "@retired without the opt-in: the archive stays shut"

echo ""
echo "=== Test: @drillTarget + @collapsed → metadata fields populated ==="
JS="$PLUGIN/src/ReadModel/DrillReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId'              "@drillTarget/@collapsed: stateAnnotations metadata emitted"
assert_js_contains "$JS" 'drillTargets:'                   "@drillTarget: drillTargets key present in metadata"
assert_js_contains "$JS" 'drillTargetKeys:'                "@drillTarget: drillTargetKeys key present in metadata"
assert_js_contains "$JS" '"components"'                    "@drillTarget short form: 'components' field name recorded"
assert_js_contains "$JS" '"componentsByKey"'               "@drillTarget record form: 'componentsByKey' field name recorded"
assert_js_contains "$JS" '"ResourceInventory"'             "@drillTarget: slice name 'ResourceInventory' recorded"
assert_js_contains "$JS" '"kind/name"'                     "@drillTarget(key): 'kind/name' key path recorded"
assert_js_contains "$JS" 'collapsed: \["primaryResource"\]' "@collapsed: 'primaryResource' recorded in collapsed array"
assert_js_not_contains "$JS" '@drillTarget'                "@drillTarget: annotation stripped from output"
assert_js_not_contains "$JS" '@collapsed'                  "@collapsed: annotation stripped from output"

echo ""
echo "=== Test: @@reventless.projection (split-form StateViewSlice) ==="
JS="$PLUGIN/src/StateView/SplitView_Projection.res.mjs"
assert_js_contains "$JS" 'StateView/SplitView_Projection.res.mjs' "projection moduleUrl"
# open Spec + module Spec are compile-time only — successful compile proves
# they were injected (the project body references `consumedEvent` and `Set`
# which are only in scope after `open SplitView` and `open Reventless.Projection`)
pass "projection compiles (open Spec + module Spec injected; _Projection suffix stripped from filename)"
JS="$PLUGIN/src/StateView/SplitView.res.mjs"
assert_js_contains "$JS" 'let Id'                         "a StateView spec gets a default row key Id"
assert_js_not_contains "$JS" 'let Key'                     "a StateView spec gets no Key"
pass "SplitViewCheck compiles (the injected Id is the only one, and a plain string)"

echo ""
echo "=== Test: @@reventless.projection(Spec) explicit name ==="
JS="$PLUGIN/src/StateView/AltProjection.res.mjs"
assert_js_contains "$JS" 'StateView/AltProjection.res.mjs' "explicit-spec projection moduleUrl"
pass "projection with explicit Spec module name compiles"

echo ""
echo "=== Test: @@reventless.automation (split-form AutomationSlice) ==="
JS="$PLUGIN/src/Automation/Sweep_Automation.res.mjs"
assert_js_contains "$JS" 'Automation/Sweep_Automation.res.mjs' "automation moduleUrl"
pass "automation compiles (open Spec + module Spec injected; _Automation suffix stripped)"

echo ""
echo "=== Test: @@reventless.translation (split-form InboundTranslationSlice) ==="
JS="$PLUGIN/src/InboundTranslation/Hook_Translation.res.mjs"
assert_js_contains "$JS" 'InboundTranslation/Hook_Translation.res.mjs' "inbound translation moduleUrl"
assert_js_contains "$PLUGIN/src/InboundTranslation/Hook.res.mjs" '^let endpoint;' \
  "inbound spec: endpoint = None injected when it declares none"
JS="$PLUGIN/src/InboundTranslation/Relay.res.mjs"
assert_js_contains "$JS" 'markNoApi' "inbound spec: @noApi on a record input marks its schema"
assert_js_contains "$JS" 'relayId' "inbound spec: @noApi on a record input keeps its fields"
assert_js_contains "$JS" '"relay"' "inbound spec: a declared endpoint is kept"
assert_js_not_contains "$JS" '^let endpoint;' "inbound spec: a declared endpoint is not replaced by None"
pass "inbound translation compiles (sync translate function)"

echo ""
echo "=== Test: @@reventless.translation (split-form OutboundTranslationSlice) ==="
JS="$PLUGIN/src/OutboundTranslation/Notify_Translation.res.mjs"
assert_js_contains "$JS" 'OutboundTranslation/Notify_Translation.res.mjs' "outbound translation moduleUrl"
pass "outbound translation compiles (sync collect + async translate)"

echo ""
echo "=== Test: @@reventless.mappings (ReadModel/<Stem>_Projections.res) ==="
JS="$PLUGIN/src/ReadModel/MirrorReadModel_Projections.res.mjs"
assert_js_contains "$JS" 'ReadModel/MirrorReadModel_Projections.res.mjs' "mappings (RM): moduleUrl injected"
pass "mappings (RM): file compiles — open Reventless.Projection + module Target/M/Mapping injected"

echo ""
echo "=== Test: @@reventless.mappings (Aggregate/<Stem>_Mappings.res) ==="
JS="$PLUGIN/src/Aggregate/Echo_Mappings.res.mjs"
assert_js_contains "$JS" 'Aggregate/Echo_Mappings.res.mjs' "mappings (Aggr): moduleUrl injected"
pass "mappings (Aggr): file compiles — open Reventless.EventMapping + module Target/M/Mapping + counter=None injected"

echo ""
echo "=== Test: @@reventless.mappings — DCB Source module scan injects module Id + dcbTags ==="
JS="$PLUGIN/src/ReadModel/SourceScanReadModel_Projections.res.mjs"
assert_js_contains "$JS" 'DcbTag' "Source scan: DcbTag referenced in inner Source module"

echo ""
echo "=== Test: @@reventless.automation (merged form — Mappings.Make wrapper auto-injected) ==="
JS="$PLUGIN/src/Automation/MergedAutomation_Automation.res.mjs"
assert_js_contains "$JS" 'Automation/MergedAutomation_Automation.res.mjs' "merged automation: moduleUrl injected"
assert_js_contains "$JS" 'function process(id, item, param)' "merged automation: process given a ~now it does not take"
assert_js_contains "$JS" 'function onExhausted(_id, _item, param)' "merged automation: onExhausted given a ~lastError it does not take"
JS="$PLUGIN/src/Automation/NowAware_Automation.res.mjs"
assert_js_contains "$JS" 'function process(id, item, now)' "automation: a process taking ~now keeps its own"
assert_js_contains "$JS" 'now >= item.dueAt' "automation: a process taking ~now reads it"
assert_js_contains "$JS" 'function onExhausted(id, _item, lastError)' "automation: an onExhausted taking ~lastError keeps its own"
JS="$PLUGIN/src/Automation/NowAware.res.mjs"
assert_js_contains "$JS" '^let schedule;' "automation spec: schedule = None injected when it declares none"
assert_js_contains "$JS" 'DcbTag' "merged automation: inner DCB Source got dcbTags"
JS="$PLUGIN/src/Automation/MergedAutomation_Automation.res.mjs"
assert_js_contains "$JS" 'reschedule' "merged automation: a mapping without reschedule is given one"
assert_js_contains "$JS" 'function openUntil' "merged automation: openUntil given when it declares none"
assert_js_contains "$JS" '^let worksThrough;' "merged automation: worksThrough = None when it works through no view"
JS="$PLUGIN/src/Automation/SaleRows_Automation.res.mjs"
assert_js_contains "$JS" 'view: ' "rows automation: worksThrough names the view of module Rows"
assert_js_contains "$JS" 'rowSchema: ' "rows automation: worksThrough carries the row schema of module Rows"
assert_js_contains "$JS" 'rowsWhere: rowsWhere' "rows automation: worksThrough carries rowsWhere"
assert_js_contains "$JS" 'function processRows(_id, item, rows, param)' "rows automation: processRows given a ~now it does not take"
assert_js_contains "$JS" 'function process(' "rows automation: process is a stub"
pass "merged automation: file compiles with one Mapping.Make + let mappings + process (Mappings.Make wrapper auto-injected)"

echo ""
echo "=== Test: @@reventless.extension (Extension/<Name>_Extension.res — Delegate auto-transformed) ==="
JS="$DCB/src/Extension/Demo_Extension.res.mjs"
assert_js_contains "$JS" 'Extension/Demo_Extension.res.mjs' "extension: moduleUrl injected"
assert_js_contains "$JS" 'DcbTag' "extension: inner Mapping.Delegate got dcbTags + module Id"
assert_js_contains "$JS" 'delegateModuleUrl' "extension: Mapping.delegateModuleUrl injected (lets the runtime dynamic-import the Delegate spec)"
# The subscriber's half of the table, read off `mapIncomingEvent`'s arms.
assert_js_contains "$JS" 'handledEvents' "extension: handledEvents derived"
HANDLED=$(node -e '
  const m = require("fs").readFileSync(process.argv[1], "utf8");
  const i = m.indexOf("let handledEvents = [");
  process.stdout.write(i < 0 ? "" : m.slice(i, m.indexOf("];", i)));
' "$JS")
case "$HANDLED" in
  *DemoPublished*SyncDemo*DemoWithdrawn*DropDemo*)
    pass "extension: each published event carries the command it routes to" ;;
  *) fail "extension handledEvents" "unexpected derived table: $HANDLED" ;;
esac
# The command direction, off the same Mapping's `mapOutgoingEvent`.
assert_js_contains "$JS" 'issuedCommands' "extension: issuedCommands derived"
ISSUED=$(node -e '
  const m = require("fs").readFileSync(process.argv[1], "utf8");
  const i = m.indexOf("let issuedCommands = [");
  process.stdout.write(i < 0 ? "" : m.slice(i, m.indexOf("];", i)));
' "$JS")
case "$ISSUED" in
  *AckDemo*DemoEvent*)
    pass "extension: a command sent back to the port carries the event producing it" ;;
  *) fail "extension issuedCommands" "unexpected derived table: $ISSUED" ;;
esac

echo ""
echo "=== Test: @@reventless.task (Task/<Name>.res — name + open + moduleUrl) ==="
JS="$PLUGIN/src/Task/CleanupJob.res.mjs"
assert_js_contains "$JS" 'let name = "CleanupJob"' "task: name derived from filename"
assert_js_contains "$JS" 'Task/CleanupJob.res.mjs' "task: moduleUrl injected"

# ─── Fixture: error package (expected to fail compilation) ──────────

ERROR="$TMPDIR/error-pkg"
mkdir -p "$ERROR/src/ReadModel"

cat > "$ERROR/package.json" <<'EOF'
{ "name": "@test/error-pkg" }
EOF

cat > "$ERROR/rescript.json" <<EOF
{
  "name": "@test/error-pkg",
  "namespace": "TestError",
  "ppx-flags": ["$PPX_BIN", "sury-ppx/bin"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": ["sury", "@reventlessdev/reventless-spec", "@reventlessdev/reventless-infra"]
}
EOF

link_node_modules "$ERROR"

echo ""
echo "=== Test: PPX error — a mapping arm the translation table cannot be read from ==="

# An arm that hands its actions to a helper. The table must not silently omit it:
# "no edge" and "did not look" are different facts, so the derivation stops and
# names the arm rather than guessing.
mkdir -p "$ERROR/src/ExtensionPoint"
EPM_DIR="$ERROR/src/ExtensionPoint"
cat > "$EPM_DIR/Opaque_ExtensionPointMapping.res" <<'RES'
@@reventless.spec

module ExtensionPoint = {
  let name = "Test.Opaque"
  let moduleUrl = "test"
  @schema type command = unit
  @schema type event = | Published({itemId: string})
  @schema type directive = unit
}

module Delegate = {
  let name = "OpaqueDelegate"
  @schema type event = | Added({itemId: string})
}

let mapIncomingCommand = (_id, _command, _meta) => []

let actionsFor = _itemId => []

let mapOutgoingEvent = Some((_id, event, _meta, _queryEngine) =>
  switch event {
  | Delegate.Added({itemId}) => actionsFor(itemId)
  }
)
RES

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "unreadable mapping arm" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "cannot read publishedEvents"; then
    pass "unreadable mapping arm → correct compile error naming the escape hatch"
  else
    fail "unreadable mapping arm" "unexpected error output: $OUTPUT"
  fi
fi

echo ""
echo "=== Test: PPX error — an arm merging in a name bound to an opaque call ==="

# The same refusal one level in. `extra` reaches the result, so passing over it
# would drop an edge silently; the walk cannot tell a call's result from data, so
# it refuses rather than guessing either way.
cat > "$EPM_DIR/Opaque_ExtensionPointMapping.res" <<'RES'
@@reventless.spec

module ExtensionPoint = {
  let name = "Test.Opaque"
  let moduleUrl = "test"
  @schema type command = unit
  @schema type event = | Published({itemId: string})
  @schema type directive = unit
}

module Delegate = {
  let name = "OpaqueDelegate"
  @schema type event = | Added({itemId: string})
}

let mapIncomingCommand = (_id, _command, _meta) => []

let actionsFor = _itemId => []

let mapOutgoingEvent = Some((_id, event, _meta, _queryEngine) =>
  switch event {
  | Delegate.Added({itemId}) =>
    let extra = actionsFor(itemId)
    Array.concat([PublishEvent(itemId, ExtensionPoint.Published({itemId: itemId}))], extra)
  }
)
RES

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "opaque let-bound merge" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "cannot read publishedEvents"; then
    pass "opaque let-bound merge → refused rather than silently dropped"
  else
    fail "opaque let-bound merge" "unexpected error output: $OUTPUT"
  fi
fi

echo ""
echo "=== Test: a hand-written table where the arms cannot be read ==="

# The escape hatch: the author states the table and the derivation steps aside.
cat > "$EPM_DIR/Opaque_ExtensionPointMapping.res" <<'RES'
@@reventless.spec

module ExtensionPoint = {
  let name = "Test.Opaque"
  let moduleUrl = "test"
  @schema type command = unit
  @schema type event = | Published({itemId: string})
  @schema type directive = unit
}

module Delegate = {
  let name = "OpaqueDelegate"
  @schema type event = | Added({itemId: string})
}

let mapIncomingCommand = (_id, _command, _meta) => []

let actionsFor = _itemId => []

let publishedEvents: array<publishedEvent> = [
  {name: "Published", fromEventTypes: ["Added"]},
]

let mapOutgoingEvent = Some((_id, event, _meta, _queryEngine) =>
  switch event {
  | Delegate.Added({itemId}) => actionsFor(itemId)
  }
)
RES

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  pass "a hand-written publishedEvents compiles where the arms cannot be read"
else
  fail "hand-written publishedEvents" "expected it to compile: $OUTPUT"
fi
rm -f "$EPM_DIR/Opaque_ExtensionPointMapping.res"

echo ""
echo "=== Test: PPX error — two @owner fields in one record ==="

# Two owners is not a stricter rule than one, it is an unanswered question: every
# reader downstream takes the first marked field, so the second would be inert
# and the view would scope on whatever declaration order happened to put first.
cat > "$ERROR/src/ReadModel/TwoOwners.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id rowId: string, @owner customerId: string, @owner buyerId: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "two @owner fields" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@owner appears twice"; then
    pass "two @owner fields in one record → correct compile error"
  else
    fail "two @owner fields" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/TwoOwners.res"

echo ""
echo "=== Test: PPX error — @owner on an array field ==="

# Owner.isFieldOwner follows the optional wrapper but deliberately not array
# elements, so an annotated array would mark a schema no reader ever asks about
# and scope nothing. Refusing is the difference between a compile error and a
# view that silently serves everybody's rows.
cat > "$ERROR/src/ReadModel/ArrayOwner.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id rowId: string, @owner customerIds: array<string> }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@owner on array field" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@owner only supports string"; then
    pass "@owner on array<string> → correct compile error"
  else
    fail "@owner on array field" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/ArrayOwner.res"

echo ""
echo "=== Test: PPX error — @subId + @compositeSubId on same type ==="

cat > "$ERROR/src/ReadModel/ConflictModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, @subId version: string, @compositeSubId region: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@subId + @compositeSubId conflict" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@subId and @compositeSubId cannot both appear"; then
    pass "@subId + @compositeSubId on same type → correct compile error"
  else
    fail "@subId + @compositeSubId conflict" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/ConflictModel.res"

echo ""
echo "=== Test: PPX error — @subId on non-string field ==="

cat > "$ERROR/src/ReadModel/NonStringModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, @subId count: int }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@subId on non-string field" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@subId can only be used on string or identity fields"; then
    pass "@subId on non-string field → correct compile error"
  else
    fail "@subId on non-string field" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/NonStringModel.res"

echo ""
echo "=== Test: PPX error — @id + @compositeId on same type ==="

cat > "$ERROR/src/ReadModel/IdConflict.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id entityId: string, @compositeId region: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@id + @compositeId conflict" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@id and @compositeId cannot both appear"; then
    pass "@id + @compositeId on same type → correct compile error"
  else
    fail "@id + @compositeId conflict" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/IdConflict.res"

echo ""
echo "=== Test: PPX error — @id on non-string field ==="

cat > "$ERROR/src/ReadModel/NonStringId.res" <<'EOF'
@@reventless.spec

@schema
type state = { @id count: int, name: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@id on non-string field" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@id can only be used on string or identity fields"; then
    pass "@id on non-string field → correct compile error"
  else
    fail "@id on non-string field" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/NonStringId.res"

echo ""
echo "=== Test: PPX error — a spec still writing commandAuthorization ==="

mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/OldAuth.res" <<'EOF'
@@reventless.spec

@schema
type command = Add({name: string})

let commandAuthorization = (_: command) => Reventless.Authorization.AllowAuthenticated
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "commandAuthorization refused" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "is replaced by .authorizationOf."; then
    pass "commandAuthorization → error naming authorizationOf"
  else
    fail "commandAuthorization refused" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/OldAuth.res"

echo ""
echo "=== Test: PPX error — an automation giving process and processRows ==="

mkdir -p "$ERROR/src/Automation"
cat > "$ERROR/src/Automation/Both_Automation.res" <<'RES'
@@reventless.automation

module Rows = {
  let name = "Baskets"
  @schema
  type state = { basketId: string }
}
let rowsWhere = []
let process = (id, _item) => Some((id, ()))
let processRows = (_id, _item, rows: array<Rows.state>) => rows->Array.map(r => (r.basketId, ()))
RES

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "process and processRows" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "or \`processRows\`, not both"; then
    pass "process and processRows → refused, naming both"
  else
    fail "process and processRows" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Automation/Both_Automation.res"

echo ""
echo "=== Test: PPX error — @indexSubId without matching @index ==="

cat > "$ERROR/src/ReadModel/OrphanSkReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = { id: string, @indexSubId("byOwner") createdAt: string, name: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@indexSubId without @index" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@indexSubId.*has no matching @index"; then
    pass "@indexSubId without matching @index → correct compile error"
  else
    fail "@indexSubId without @index" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/OrphanSkReadModel.res"

echo ""
echo "=== Test: @@reventless.visibility default (no attr) → Public ==="
JS="$PLUGIN/src/ReadModel/VisibilityDefaultReadModel.res.mjs"
assert_js_contains "$JS" 'let visibility = "Public"' "default visibility binding is Public"

echo ""
echo "=== Test: @@reventless.visibility(Internal) on ReadModel → Internal ==="
JS="$PLUGIN/src/ReadModel/VisibilityInternalReadModel.res.mjs"
assert_js_contains "$JS" 'let visibility = "Internal"' "Internal visibility binding emitted"
assert_js_not_contains "$JS" 'reventless.visibility' "@@reventless.visibility attribute stripped"

echo ""
echo "=== Test: @@reventless.visibility(Internal) on StateViewSlice → Internal ==="
JS="$PLUGIN/src/StateView/VisibilityInternalView.res.mjs"
assert_js_contains "$JS" 'let visibility = "Internal"' "Internal visibility binding emitted on StateViewSlice"

echo ""
echo "=== Test: @@reventless.visibility(Internal) → stateAnnotations metadata carries visibility ==="
JS="$PLUGIN/src/ReadModel/VisibilityInternalReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId' "stateAnnotations binding emitted on Internal ReadModel"
assert_js_contains "$JS" 'visibility: "Internal"' "Internal visibility recorded in stateAnnotations metadata"

echo ""
echo "=== Test: default visibility → metadata omits visibility (kept compact) ==="
JS="$PLUGIN/src/ReadModel/VisibilityDefaultReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId' "stateAnnotations binding present from @id annotation"
assert_js_not_contains "$JS" 'visibility: "Public"' "Public visibility omitted from metadata (kept compact)"
assert_js_not_contains "$JS" 'visibility: "Internal"' "Internal visibility absent from default-visibility ReadModel"

echo ""
echo "=== Test: both command-policy seams reach a spliced constructor ==="
JS="$PLUGIN/src/Aggregate/TransitionOrder.res.mjs"
PJS="$PLUGIN/src/Aggregate/SpreadOrder.res.mjs"

# The authorization switch is keyed by name, so a spliced constructor — named
# nowhere in it — falls to the file default through the wildcard.
AUTH_BLOCK=$(sed -n '/function authorizationOf/,/^}/p' "$PJS")
if echo "$AUTH_BLOCK" | grep -q '"Ship"' && echo "$AUTH_BLOCK" | grep -q '"AllowAuthenticated"' \
   && ! echo "$AUTH_BLOCK" | grep -q '"Reported"'; then
  pass "spliced constructors fall to the default in authorizationOf"
else
  fail "spread authorization" "authorizationOf does not give the spliced constructors the default"
fi
# The plugin's role case, written bare in the annotation, is its name at run time.
if echo "$AUTH_BLOCK" | grep -q '"Admin"'; then
  pass "a role case compiles to its name"
else
  fail "role case" "authorizationOf does not carry the role's name"
fi

# The host's own switch reaches them because it is exhaustive over the command,
# which is the property the removed attribute could not have.
TRANS_SPREAD=$(sed -n '/function commandTransition/,/^}/p' "$PJS")
if echo "$TRANS_SPREAD" | grep -q '"Reported"' && echo "$TRANS_SPREAD" | grep -q '"Failed"'; then
  pass "spliced constructors reach commandTransition"
else
  fail "spread transition" "commandTransition does not answer for the spliced constructors"
fi

echo ""
echo "=== Test: commandTransition is injected where the spec declares none ==="
# TransitionOrder declares all its own constructors and no switch, so the
# standing-aside default is injected — the path every unguarded spec is on.
TJS="$PLUGIN/src/Aggregate/TransitionOrder.res.mjs"
assert_js_contains "$TJS" 'function commandTransition' "commandTransition injected on a command carrier"
TRANS_BLOCK=$(sed -n '/function commandTransition/,/^}/p' "$TJS")
# `Undeclared`, not `Unrestricted`: both erase to "no from-set, no target", but
# only the injected one is silence. The harvested lifecycle model may answer for
# silence and may not narrow a host's claim that a command is legal everywhere,
# so the default has to be tellable apart from an authored `Unrestricted`.
if echo "$TRANS_BLOCK" | grep -q 'Undeclared'; then
  pass "the injected default says nothing rather than claiming Unrestricted"
else
  fail "commandTransition default" "injected binding does not return Undeclared"
fi

echo ""
echo "=== Test: an inbound translation spec takes no commandTransition ==="
# Its target owns the lifecycle, so the inbound Spec declares no edge.
assert_js_not_contains "$PLUGIN/src/InboundTranslation/Hook.res.mjs" 'commandTransition' \
  "no commandTransition injected on an inbound translation spec"

echo ""
echo "=== Test: a spliced command type must declare commandTransition ==="
# The default is NOT injected for a spliced type: it would leave the spliced
# commands with no policy and say nothing. Refused instead, and the message has
# to explain why the annotation is not the answer.
mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/SpreadNoTransition.res" <<'EOF'
@@reventless.spec

@schema
type reportCommands = @noApi Reported({orderId: string})

@schema
type state = { @id orderId: string }

let initialState = { orderId: "" }

@schema
type command =
  | Ship({orderId: string})
  | ...reportCommands

@schema
type event = Shipped2({orderId: string})

@schema
type error = NotFound

let decide = (_state, _command): result<array<event>, error> => Ok([])
let evolve = (state, _event) => state
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "spliced command without commandTransition" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "commandTransition"; then
    pass "a spliced command type without commandTransition fails the build"
  else
    fail "spliced command without commandTransition" "error did not name commandTransition: $OUTPUT"
  fi
  if echo "$OUTPUT" | grep -q "a claim nobody made"; then
    pass "the refusal says why a default cannot be injected"
  else
    fail "spliced command refusal" "error did not explain the spread: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/SpreadNoTransition.res"

echo ""
echo "=== Test: a lifecycle reference erases to its own names, importing nothing ==="
# Why the typed form costs nothing downstream: payload-less arms compile to
# their names, so the framework reads the same strings the annotation produced,
# and the aggregate takes on no dependency that could cycle with its view.
STATES_BLOCK=$(sed -n '/let probeStates/,/];/p' "$PJS")
if echo "$STATES_BLOCK" | grep -q '"Open"' && echo "$STATES_BLOCK" | grep -q '"Closed"'; then
  pass "lifecycle constructors erase to their own names"
else
  fail "lifecycle erasure" "probeStates did not compile to the state names: $STATES_BLOCK"
fi
if grep -q 'SpreadView' "$PJS"; then
  fail "lifecycle erasure" "the aggregate imported its view — the reference must be compile-time only"
else
  pass "no runtime import of the view (so the reference cannot cycle)"
fi

# ── The former name of the decision ─────────────────────────────────────────
#
# No alias: the old attribute and the old DSL name fail the build, and the
# refusal names the new spelling and the codemod.

echo ""
echo "=== Test: @@reventless.behavior raises, naming @@reventless.decision ==="
mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/Legacy_Behavior.res" <<'EOF'
@@reventless.behavior

type state = bool
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "removed @@reventless.behavior" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@@reventless.decision" \
    && echo "$OUTPUT" | grep -q "Legacy_Decision.res" \
    && echo "$OUTPUT" | grep -q "reventless-rename-to-decision"; then
    pass "@@reventless.behavior fails the build, naming the attribute, the file and the codemod"
  else
    fail "removed @@reventless.behavior" "error did not name the replacement: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/Legacy_Behavior.res"

echo ""
echo "=== Test: module Key in a StateView raises, naming module Id ==="
mkdir -p "$ERROR/src/StateView"
cat > "$ERROR/src/StateView/LegacyKeyed.res" <<'EOF'
@@reventless.spec

module Key = Reventless.Id.StringPure

@schema
type state = {id: string}

@schema
type consumedEvent = Seen({id: string})
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "module Key in a StateView" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q 'row key is `module Id`, not `module Key`' \
    && echo "$OUTPUT" | grep -q "module Id = Reventless.Id.StringPure"; then
    pass "module Key in a StateView fails the build, naming module Id and its target"
  else
    fail "module Key in a StateView" "error did not name module Id: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/StateView/LegacyKeyed.res"

echo ""
echo "=== Test: a Behavior_GWT reference raises, naming Decision_GWT ==="
cat > "$ERROR/src/Aggregate/LegacyGwt.res" <<'EOF'
module G = ReventlessGwt.Behavior_GWT.Make
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "removed Behavior_GWT" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "Decision_GWT" && echo "$OUTPUT" | grep -q "reventless-rename-to-decision"; then
    pass "Behavior_GWT fails the build, naming Decision_GWT and the codemod"
  else
    fail "removed Behavior_GWT" "error did not name the replacement: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/LegacyGwt.res"

# ── The platform's rejection codes are reserved ─────────────────────────────
#
# A client reading only `errorCode` must be able to tell the platform's codes
# from the model's, so a spec or decision file may not declare an error named
# like one.

echo ""
echo "=== Test: an error variant named like a platform code raises ==="
mkdir -p "$ERROR/src/StateChange"
cat > "$ERROR/src/StateChange/BookSeat.res" <<'EOF'
@@reventless.spec

@schema
type command = BookSeat({seatId: string})

@schema
type event = SeatBooked({seatId: string})

@schema
type error =
  | SeatUnknown
  | Conflict
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "reserved error name in a spec" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q '`Conflict` is a code the platform uses for its own rejections' \
    && echo "$OUTPUT" | grep -q 'such as `AlreadyBooked`'; then
    pass "a spec declaring | Conflict fails the build, naming the code and a rename"
  else
    fail "reserved error name in a spec" "error did not name the reserved code: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/StateChange/BookSeat.res"

cat > "$ERROR/src/StateChange/Shelf_Decision.res" <<'EOF'
@@reventless.decision

type error = Forbidden({reason: string})
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "reserved error name in a decision file" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q '`Forbidden` is a code the platform uses for its own rejections'; then
    pass "a decision file declaring | Forbidden(...) fails the build"
  else
    fail "reserved error name in a decision file" "error did not name the reserved code: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/StateChange/Shelf_Decision.res"

echo ""
echo "=== Test: PPX error — a versions file the PPX refuses ==="
versions_error() {
  local label="$1" expected="$2" body="$3"
  printf '@@reventless.versions\n\n%s\n' "$body" > "$ERROR/src/StateChange/Shelf_Versions.res"
  if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
    fail "$label" "expected compilation to fail but it succeeded"
  elif echo "$OUTPUT" | grep -q "$expected"; then
    pass "$label"
  else
    fail "$label" "error did not say '$expected': $OUTPUT"
  fi
  rm -f "$ERROR/src/StateChange/Shelf_Versions.res"
}
versions_error "a missing version number is refused" "has no V2 between V1 and V3" '
module ShelfAdded = {
  module V3 = { @schema type event = ShelfAdded({shelfId: string}); let upcast = x => x }
  module V1 = { @schema type event = ShelfAdded({shelfId: string}); let upcast = x => x }
}'
versions_error "a lower version above a higher one is refused" "the newest version comes first" '
module ShelfAdded = {
  module V1 = { @schema type event = ShelfAdded({shelfId: string}); let upcast = x => x }
  module V2 = { @schema type event = ShelfAdded({shelfId: string}); let upcast = x => x }
}'
versions_error "a version without an upcast is refused" "has no upcast" '
module ShelfAdded = {
  module V1 = { @schema type event = ShelfAdded({shelfId: string}) }
}'
versions_error "a version without an event type is refused" "has no @schema type event" '
module ShelfAdded = {
  module V1 = { let upcast = x => x }
}'
versions_error "a version stored under another name is refused" "a versions module is named by the event" '
module ShelfAdded = {
  module V1 = { @schema type event = ShelfPlaced({shelfId: string}); let upcast = x => x }
}'
versions_error "a version with two cases is refused" "other than one case" '
module ShelfAdded = {
  module V1 = { @schema type event = ShelfAdded({shelfId: string}) | ShelfPlaced; let upcast = x => x }
}'

echo ""
echo "=== Test: PPX error — @readWhole outside a consumedEvent ==="
cat > "$ERROR/src/StateChange/SetFee.res" <<'EOF'
@@reventless.spec

@schema
type command = SetFee({deliveryOption: string})

@schema
type event = | @readWhole FeeSet({deliveryOption: string})

@schema
type error = unit
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@readWhole on an event case" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q 'only its cases can be read whole'; then
    pass "@readWhole on a case of a produced event fails the build"
  else
    fail "@readWhole on an event case" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/StateChange/SetFee.res"

# ── The three removed command-edge attributes ───────────────────────────────
#
# Each raises rather than being ignored. A silently-dropped attribute would leave
# an author believing a guard was declared when none was, which is the failure
# the switch exists to end — so the refusal has to name the replacement.

echo ""
echo "=== Test: the removed @transition raises, naming commandTransition ==="
mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/LegacyTransition.res" <<'EOF'
@@reventless.spec

type lifecycle = Placed | Shipped

@schema
type state = { @id orderId: string }

@schema
type command = @transition(([Placed]) => Shipped) Ship({orderId: string})
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "removed @transition" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "commandTransition"; then
    pass "leftover @transition fails the build and names commandTransition"
  else
    fail "removed @transition" "error did not name the replacement: $OUTPUT"
  fi
  if echo "$OUTPUT" | grep -q "Moves("; then
    pass "the refusal spells the replacement's own constructors"
  else
    fail "removed @transition" "error did not show the switch's forms: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/LegacyTransition.res"

echo ""
echo "=== Test: the removed @allowedStates raises, naming commandTransition ==="
cat > "$ERROR/src/Aggregate/LegacyAllowed.res" <<'EOF'
@@reventless.spec

type lifecycle = Placed | Shipped

@schema
type state = { @id orderId: string }

@schema
type command = @allowedStates([Placed]) Ship({orderId: string})
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "removed @allowedStates" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "commandTransition"; then
    pass "leftover @allowedStates fails the build and names commandTransition"
  else
    fail "removed @allowedStates" "error did not name the replacement: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/LegacyAllowed.res"

echo ""
echo "=== Test: the removed @targetState raises, naming commandTransition ==="
cat > "$ERROR/src/Aggregate/LegacyTarget.res" <<'EOF'
@@reventless.spec

type lifecycle = Placed | Shipped

@schema
type state = { @id orderId: string }

@schema
type command = @targetState(Shipped) Ship({orderId: string})
EOF
if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "removed @targetState" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "commandTransition"; then
    pass "leftover @targetState fails the build and names commandTransition"
  else
    fail "removed @targetState" "error did not name the replacement: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/LegacyTarget.res"

echo ""
echo "=== Test: @live(false) on ReadModel state → metadata carries live: false ==="
JS="$PLUGIN/src/ReadModel/LiveOffReadModel.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId' "stateAnnotations binding emitted on @live ReadModel"
assert_js_contains "$JS" 'live: false' "live: false recorded in stateAnnotations metadata"

echo ""
echo "=== Test: @live(true) on StateViewSlice state → metadata from @live alone ==="
JS="$PLUGIN/src/StateView/LiveOnView.res.mjs"
assert_js_contains "$JS" 'stateAnnotationsId' "stateAnnotations binding emitted from @live alone"
assert_js_contains "$JS" 'live: true' "live: true recorded in stateAnnotations metadata"

echo ""
echo "=== Test: @plural on ReadModel state → metadata carries the plural ==="
JS="$PLUGIN/src/ReadModel/Person.res.mjs"
assert_js_contains "$JS" 'plural: "People"' "@plural recorded in stateAnnotations metadata"
assert_js_not_contains "$JS" '@plural' "@plural: attribute stripped from output"
JS="$PLUGIN/src/ReadModel/LiveOffReadModel.res.mjs"
assert_js_not_contains "$JS" 'plural:' "no @plural → metadata omits plural"
assert_js_not_contains "$JS" 'singular:' "no @singular → metadata omits singular"
JS="$PLUGIN/src/ReadModel/Status.res.mjs"
assert_js_contains "$JS" 'singular: "Status"' "@singular recorded in stateAnnotations metadata"
assert_js_not_contains "$JS" '@singular' "@singular: attribute stripped from output"

echo ""
echo "=== Test: unannotated state → metadata omits live ==="
JS="$PLUGIN/src/ReadModel/VisibilityDefaultReadModel.res.mjs"
assert_js_not_contains "$JS" 'live: true' "live: true absent without @live"
assert_js_not_contains "$JS" 'live: false' "live: false absent without @live"

echo ""
echo "=== Test: PPX error — @hidden + @summary on same field ==="

cat > "$ERROR/src/ReadModel/HiddenSummaryConflictReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  id: string,
  @hidden
  @summary
  deploymentId: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@hidden + @summary conflict" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@hidden and @summary cannot both appear"; then
    pass "@hidden + @summary on same field → correct compile error"
  else
    fail "@hidden + @summary conflict" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/HiddenSummaryConflictReadModel.res"

# ── @internal: a field that is not on the GraphQL surface ───────────────────
#
# @hidden says "do not show this" — the field is on the API and any client may
# ask for it. @internal says "this is not on the API at all", so codegen drops it
# from the generated SDL type and from the published state schema.
#
# Every marker that KEYS A DOOR is therefore rejected beside it: each makes some
# generated surface name the field, and a surface cannot name a field the SDL
# does not have. Two of the list are checked here — one structural, one an
# enforcement marker — because they reach the check by different predicates.

echo ""
echo "=== Test: @internal lowers to the annotation spec ==="

cat > "$PLUGIN/src/ReadModel/InternalFieldsReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id itemId: string,
  name: string,
  @internal eventCollector: string,
  @internal extensionNames: array<string>,
}
EOF

if OUTPUT=$(cd "$PLUGIN" && npx rescript build 2>&1); then
  JS="$PLUGIN/src/ReadModel/InternalFieldsReadModel.res.mjs"
  assert_js_contains "$JS" 'internal:' "internal list emitted into the annotation spec"
  assert_js_contains "$JS" '"eventCollector"' "annotated field named in the spec"
  # The field stays in the record: @internal removes it from the API, not from
  # storage. If the type lost it, projection and every reader would lose it too.
  assert_js_contains "$JS" 'eventCollector: ' "the field survives in the schema itself"
else
  fail "@internal lowering" "expected compilation to succeed: $OUTPUT"
fi

echo ""
echo "=== Test: PPX error — @internal + @id on same field ==="

cat > "$ERROR/src/ReadModel/InternalIdConflictReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @internal @id itemId: string,
  name: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@internal + @id conflict" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@internal cannot appear with @id"; then
    pass "@internal + @id on same field → correct compile error"
  else
    fail "@internal + @id conflict" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/InternalIdConflictReadModel.res"

echo ""
echo "=== Test: PPX error — @internal + @owner on same field ==="

cat > "$ERROR/src/ReadModel/InternalOwnerConflictReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id itemId: string,
  @internal @owner customerId: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@internal + @owner conflict" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@internal cannot appear with @owner"; then
    pass "@internal + @owner on same field → correct compile error"
  else
    fail "@internal + @owner conflict" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/InternalOwnerConflictReadModel.res"

# The error has to point somewhere useful: @hidden is the annotation an author
# reaching for @internal on a queryable field actually wants.
echo ""
echo "=== Test: the @internal conflict error names @hidden as the alternative ==="

cat > "$ERROR/src/ReadModel/InternalHintReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @internal @id itemId: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@internal hint" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "use @hidden instead"; then
    pass "@internal conflict error names @hidden"
  else
    fail "@internal hint" "error did not name @hidden: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/InternalHintReadModel.res"

echo ""
echo "=== Test: PPX error — duplicate @groupBy on same record ==="

cat > "$ERROR/src/ReadModel/GroupByConflictReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @groupBy kind: string,
  @groupBy category: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "duplicate @groupBy" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "duplicate @groupBy annotation"; then
    pass "duplicate @groupBy on same record → correct compile error"
  else
    fail "duplicate @groupBy" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/GroupByConflictReadModel.res"

echo ""
echo "=== Test: PPX error — union arms that GraphQL cannot express ==="

# Three shapes, one rule, and every one of them compiles and round-trips through
# sury. What refuses them is the SDL: a union member must be an object type with
# at least one field, and a field it names must be one the author named.
union_arm_case() {
  local label="$1" arm="$2" needle="$3"
  cat > "$ERROR/src/ReadModel/UnionArmReadModel.res" <<EOF
@@reventless.spec

@schema
type verdict =
  | $arm
  | Rejected({reason: string})

@schema
type state = {@id caseId: string, verdict: verdict}
EOF
  if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
    fail "$label" "expected compilation to fail but it succeeded"
  else
    if echo "$OUTPUT" | grep -q "$needle"; then
      pass "$label → correct compile error"
    else
      fail "$label" "unexpected error output: $OUTPUT"
    fi
  fi
  rm -f "$ERROR/src/ReadModel/UnionArmReadModel.res"
}

union_arm_case "payload-less union arm"   "Approved"          'carries no payload'
union_arm_case "empty inline record arm"  "Approved({})"      'carries an empty inline record'
union_arm_case "positional payload arm"   "Approved(string)"  'carries a positional payload'

echo ""
echo "=== Test: PPX error — @pii where it would do harm ==="

# Each refusal is a place the marker would look like protection and give none: a
# read model's codec runs locally and not on AWS, a tag cannot be encrypted, a
# value with no subject has no key to be filed under, and a schema the pass
# cannot name would be guessed.
pii_refusal_case() {
  local label="$1" dir="$2" body="$3" needle="$4"
  mkdir -p "$ERROR/src/$dir"
  printf '@@reventless.spec\n\n%s\n' "$body" > "$ERROR/src/$dir/PiiRefusal.res"
  if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
    fail "$label" "expected compilation to fail but it succeeded"
  else
    if echo "$OUTPUT" | grep -q "$needle"; then
      pass "$label → correct compile error"
    else
      fail "$label" "unexpected error output: $OUTPUT"
    fi
  fi
  rm -f "$ERROR/src/$dir/PiiRefusal.res"
}

pii_refusal_case "@pii on a read model's state" "ReadModel" \
  '@schema type state = {@id memberId: string, @pii name: string}' \
  "refused on a read model's state"
pii_refusal_case "@pii on a partition key" "Pii" \
  '@schema type event = | Joined({@partitionTag @pii memberId: string, x: string})' \
  "a DCB tag or partition key"
pii_refusal_case "@pii with no subject" "Pii" \
  '@schema type event = | Joined({ref: string, @pii name: string})' \
  "has no subject"
pii_refusal_case "@pii on a schema it cannot name" "Pii" \
  '@schema type event = | Joined({@owner memberId: string, @pii names: array<string>})' \
  "cannot name the schema"

echo ""
echo "=== Test: PPX error — key/filter annotations on a union field ==="

# `deriveServerCapability` is annotation-driven: it would emit `<field>Eq: String`
# against a value that is an object, and the filter would never match. The
# annotation is refused rather than ignored, because a filter input that exists
# and cannot match is worse than one that is absent.
union_annotation_case() {
  local annotation="$1" needle="$2"
  cat > "$ERROR/src/ReadModel/UnionAnnotationReadModel.res" <<EOF
@@reventless.spec

@schema
type verdict =
  | Approved({by: string})
  | Rejected({reason: string})

@schema
type state = {@id caseId: string, $annotation verdict: verdict}
EOF
  if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
    fail "$annotation on a union field" "expected compilation to fail but it succeeded"
  else
    if echo "$OUTPUT" | grep -q "$needle"; then
      pass "$annotation on a union field → correct compile error"
    else
      fail "$annotation on a union field" "unexpected error output: $OUTPUT"
    fi
  fi
  rm -f "$ERROR/src/ReadModel/UnionAnnotationReadModel.res"
}

union_annotation_case "@index"     '@index cannot be used on "verdict"'
union_annotation_case "@scan"      '@scan cannot be used on "verdict"'
union_annotation_case "@groupBy"   '@groupBy cannot be used on "verdict"'
union_annotation_case "@lifecycle" '@lifecycle cannot be used on "verdict"'

echo ""
echo "=== Test: PPX error — @retired on an arm of a union state field ==="

# The constructor form of `@retired` is read by comparing the stored field to a
# state name. A union field stores a record, so the predicate never fires and
# every row stays visible — a retirement that silently retires nothing.
cat > "$ERROR/src/ReadModel/UnionRetiredReadModel.res" <<'EOF'
@@reventless.spec

@schema
type verdict =
  | Approved({by: string})
  | @retired Rejected({reason: string})

@schema
type state = {@id caseId: string, verdict: verdict}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@retired on a union arm" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@retired on arm .Rejected."; then
    pass "@retired on an arm of a union state field → correct compile error"
  else
    fail "@retired on a union arm" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/UnionRetiredReadModel.res"

echo ""
echo "=== Test: PPX error — duplicate @lifecycle on same record ==="

cat > "$ERROR/src/ReadModel/LifecycleConflictReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase = Open | Closed

@schema
type state = {
  @id id: string,
  @lifecycle phase: phase,
  @lifecycle otherPhase: phase,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "duplicate @lifecycle" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "duplicate @lifecycle annotation"; then
    pass "duplicate @lifecycle on same record → correct compile error"
  else
    fail "duplicate @lifecycle" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/LifecycleConflictReadModel.res"

echo ""
echo "=== Test: PPX error — @status (old name) names @lifecycle ==="

cat > "$ERROR/src/ReadModel/LegacyStatusReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase = Open | Closed

@schema
type state = {
  @id id: string,
  @status phase: phase,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@status (old name)" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@status was renamed to @lifecycle"; then
    pass "@status (old name) → correct rename error"
  else
    fail "@status (old name)" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/LegacyStatusReadModel.res"

echo ""
echo "=== Test: PPX error — duplicate @retired on same record ==="

cat > "$ERROR/src/ReadModel/RetiredConflictReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @retired deactivated: bool,
  @retired archived: bool,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "duplicate @retired" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "duplicate @retired annotation"; then
    pass "duplicate @retired on same record → correct compile error"
  else
    fail "duplicate @retired" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredConflictReadModel.res"

echo ""
echo "=== Test: PPX error — @retired(state) on a boolean field ==="

cat > "$ERROR/src/ReadModel/RetiredStateOnBoolReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @retired(Deactivated) archived: bool,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@retired(state) on bool" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "names a state, so the field must hold the enum"; then
    pass "@retired(state) on a boolean field → correct compile error"
  else
    fail "@retired(state) on bool" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredStateOnBoolReadModel.res"

echo ""
echo "=== Test: PPX error — @retired on a non-boolean field ==="

cat > "$ERROR/src/ReadModel/RetiredTypeReadModel.res" <<'EOF'
@@reventless.spec

@schema
type state = {
  @id id: string,
  @retired status: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@retired on non-bool" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@retired only supports bool"; then
    pass "@retired on a non-boolean field → correct compile error"
  else
    fail "@retired on non-bool" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredTypeReadModel.res"

echo ""
echo "=== Test: PPX error — @trail names a state the lifecycle does not declare ==="

cat > "$ERROR/src/ReadModel/TrailTypoReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase =
  | Placed
  | Shipped

@schema
type state = {
  @id id: string,
  @lifecycle phase: phase,
  @trail({index: [Placed, Shiped]}) trail: Reventless.Lifecycle.Trail.t<phase>,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@trail misspelled state" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "declares no constructor Shiped — its cases are Placed | Shipped"; then
    pass "@trail naming a state the lifecycle lacks → correct compile error"
  else
    fail "@trail misspelled state" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/TrailTypoReadModel.res"

echo ""
echo "=== Test: PPX error — @trail on a field that is not the trail ==="

cat > "$ERROR/src/ReadModel/TrailFieldReadModel.res" <<'EOF'
@@reventless.spec

@schema
type phase =
  | Placed
  | Shipped

@schema
type state = {
  @id id: string,
  @trail({index: true}) @lifecycle phase: phase,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@trail off the trail" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@trail belongs on the trail field"; then
    pass "@trail on a field that is not the trail → correct compile error"
  else
    fail "@trail off the trail" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/TrailFieldReadModel.res"

echo ""
echo "=== Test: PPX error — @retired names a state the enum does not declare ==="

# The hole the constructor form exists to close. `@retired(Archivd)` compiled
# clean before this check and put "Archivd" on the schema, so every row was
# compared against a state nothing is in and stayed visible to everyone — while
# the annotation sat there looking like enforcement.
cat > "$ERROR/src/ReadModel/RetiredTypoReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | Archived

@schema
type state = {
  @id id: string,
  @retired(Archivd) @lifecycle shelfStatus: shelfStatus,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@retired misspelled state" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "declares no constructor Archivd"; then
    pass "@retired naming a state the enum lacks → correct compile error"
  else
    fail "@retired misspelled state" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredTypoReadModel.res"

echo ""
echo "=== Test: PPX error — @retired constructor no field holds ==="

# An annotated state that narrows no read is the same silent failure in a new
# place: the author marked a retirement and got no enforcement.
cat > "$ERROR/src/ReadModel/RetiredOrphanReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | @retired Archived

@schema
type state = {
  @id id: string,
  name: string,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@retired ctor with no holder" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "no field of .type state. holds"; then
    pass "@retired constructor no field holds → correct compile error"
  else
    fail "@retired ctor with no holder" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredOrphanReadModel.res"

echo ""
echo "=== Test: PPX error — two fields hold the same annotated enum ==="

cat > "$ERROR/src/ReadModel/RetiredTwoHoldersReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | @retired Archived

@schema
type state = {
  @id id: string,
  shelfStatus: shelfStatus,
  previousStatus: shelfStatus,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "two holders of an annotated enum" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "two fields hold"; then
    pass "two fields holding one annotated enum → correct compile error"
  else
    fail "two holders of an annotated enum" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredTwoHoldersReadModel.res"

echo ""
echo "=== Test: PPX error — both @retired forms on one field ==="

# Two places to look for one answer is how they come to disagree.
cat > "$ERROR/src/ReadModel/RetiredBothFormsReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | @retired Archived

@schema
type state = {
  @id id: string,
  @retired(Archived) @lifecycle shelfStatus: shelfStatus,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "both @retired forms" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "whose constructors carry it"; then
    pass "both @retired forms on one field → correct compile error"
  else
    fail "both @retired forms" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredBothFormsReadModel.res"

echo ""
echo "=== Test: PPX error — @retired constructor with a payload ==="

cat > "$ERROR/src/ReadModel/RetiredCtorPayloadReadModel.res" <<'EOF'
@@reventless.spec

@schema
type shelfStatus =
  | Listed
  | @retired("Withdrawn") Archived

@schema
type state = {
  @id id: string,
  @lifecycle shelfStatus: shelfStatus,
}
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@retired ctor payload" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "on a constructor takes no payload"; then
    pass "@retired constructor with a payload → correct compile error"
  else
    fail "@retired ctor payload" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/RetiredCtorPayloadReadModel.res"

echo ""
echo "=== Test: PPX error — @live with a non-bool payload ==="

cat > "$ERROR/src/ReadModel/LiveArityReadModel.res" <<'EOF'
@@reventless.spec

@live("yes")
@schema
type state = { @id id: string, name: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@live non-bool payload" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@live expects exactly one bool payload"; then
    pass "@live with non-bool payload → correct compile error"
  else
    fail "@live non-bool payload" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/LiveArityReadModel.res"

echo ""
echo "=== Test: PPX error — @live on an Aggregate state declaration ==="

mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/LiveOnAggregate.res" <<'EOF'
@@reventless.spec

@schema
type command = Create
@schema
type event = Created
@schema
type error = unit

@live(true)
@schema
type state = { id: string }
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@live on Aggregate state" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@live is only supported on the @schema type state declaration"; then
    pass "@live on Aggregate state → correct compile error"
  else
    fail "@live on Aggregate state" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/LiveOnAggregate.res"

plural_refusal_case() {
  local label="$1" file="$2" expected="$3"
  if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
    fail "$label" "expected compilation to fail but it succeeded"
  elif echo "$OUTPUT" | grep -q "$expected"; then
    pass "$label → correct compile error"
  else
    fail "$label" "unexpected error output: $OUTPUT"
  fi
  rm -f "$file"
}

echo ""
echo "=== Test: PPX error — @plural that says what the rule says ==="
cat > "$ERROR/src/ReadModel/Customers.res" <<'EOF'
@@reventless.spec

@plural("Customers")
@schema
type state = { @id id: string, name: string }
EOF
plural_refusal_case "@plural equal to the derived plural" \
  "$ERROR/src/ReadModel/Customers.res" 'derives already; remove it'

echo ""
echo "=== Test: PPX error — @singular that says what the rule says ==="
cat > "$ERROR/src/ReadModel/Orders.res" <<'EOF'
@@reventless.spec

@singular("Order")
@schema
type state = { @id id: string, name: string }
EOF
plural_refusal_case "@singular equal to the derived singular" \
  "$ERROR/src/ReadModel/Orders.res" 'the singular "Orders" derives already'

echo ""
echo "=== Test: PPX error — @singular on an Aggregate state declaration ==="
cat > "$ERROR/src/Aggregate/SingularOnAggregate.res" <<'EOF'
@@reventless.spec

@schema
type command = Create
@schema
type event = Created
@schema
type error = unit

@singular("Status")
@schema
type state = { id: string }
EOF
plural_refusal_case "@singular on Aggregate state" \
  "$ERROR/src/Aggregate/SingularOnAggregate.res" '@singular is only supported on the @schema type state declaration'

echo ""
echo "=== Test: PPX error — @plural that is not a name ==="
cat > "$ERROR/src/ReadModel/Person.res" <<'EOF'
@@reventless.spec

@plural("people")
@schema
type state = { @id id: string, name: string }
EOF
plural_refusal_case "@plural in lower case on a view" \
  "$ERROR/src/ReadModel/Person.res" '@plural expects one name'

echo ""
echo "=== Test: PPX error — @plural on an Aggregate state declaration ==="
cat > "$ERROR/src/Aggregate/PluralOnAggregate.res" <<'EOF'
@@reventless.spec

@schema
type command = Create
@schema
type event = Created
@schema
type error = unit

@plural("People")
@schema
type state = { id: string }
EOF
plural_refusal_case "@plural on Aggregate state" \
  "$ERROR/src/Aggregate/PluralOnAggregate.res" '@plural is only supported on the @schema type state declaration'

echo ""
echo "=== Test: PPX error — @plural on a field that is not uploadable ==="
cat > "$ERROR/src/Aggregate/PluralOnPlainField.res" <<'EOF'
@@reventless.spec

@schema
type command = Create({@plural("addresses") address: string})
@schema
type event = Created
@schema
type error = unit
EOF
plural_refusal_case "@plural on a plain field" \
  "$ERROR/src/Aggregate/PluralOnPlainField.res" 'is not one'

echo ""
echo "=== Test: PPX error — @plural beside @storageRef ==="
cat > "$ERROR/src/Aggregate/PluralAndStorageRef.res" <<'EOF'
@@reventless.spec

@schema
type command = Create({
  @plural("addresses") @storageRef("files") address: Reventless.UploadableFile.t,
})
@schema
type event = Created
@schema
type error = unit
EOF
plural_refusal_case "@plural with @storageRef" \
  "$ERROR/src/Aggregate/PluralAndStorageRef.res" 'both name this field'

echo ""
echo "=== Test: PPX error — an underivable store points at @plural ==="
cat > "$ERROR/src/Aggregate/UnderivableStore.res" <<'EOF'
@@reventless.spec

@schema
type command = Create({address: Reventless.UploadableFile.t})
@schema
type event = Created
@schema
type error = unit
EOF
plural_refusal_case "an underivable store" \
  "$ERROR/src/Aggregate/UnderivableStore.res" 'Name its plural with @plural'

echo ""
echo "=== Test: PPX error — @@reventless.visibility on an Aggregate ==="

mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/VisibilityOnAggregate.res" <<'EOF'
@@reventless.spec
@@reventless.visibility(Internal)

@schema
type command = Create
@schema
type event = Created
@schema
type error = unit
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@@reventless.visibility on Aggregate" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@@reventless.visibility is only supported on ReadModel and StateViewSlice"; then
    pass "@@reventless.visibility on Aggregate → correct compile error"
  else
    fail "@@reventless.visibility on Aggregate" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/VisibilityOnAggregate.res"

echo ""
echo "=== Test: PPX error — @@reventless.consistency on an Aggregate ==="

mkdir -p "$ERROR/src/Aggregate"
cat > "$ERROR/src/Aggregate/ConsistencyOnAggregate.res" <<'EOF'
@@reventless.spec
@@reventless.consistency(AlwaysStrong)

@schema
type command = Create
@schema
type event = Created
@schema
type error = unit
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@@reventless.consistency on Aggregate" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@@reventless.consistency is only supported on StateChangeSlice"; then
    pass "@@reventless.consistency on Aggregate → correct compile error"
  else
    fail "@@reventless.consistency on Aggregate" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/Aggregate/ConsistencyOnAggregate.res"

echo ""
echo "=== Test: PPX error — @noTag (old name) produces deprecation error ==="

cat > "$ERROR/src/ReadModel/OldNoTag.res" <<'EOF'
@@reventless.spec
@@reventless.dcbTags

@schema
type event = OrderPlaced({orderId: string, @noTag customerId: string})
@schema
type command = unit
@schema
type error = unit
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "@noTag deprecation" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@noTag was renamed to @noDcbTag"; then
    pass "@noTag (old name) → correct deprecation error"
  else
    fail "@noTag deprecation" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/ReadModel/OldNoTag.res"

echo ""
echo "=== Test: PPX error — @compositePartitionTag on an identity ==="

# A composite member is one segment of a joined key, not an entity's id. Left to
# the string-only pass, the member would drop out of the key with no error.
cat > "$ERROR/src/SiteId.res" <<'EOF'
include Reventless.Id.Make({
  let key = "siteId"
})
EOF
cat > "$ERROR/src/SyncSite.res" <<'EOF'
@@reventless.spec

@schema
type event = SiteSynced({@compositePartitionTag env: string, @compositePartitionTag site: SiteId.t})
@schema
type command = unit
@schema
type error = unit
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "identity composite member" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "@compositePartitionTag members are plain strings"; then
    pass "identity composite member → correct compile error"
  else
    fail "identity composite member" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/SiteId.res" "$ERROR/src/SyncSite.res"

echo ""
echo "=== Test: compile error — a read model keyed by another identity ==="

# The point of typing a projection: keying Orders rows by the customer's id is a
# type error, not a row written under the wrong key.
cat > "$ERROR/src/WrongIdentityProjection.res" <<'EOF'
module OrderId = Reventless.Id.Make({
  let key = "orderId"
})
module CustomerId = Reventless.Id.Make({
  let key = "customerId"
})

module Orders = {
  module Id = OrderId
  let name = "Orders"
  @schema
  type state = {total: int}
  let subIdConfig = None
}

module Customer = {
  module Id = CustomerId
  let name = "Customer"
  @schema
  type event = Registered({name: string})
}

module Wrong = Reventless.Projection.Mapping.Make(
  Customer,
  Orders,
  {
    let project = (msg: Reventless.Message.event'<_, _>) =>
      Reventless.Projection.Set(msg.id, ({total: 0}: Orders.state))
  },
)
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "wrong-identity projection" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "Customer.Id.t" && echo "$OUTPUT" | grep -q "Orders.Id.t"; then
    pass "wrong-identity projection → a type error naming both identities"
  else
    fail "wrong-identity projection" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/WrongIdentityProjection.res"

echo ""
echo "=== Test: compile error — a typed StateView key given a plain string ==="

mkdir -p "$ERROR/src/StateView"
cat > "$ERROR/src/OrderKey.res" <<'EOF'
include Reventless.Id.Make({
  let key = "orderId"
})
EOF
cat > "$ERROR/src/StateView/KeyedOrders.res" <<'EOF'
@@reventless.spec

module Id = OrderKey

@schema
type state = {orderId: string}

@schema
type consumedEvent = Placed({orderId: string})
EOF
cat > "$ERROR/src/StateView/KeyedOrders_Projection.res" <<'EOF'
@@reventless.projection

let project = ({event}: Reventless.StateViewSlice.consumed<consumedEvent>) =>
  switch event {
  | Placed({orderId}) => [Set(orderId, {orderId: orderId})]
  }
EOF
# The platform checks a projection against the signature when it wires the slice;
# this does the same without a plugin.
cat > "$ERROR/src/KeyedOrdersCheck.res" <<'EOF'
module Checked: Reventless.StateViewSlice.Projection = KeyedOrders_Projection
EOF

if OUTPUT=$(cd "$ERROR" && npx rescript build 2>&1); then
  fail "typed StateView key" "expected compilation to fail but it succeeded"
else
  if echo "$OUTPUT" | grep -q "Spec.Id.t"; then
    pass "typed StateView key → a plain string row key is a type error"
  else
    fail "typed StateView key" "unexpected error output: $OUTPUT"
  fi
fi
rm -f "$ERROR/src/OrderKey.res" "$ERROR/src/KeyedOrdersCheck.res" \
  "$ERROR/src/StateView/KeyedOrders.res" "$ERROR/src/StateView/KeyedOrders_Projection.res"

# ─── Fixture: sidecars over real ReScript source ─────────────────────
# The unit test builds its ASTs in OCaml syntax. This compiles ReScript with
# REVENTLESS_EMIT_SIDECAR=1, so a code value is cut from ReScript source by the
# locations the ReScript parser gives it, and an example file is compiled for
# real with its attribute removed.

SIDECARS="$TMPDIR/sidecars"
mkdir -p "$SIDECARS/src"
cat > "$SIDECARS/package.json" <<'EOF'
{ "name": "@test/sidecars" }
EOF
cat > "$SIDECARS/rescript.json" <<EOF
{
  "name": "@test/sidecars",
  "ppx-flags": ["$PPX_BIN"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": []
}
EOF
link_node_modules "$SIDECARS"

cat > "$SIDECARS/src/Money.res" <<'EOF'
type currency = EUR | USD
type t = {amount: float, currency: currency}
let make = (~amount, ~currency) => {amount, currency}
EOF
cat > "$SIDECARS/src/OrderingExamples.res" <<'EOF'
@@reventless.examples

@schema type orderLine = {name: string, quantity: int, total: Money.t}

let eur = amount => Money.make(~amount, ~currency=EUR)

let dockLine: orderLine = {name: "Fathom Dock", quantity: 1, total: eur(2500.0)}
let lines: array<orderLine> = [dockLine]
let firstLine = dockLine
EOF
cat > "$SIDECARS/src/DeliveryOption.res" <<'EOF'
@schema
type t =
  | Standard
  | Express
  | Pickup({storeId: string})
EOF
cat > "$SIDECARS/src/Lines_GWT.res" <<'EOF'
@schema
type row = {line: OrderingExamples.orderLine, total: Money.t}
let describe = (_: string, f: unit => unit) => f()
let test = (_: string, f: unit => unit) => f()
let givenEvents = (_: array<unit>) => ()
let thenState = ((), _: row) => ()

let seeded = ()

describe("Lines", () => {
  test("keeps named values and code", () =>
    givenEvents([])->thenState({
      line: OrderingExamples.dockLine,
      total: Money.make(~amount=1000.0, ~currency=Money.EUR),
    })
  )
  test("keeps a step it cannot read", () =>
    givenEvents([seeded])->thenState({
      line: OrderingExamples.dockLine,
      total: Money.make(~amount=1.0, ~currency=Money.EUR),
    })
  )
})
EOF
# The timed event verbs: each event paired with the time it is recorded at.
# `givenEventsAt` writes `(event, time)`; the multi-source DSL writes `(time,
# event)`. test/golden holds the sidecar, less its machine-local `file`.
cat > "$SIDECARS/src/Readings_GWT.res" <<'EOF'
type event =
  | MeterRead({meterId: string, kwh: float})
  | MeterReset({meterId: string})
@schema
type row = {meterId: string, kwh: float}
let describe = (_: string, f: unit => unit) => f()
let test = (_: string, f: unit => unit) => f()
let givenEventsAt = (_: array<(event, string)>) => ()
let givenEventsWithTime = (_: array<(string, event)>) => ()
let whenEvents = ((), _: array<event>) => ()
let whenEventWithTime = ((), _: string, _: event) => ()
let whenEventsWithTime = ((), _: array<(string, event)>) => ()
let thenState = ((), _: row) => ()

describe("Readings", () => {
  test("events given at their times, nothing more happens", () =>
    givenEventsAt([
      (MeterRead({meterId: "m-1", kwh: 1.5}), "2026-01-05T09:00:00Z"),
      (MeterRead({meterId: "m-1", kwh: 2.0}), "2026-01-05T10:00:00Z"),
    ])
    ->whenEvents([])
    ->thenState({meterId: "m-1", kwh: 3.5})
  )
  test("time first, then one event at its time", () =>
    givenEventsWithTime([("2026-01-05T09:00:00Z", MeterRead({meterId: "m-1", kwh: 1.5}))])
    ->whenEventWithTime("2026-01-05T11:00:00Z", MeterReset({meterId: "m-1"}))
    ->thenState({meterId: "m-1", kwh: 0.0})
  )
  test("several events at their times", () =>
    givenEventsWithTime([])
    ->whenEventsWithTime([
      ("2026-01-05T09:00:00Z", MeterRead({meterId: "m-1", kwh: 1.5})),
      ("2026-01-05T11:00:00Z", MeterReset({meterId: "m-1"})),
    ])
    ->thenState({meterId: "m-1", kwh: 0.0})
  )
})
EOF

echo ""
echo "Compiling sidecar package..."
if ! (cd "$SIDECARS" && REVENTLESS_EMIT_SIDECAR=1 npx rescript build 2>&1); then
  echo "Sidecar package build FAILED"
  exit 1
fi

echo ""
echo "=== Test: @@reventless.examples compiles as written ==="
JS="$SIDECARS/src/OrderingExamples.res.mjs"
assert_js_contains "$JS" 'dockLine' "the example values are compiled"
assert_js_not_contains "$JS" 'reventless' "nothing is injected into an example file"

echo ""
echo "=== Test: the example-file sidecar ==="
EX="$SIDECARS/src/OrderingExamples.examples.json"
assert_js_contains "$EX" '"module": "OrderingExamples"' "module is the file stem"
assert_js_contains "$EX" '"type": "array<orderLine>"' "a type as written"
assert_js_contains "$EX" '"value": "eur(2500.0)"' "a helper call is code, as written"
assert_js_contains "$EX" '"kind": "ref", "name": "dockLine"' "a named value is a ref"
assert_js_contains "$EX" '"line": 7' "the line of the let"

echo ""
echo "=== Test: the GWT sidecar keeps refs and code ==="
GJ="$SIDECARS/src/Lines_GWT.gwt.json"
assert_js_contains "$GJ" '"kind": "ref", "name": "OrderingExamples.dockLine"' "a qualified name is a ref"
assert_js_contains "$GJ" '"value": "Money.make(~amount=1000.0, ~currency=Money.EUR)"' \
  "a call is code, cut from the ReScript source"
assert_js_contains "$GJ" '"kind": "Opaque"' "a step it cannot read is kept, as Opaque"
assert_js_contains "$GJ" '"of": "Event"' "an opaque step says which kind it stands in for"
assert_js_contains "$GJ" '"element": "seeded"' "an opaque step is named by its source text"

echo ""
echo "=== Test: the GWT sidecar reads the timed event verbs ==="
if diff <(grep -v '"file":' "$SIDECARS/src/Readings_GWT.gwt.json") \
     "$PPX_DIR/test/golden/Readings_GWT.gwt.golden.json"; then
  pass "events given or acted on at their times are the scenario's given and when"
else
  fail "timed verbs" "Readings_GWT.gwt.json differs from test/golden"
fi

echo ""
echo "=== Test: a module of shared @schema types gets a types sidecar ==="
TJ="$SIDECARS/src/DeliveryOption.types.json"
assert_js_contains "$TJ" '"module": "DeliveryOption"' "module is the file stem"
assert_js_contains "$TJ" '"typeName": "t"' "the type is recorded"
assert_js_contains "$TJ" '"name": "storeId"' "an inline-record payload carries its fields"
if [ -e "$SIDECARS/src/Money.types.json" ] || [ -e "$SIDECARS/src/OrderingExamples.types.json" ] \
   || [ -e "$SIDECARS/src/Lines_GWT.types.json" ] \
   || [ -e "$SIDECARS/src/Readings_GWT.types.json" ]; then
  fail "types sidecar" "written for a module with no @schema type, an examples file or a GWT file"
else
  pass "no types sidecar without a @schema type, for an examples file or a GWT file"
fi

# A spec's field annotations keep their argument, cut from the ReScript source.
# One without arguments is written exactly as before: test/golden holds the
# sidecar the PPX wrote before arguments were kept, less its machine-local `file`.
SPEC_SIDECARS="$TMPDIR/spec-sidecars"
mkdir -p "$SPEC_SIDECARS/src"
cat > "$SPEC_SIDECARS/package.json" <<'EOF'
{ "name": "@test/spec-sidecars" }
EOF
cat > "$SPEC_SIDECARS/rescript.json" <<EOF
{
  "name": "@test/spec-sidecars",
  "namespace": "SpecSidecars",
  "ppx-flags": ["$PPX_BIN", "sury-ppx/bin"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": ["sury", "@reventlessdev/reventless-spec", "@reventlessdev/reventless-infra"]
}
EOF
link_node_modules "$SPEC_SIDECARS"
cat > "$SPEC_SIDECARS/src/RegisterShelf.res" <<'EOF'
@@reventless.spec

@schema
type command = RegisterShelf({@partitionTag shelfId: string, @noDcbTag aisleId: string, label: string, note?: string})

@schema
type event = ShelfRegistered({@partitionTag shelfId: string, label: string})

@schema
type error = ShelfAlreadyRegistered
EOF
cat > "$SPEC_SIDECARS/src/RateSession.res" <<'EOF'
@@reventless.spec

@schema
type command = RateSession({
  @partitionTag sessionId: string,
  delivered: @s.matches(Reventless.Energy.kilowattHour) float,
  maxPower?: @s.matches(Reventless.Power.kilowatt) float,
  price: @s.matches(Reventless.PricePer.unit(Reventless.Energy.kilowattHour)) Reventless.Money.t,
})

@schema
type event = SessionRated({@partitionTag sessionId: string})

@schema
type error = SessionNotFound
EOF
cat > "$SPEC_SIDECARS/src/StockShelf.res" <<'EOF'
@@reventless.spec

@schema
type command = StockShelf({
  @partitionTag shelfId: string,
  @ref("Products") productId: string,
  @storageRef("Catalog.images") imageRef: string,
  @default(1) quantity: int,
  /* — restocked */ @default(2) facings: int,
  @owner clerkId: string,
})

@schema
type event = ShelfStocked({@partitionTag shelfId: string, productId: string, quantity: int})

@schema
type error = ShelfUnknown
EOF

# An outbound spec with every config key, and an automation body reading two
# sources: test/golden holds both sidecars, less their machine-local `file`.
mkdir -p "$SPEC_SIDECARS/src/Automation"
cat > "$SPEC_SIDECARS/src/ShelfTraits.res" <<'EOF'
let declaration = "shelf-scanning"
EOF
cat > "$SPEC_SIDECARS/src/ShelfGeocode.res" <<'EOF'
@@reventless.spec

@schema
type consumedEvent = ShelfRegistered({@partitionTag shelfId: string, address: string})

@schema
type outboundItem = {shelfId: string, address: string}

@schema
type inboundCommand = MarkShelfUnlocatable({shelfId: string, reason: string})

let maxRetries: int = 3
let heartbeatInterval = 60
let targetName = Some("Shelf")
let sourceNames: array<string> = ["Shelf", "Aisle"]
let externalSystem = Some("Shelf \"Scanner\"")
let capabilityNeeds = [Reventless.CapabilityNeed.Geocoding, Reventless.CapabilityNeed.Messaging]
let traits = [ShelfTraits.declaration]
EOF
cat > "$SPEC_SIDECARS/src/Automation/Restock.res" <<'EOF'
@@reventless.spec

@schema
type todoItem = {shelfId: string}
@schema
type command = Restock({shelfId: string})

let maxRetries = 1
let heartbeatInterval = 1
let targetName = "Restock"
let schedule = Some(Reventless.Schedule.Every(Minutes(15)))
EOF
cat > "$SPEC_SIDECARS/src/Automation/Restock_Automation.res" <<'EOF'
@@reventless.automation

module ShelvingDcbSource = {
  let name = "ShelvingDcbEventLog"
  @schema
  type event =
    | ShelfEmptied({shelfId: string})
    | ShelfRestocked({shelfId: string})
}

module CatalogDcbSource = {
  let name = "CatalogDcbEventLog"
  @schema
  type event = ProductDelisted({shelfId: string, sku: string})
}

module FromShelving = Mapping.Make(
  ShelvingDcbSource,
  Restock,
  {
    open ShelvingDcbSource
    let collect = (event, ~sourceId as _, _ctx) =>
      switch event {
      | ShelfEmptied({shelfId}) => [(shelfId, ({shelfId: shelfId}: Restock.todoItem))]
      | ShelfRestocked(_) => []
      }
    let resolve = event =>
      switch event {
      | ShelfRestocked({shelfId}) => Some(shelfId)
      | ShelfEmptied(_) => None
      }
  },
)

module FromCatalog = Mapping.Make(
  CatalogDcbSource,
  Restock,
  {
    open CatalogDcbSource
    let collect = (_event, ~sourceId as _, _ctx) => []
    let resolve = event =>
      switch event {
      | ProductDelisted({shelfId}) => Some(shelfId)
      }
    let reschedule = event =>
      switch event {
      | ProductDelisted({shelfId}) => [Clear({key: shelfId})]
      }
  },
)

let mappings: array<module(Mapping)> = [module(FromShelving), module(FromCatalog)]

let process = (id, item: Restock.todoItem) => Some((id, Restock({shelfId: item.shelfId})))

let onExhausted = (_id, _item) => None
EOF
# An automation that keeps its item open until a time and works through a view's rows, and
# that tells the domain when it gives up.
cat > "$SPEC_SIDECARS/src/Automation/Shelves.res" <<'EOF'
@schema
type state = {shelfId: string, aisleId: string}
let name = "Shelves"
EOF
cat > "$SPEC_SIDECARS/src/Automation/SweepAisle.res" <<'EOF'
@@reventless.spec

@schema
type todoItem = {aisleId: string, until: float}
@schema
type command = Sweep({shelfId: string})

let maxRetries = 1
let heartbeatInterval = 1
let targetName = "Sweep"
EOF
cat > "$SPEC_SIDECARS/src/Automation/SweepAisle_Automation.res" <<'EOF'
@@reventless.automation

module AisleDcbSource = {
  let name = "AisleDcbEventLog"
  @schema
  type event = AisleOpened({aisleId: string, until: float})
}

module FromAisle = Mapping.Make(
  AisleDcbSource,
  SweepAisle,
  {
    open AisleDcbSource
    let collect = (event, ~sourceId as _, _ctx) =>
      switch event {
      | AisleOpened({aisleId, until}) => [(aisleId, ({aisleId, until}: SweepAisle.todoItem))]
      }
    let resolve = _ => None
  },
)

let mappings: array<module(Mapping)> = [module(FromAisle)]

let openUntil = (item: SweepAisle.todoItem) => Some(item.until)

module Rows = Shelves
let rowsWhere = [("aisleId", (item: SweepAisle.todoItem) => item.aisleId)]

let processRows = (_id, _item, rows: array<Rows.state>, ~now as _) =>
  rows->Array.map(row => (row.shelfId, SweepAisle.Sweep({shelfId: row.shelfId})))

let onExhausted = (id, _item) => Some((id, SweepAisle.Sweep({shelfId: id})))
EOF

echo ""
echo "=== Test: a spec sidecar keeps annotation arguments ==="
if ! (cd "$SPEC_SIDECARS" && REVENTLESS_EMIT_SIDECAR=1 npx rescript build 2>&1); then
  fail "spec sidecars" "the package did not compile"
else
  MJ="$SPEC_SIDECARS/src/StockShelf.model.json"
  assert_js_contains "$MJ" '{ "name": "storageRef", "args": "\\"Catalog.images\\"" }' \
    "@storageRef keeps its argument"
  assert_js_contains "$MJ" '"annotations": \[ { "name": "ref", "args": "\\"Products\\"" } \]' \
    "@ref keeps its argument beside its ref key"
  assert_js_contains "$MJ" '"annotations": \[ { "name": "default", "args": "1" } \]' "@default(1)"
  assert_js_contains "$MJ" '"annotations": \[ { "name": "default", "args": "2" } \]' \
    "an argument after non-ASCII text on its line"
  assert_js_contains "$MJ" '"annotations": \[ "owner" \]' "a bare annotation is its name"
  assert_js_contains "$SPEC_SIDECARS/src/Automation/Restock.model.json" \
    '{ "key": "schedule", "value": "Reventless.Schedule.Every(Minutes(15))" }' \
    "an automation's declared schedule, as its source text"
  # A field's type matched against a schema keeps it as written: a quantity's unit, which its
  # kind (`float`) does not say.
  assert_js_contains "$SPEC_SIDECARS/src/RateSession.model.json" \
    '"matches": "Reventless.Energy.kilowattHour"' "a quantity's unit, as its schema"
  assert_js_contains "$SPEC_SIDECARS/src/RateSession.model.json" \
    '"matches": "Reventless.Power.kilowatt"' "an optional quantity's unit"
  assert_js_contains "$SPEC_SIDECARS/src/RateSession.model.json" \
    '"matches": "Reventless.PricePer.unit(Reventless.Energy.kilowattHour)"' "a price per unit's schema"
  if diff <(grep -v '"file":' "$SPEC_SIDECARS/src/RegisterShelf.model.json") \
       "$PPX_DIR/test/golden/RegisterShelf.model.golden.json" > /dev/null; then
    pass "a spec without arguments is written as before"
  else
    fail "spec sidecars" "RegisterShelf.model.json differs from test/golden"
  fi
  # Config values as written: `Some(literal)` as the literal, arrays of literals
  # and of paths, an annotated let, a string escaped once.
  if diff <(grep -v '"file":' "$SPEC_SIDECARS/src/ShelfGeocode.model.json") \
       "$PPX_DIR/test/golden/ShelfGeocode.model.golden.json"; then
    pass "an outbound spec's config carries every key"
  else
    fail "spec sidecars" "ShelfGeocode.model.json differs from test/golden"
  fi
  if diff <(grep -v '"file":' "$SPEC_SIDECARS/src/Automation/Restock_Automation.wiring.json") \
       "$PPX_DIR/test/golden/Restock_Automation.wiring.golden.json"; then
    pass "an automation body's wiring: two mappings, their sources and events"
  else
    fail "wiring sidecar" "Restock_Automation.wiring.json differs from test/golden"
  fi
  if [ -e "$SPEC_SIDECARS/src/Automation/Restock.wiring.json" ] \
     || [ -e "$SPEC_SIDECARS/src/Automation/Restock_Automation.model.json" ]; then
    fail "wiring sidecar" "written for a spec, or a model sidecar for an automation body"
  else
    pass "only the automation body gets a wiring sidecar"
  fi
  WJ="$SPEC_SIDECARS/src/Automation/SweepAisle_Automation.wiring.json"
  assert_js_contains "$WJ" '"openUntil": true' "an automation that keeps its item open until a time"
  assert_js_contains "$WJ" '"onExhausted": "sends"' \
    "an automation that tells the domain when it gives up"
  assert_js_contains "$WJ" '"worksThrough": { "view": "Shelves", "rowsWhere": \[ "aisleId" \] }' \
    "the view it works through and the fields its rows are found by"
fi

# ─── Scenario sidecars for automation, translation and flow tests ───
#
# The DSLs are stood in for by a local `ReventlessGwt` whose verbs take anything:
# what is tested is that the bare `@@reventless.gwt` takes the slice as written
# (FromSlice over <Spec> and its body, no adapter) and what the sidecar reads.
SLICE_GWT="$TMPDIR/slice-gwt"
mkdir -p "$SLICE_GWT/src/Automation" "$SLICE_GWT/src/OutboundTranslation" \
  "$SLICE_GWT/src/InboundTranslation" "$SLICE_GWT/src/Flow"
cat > "$SLICE_GWT/package.json" <<'EOF'
{ "name": "@test/slice-gwt" }
EOF
cat > "$SLICE_GWT/rescript.json" <<EOF
{
  "name": "@test/slice-gwt",
  "ppx-flags": ["$PPX_BIN"],
  "package-specs": { "module": "esmodule", "in-source": true },
  "suffix": ".res.mjs",
  "sources": [{ "dir": "src", "subdirs": true }],
  "dependencies": []
}
EOF
link_node_modules "$SLICE_GWT"
cat > "$SLICE_GWT/src/ReventlessGwt.res" <<'EOF'
// Stand-ins for the GWT DSLs: what these cases test is the PPX's inference and
// sidecar, not the DSLs, so every verb takes anything and asserts nothing.
module Verbs = {
  let describe = (_: string, f: unit => unit) => f()
  let test = (_: string, f: unit => unit) => f()
  let testSync = test
  let givenEvent = (_: 'e) => ()
  let givenEvents = (_: array<'e>) => ()
  let givenTodo = (_: string, _: 'i) => ()
  let givenCapabilities = ((), _: 'f) => ()
  let whenCollect = ((), ~sourceId as _: string="", ~context as _: unit=()) => ()
  let whenResolve = () => ()
  let whenProcess = () => ()
  let whenExhausted = ((), ~lastError as _: string="") => ()
  let whenSweep = ((), ~context as _: unit=(), ~now as _: float=0.) => ()
  let whenTick = ((), ~at as _: float) => ()
  let andThenSweep = ((), ~now as _: float) => ()
  let whenTranslated = () => ()
  let whenTranslateMocked = ((), _: 'm) => ()
  let whenTranslateRetrying = ((), ~maxRetries as _: int=3, _: 'm) => ()
  let whenInput = (_: 'r) => ()
  let whenReceived = (_: JSON.t) => ()
  let thenTodos = ((), _: array<'t>) => ()
  let thenScenarioTodos = ((), _: array<'t>) => ()
  let thenResolved = ((), _: option<string>) => ()
  let thenCommand = ((), _: string, _: 'c) => ()
  let thenCommands = ((), _: array<'c>) => ()
  let thenNoCommand = () => ()
  let andThenEvents = ((), _: array<'e>) => ()
  let andThenViewEvents = ((), _: array<'e>) => ()
  let givenViewEvents = ((), _: array<'e>) => ()
  let givenViewEventsAt = ((), _: array<('e, float)>) => ()
  let thenSent = ((), _: array<'s>) => ()
  let thenNothingSent = () => ()
  let thenTodoStatus = ((), _: string, _: [#Completed | #Failed | #Abandoned | #Pending]) => ()
  let thenRetryRecorded = ((), _: int) => ()
  let thenNotUnderstood = ((), _: string) => ()
  let thenTranslateError = ((), _: string) => ()
  let thenRefusedInput = ((), _: string) => ()
}

module FromSlice = (Spec: {let name: string}, Body: {let name: string}) => {
  include Verbs
  module Mapping = (M: {let name: string}) => {
    include Verbs
    let event = (_: 'e, ~sourceId as _: string="") => ()
  }
}

module Automation_GWT = {
  module FromSlice = FromSlice
}
module OutboundTranslation_GWT = {
  module FromSlice = FromSlice
}
module InboundTranslation_GWT = {
  module FromSlice = FromSlice
}

module Flow_GWT = {
  let describe = Verbs.describe
  let test = Verbs.test
  let start = ()
  module Step = (S: {let name: string}) => {
    let givenEvents = ((), _: array<'e>) => ()
    let whenCommand = ((), _: 'c) => ()
    let thenEvent = ((), _: 'e) => ()
    let whenReacts = () => ()
    let thenIssuesCommand = ((), _: 'c) => ()
    let thenIssuesCommands = ((), _: array<'c>) => ()
  }
}
EOF
cat > "$SLICE_GWT/src/Automation/AutoShip.res" <<'EOF'
let name = "AutoShip"
type todoItem = {orderId: string}
type command = ShipOrder({orderId: string})
EOF
cat > "$SLICE_GWT/src/Automation/AutoShip_Automation.res" <<'EOF'
let name = "AutoShip_Automation"
type event =
  | OrderPlaced({orderId: string})
  | OrderShipped({orderId: string})
module FromOrderingDcb = {
  let name = "OrderingDcbEventLog"
}
EOF
cat > "$SLICE_GWT/src/Automation/AutoShip_GWT.res" <<'EOF'
@@reventless.gwt

module Dcb = Mapping(FromOrderingDcb)

describe("AutoShip", () => {
  test("collect", () =>
    Dcb.givenEvent(OrderPlaced({orderId: "o1"}))
    ->Dcb.whenCollect(~sourceId="s1")
    ->Dcb.thenTodos([("o1", {orderId: "o1"})])
  )
  testSync("resolve", () =>
    Dcb.givenEvent(OrderShipped({orderId: "o1"}))->Dcb.whenResolve->Dcb.thenResolved(Some("o1"))
  )
  test("process", () =>
    givenTodo("o1", {orderId: "o1"})->whenProcess->thenCommand("o1", ShipOrder({orderId: "o1"}))
  )
  test("exhausted", () => givenTodo("o1", {orderId: "o1"})->whenExhausted->thenNoCommand)
  test("sweep", () =>
    givenEvents([
      Dcb.event(OrderPlaced({orderId: "o1"}), ~sourceId="s1"),
      Dcb.event(OrderShipped({orderId: "o2"})),
    ])
    ->whenSweep
    ->thenCommands([("o1", ShipOrder({orderId: "o1"}))])
    ->andThenEvents([Dcb.event(OrderShipped({orderId: "o1"}))])
    ->thenScenarioTodos([])
  )
  test("sweep over the view", () =>
    givenEvents([Dcb.event(OrderPlaced({orderId: "o1"}))])
    ->givenViewEvents([OrderPlaced({orderId: "o3"})])
    ->givenViewEventsAt([(OrderPlaced({orderId: "o4"}), 0.)])
    ->whenTick(~at=Date.fromString("2026-12-01T15:50:00Z")->Date.getTime)
    ->andThenViewEvents([OrderShipped({orderId: "o3"})])
    ->andThenEvents([Dcb.event(OrderShipped({orderId: "o1"}))])
    ->andThenSweep(~now=Date.fromString("2026-12-01T16:21:00Z")->Date.getTime)
    ->thenCommands([])
  )
})
EOF
cat > "$SLICE_GWT/src/OutboundTranslation/Geocode.res" <<'EOF'
let name = "Geocode"
type outboundItem = {address: string}
type inboundCommand = MarkUnresolvable({reason: string})
EOF
cat > "$SLICE_GWT/src/OutboundTranslation/Geocode_Translation.res" <<'EOF'
let name = "Geocode_Translation"
type call = Geocoded({address: string})
EOF
cat > "$SLICE_GWT/src/OutboundTranslation/Geocode_GWT.res" <<'EOF'
@@reventless.gwt

let item = {address: "Main St"}

describe("Geocode", () => {
  test("translated", () =>
    givenTodo("c1", {address: "Main St"})
    ->givenCapabilities("fakes")
    ->whenTranslated
    ->thenSent([Geocoded({address: "Main St"})])
    ->thenTodoStatus("c1", #Completed)
  )
  test("retried", () =>
    givenTodo("c1", item)
    ->whenTranslateRetrying(~maxRetries=2, "mock")
    ->thenTodoStatus("c1", #Failed)
    ->thenRetryRecorded(2)
  )
  test("mocked", () => givenTodo("c1", item)->whenTranslateMocked("mock")->thenNothingSent)
  test("exhausted", () =>
    givenTodo("c1", item)
    ->whenExhausted(~lastError="timeout")
    ->thenCommand("c1", MarkUnresolvable({reason: "timeout"}))
  )
})
EOF
cat > "$SLICE_GWT/src/InboundTranslation/Import.res" <<'EOF'
let name = "Import"
type externalInput = {sku: string, unitPrice: int}
type command = AddProduct({name: string})
EOF
cat > "$SLICE_GWT/src/InboundTranslation/Import_Translation.res" <<'EOF'
let name = "Import_Translation"
EOF
cat > "$SLICE_GWT/src/InboundTranslation/Import_GWT.res" <<'EOF'
@@reventless.gwt

describe("Import", () => {
  test("input", () =>
    whenInput({sku: "SKU-1", unitPrice: 1999})->thenCommands([AddProduct({name: "Book"})])
  )
  test("received", () =>
    whenReceived(JSON.parseOrThrow(`{"sku": "SKU-1"}`))->thenRefusedInput("title")
  )
  test("not understood", () => whenInput({sku: "", unitPrice: 1})->thenNotUnderstood("SKU is required"))
  test("no command", () => whenInput({sku: "x", unitPrice: 1})->thenNoCommand)
})
EOF
# A body written as a functor over something the app declares: the test applies
# it under the body's own name, and the injection must follow that module. Only
# the applied module has a `name`, so the package compiles only if it does.
cat > "$SLICE_GWT/src/InboundTranslation/Door.res" <<'EOF'
let name = "Door"
type externalInput = {email: string}
type command = Register({email: string})
EOF
cat > "$SLICE_GWT/src/InboundTranslation/Door_Translation.res" <<'EOF'
module Make = (App: {let table: array<string>}) => {
  let name = "Door_Translation"
  let roles = App.table
}
EOF
cat > "$SLICE_GWT/src/InboundTranslation/Door_GWT.res" <<'EOF'
@@reventless.gwt

module Door_Translation = Door_Translation.Make({let table = ["Shopper"]})

describe("Door", () => {
  test("input", () => whenInput({email: "a@b.c"})->thenCommands([Register({email: "a@b.c"})]))
})
EOF
cat > "$SLICE_GWT/src/Flow/ShopFlow_GWT.res" <<'EOF'
@@reventless.gwt

type command = PlaceOrder({orderId: string}) | ShipOrder({orderId: string})
type event = OrderPlaced({orderId: string}) | OrderShipped({orderId: string})

module Place = Step({let name = "PlaceOrder"})
module Auto = Step({let name = "AutoShip"})
module Ship = Step({let name = "ShipOrder"})

describe("Shop flow", () => {
  test("place and ship", () =>
    start
    ->Place.givenEvents([])
    ->Place.whenCommand(PlaceOrder({orderId: "o1"}))
    ->Place.thenEvent(OrderPlaced({orderId: "o1"}))
    ->Auto.whenReacts
    ->Auto.thenIssuesCommand(ShipOrder({orderId: "o1"}))
    ->Ship.whenCommand(ShipOrder({orderId: "o1"}))
    ->Ship.thenEvent(OrderShipped({orderId: "o1"}))
  )
})
EOF

# `steps` of one scenario as `via.verb:kind:element`, space-separated.
slice_steps() {
  node -e '
    const j = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const s = j.scenarios.find((x) => x.title === process.argv[2]);
    if (!s) { console.log("<no scenario>"); process.exit(0); }
    console.log(s.steps.map((t) => (t.via ? t.via + "." : "") + t.verb + ":" + t.kind + ":" + t.element).join(" "));
  ' "$1" "$2"
}
# One group of one scenario as `kind:element`, space-separated.
slice_group() {
  node -e '
    const j = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const s = j.scenarios.find((x) => x.title === process.argv[2]);
    console.log(s ? s[process.argv[3]].map((t) => t.kind + ":" + t.element).join(" ") : "<no scenario>");
  ' "$1" "$2" "$3"
}
expect_steps() {
  local file="$1" title="$2" expected="$3" label="$4" got
  got=$(slice_steps "$file" "$title")
  if [ "$got" = "$expected" ]; then pass "$label"; else fail "$label" "got '$got'"; fi
}
expect_group() {
  local file="$1" title="$2" group="$3" expected="$4" label="$5" got
  got=$(slice_group "$file" "$title" "$group")
  if [ "$got" = "$expected" ]; then pass "$label"; else fail "$label" "got '$got'"; fi
}

echo ""
echo "=== Test: an automation, translation or flow test compiles with no adapter ==="
if ! (cd "$SLICE_GWT" && REVENTLESS_EMIT_SIDECAR=1 npx rescript build 2>&1); then
  fail "slice GWT" "the package did not compile"
else
  pass "FromSlice(<Spec>, <Spec>_Automation / _Translation) is inferred and compiles"
  pass "…after a body the test applies itself, under the body's name"
  AJ="$SLICE_GWT/src/Automation/AutoShip_GWT.gwt.json"
  OJ="$SLICE_GWT/src/OutboundTranslation/Geocode_GWT.gwt.json"
  IJ="$SLICE_GWT/src/InboundTranslation/Import_GWT.gwt.json"
  FJ="$SLICE_GWT/src/Flow/ShopFlow_GWT.gwt.json"
  assert_js_contains "$AJ" '"componentKind": "Automation"' "componentKind is the folder's kind"
  assert_js_contains "$FJ" '"componentKind": "Flow"' "…for a flow too"

  echo ""
  echo "=== Test: the scenario sidecar reads the automation verbs ==="
  expect_steps "$AJ" "collect" "Dcb.whenCollect:Event:OrderPlaced Dcb.thenTodos:Todo:o1" \
    "givenEvent → whenCollect: the event moves to when; a to-do per item"
  expect_group "$AJ" "collect" "given" "" "…and leaves given"
  expect_steps "$AJ" "resolve" "Dcb.whenResolve:Event:OrderShipped Dcb.thenResolved:Resolved:o1" \
    "testSync is harvested; whenResolve → thenResolved"
  expect_steps "$AJ" "process" "givenTodo:Todo:o1 whenProcess:Process: thenCommand:Command:ShipOrder" \
    "givenTodo → whenProcess → thenCommand"
  expect_steps "$AJ" "exhausted" "givenTodo:Todo:o1 whenExhausted:Exhausted: thenNoCommand:NoCommand:" \
    "whenExhausted → thenNoCommand"
  expect_steps "$AJ" "sweep" \
    "givenEvents:Event:OrderPlaced givenEvents:Event:OrderShipped whenSweep:Sweep: thenCommands:Command:ShipOrder andThenEvents:Event:OrderShipped thenScenarioTodos:NoTodo:" \
    "a sweep: event(e) unwrapped, the events after it a step of their own"
  expect_group "$AJ" "sweep" "when" "Sweep: Event:OrderShipped" "…and the when group is the sweep and the events after it"
  expect_group "$AJ" "sweep over the view" "given" "Event:OrderPlaced Event:OrderPlaced Event:OrderPlaced" \
    "givenEvents, givenViewEvents and givenViewEventsAt are one given"
  expect_group "$AJ" "sweep over the view" "when" "Sweep: Event:OrderShipped Event:OrderShipped Sweep:" \
    "a tick, the events after it and a later sweep are one when"
  assert_js_contains "$AJ" '\[ "at", { "kind": "string", "value": "2026-12-01T15:50:00Z" } \]' \
    "a tick's moment, piped through Date.getTime, is its ISO instant"
  assert_js_contains "$AJ" '"view": true' "givenViewEvents' events are marked as the view's"

  echo ""
  echo "=== Test: the scenario sidecar reads the outbound verbs ==="
  expect_steps "$OJ" "translated" \
    "givenTodo:Todo:c1 givenCapabilities:Capabilities: whenTranslated:Process: thenSent:Sent:Geocoded thenTodoStatus:TodoStatus:Completed" \
    "givenCapabilities → whenTranslated → thenSent, thenTodoStatus"
  expect_group "$OJ" "translated" "given" "Todo:c1" "capabilities stay out of the given group"
  expect_steps "$OJ" "retried" \
    "givenTodo:Todo:c1 whenTranslateRetrying:Process: thenTodoStatus:TodoStatus:Failed thenRetryRecorded:Retries:2" \
    "whenTranslateRetrying → thenRetryRecorded"
  expect_steps "$OJ" "mocked" "givenTodo:Todo:c1 whenTranslateMocked:Process: thenNothingSent:NothingSent:" \
    "whenTranslateMocked → thenNothingSent"
  expect_steps "$OJ" "exhausted" \
    "givenTodo:Todo:c1 whenExhausted:Exhausted:timeout thenCommand:Command:MarkUnresolvable" \
    "whenExhausted(~lastError) names the error"

  echo ""
  echo "=== Test: the scenario sidecar reads the inbound verbs ==="
  expect_steps "$IJ" "input" "whenInput:Input:externalInput thenCommands:Command:AddProduct" \
    "whenInput(record) → thenCommands"
  assert_js_contains "$IJ" '\[ "unitPrice", { "kind": "int", "value": 1999 } \]' \
    "whenInput records the record's entries, not opaque"
  assert_js_not_contains "$IJ" '"Opaque"' "nothing in an inbound test is opaque"
  expect_steps "$IJ" "received" "whenReceived:Input:externalInput thenRefusedInput:InputRefused:title" \
    "whenReceived(json) → thenRefusedInput"
  assert_js_contains "$IJ" '\[ "sku", { "kind": "string", "value": "SKU-1" } \]' \
    "a JSON literal's entries are read"
  expect_steps "$IJ" "not understood" "whenInput:Input:externalInput thenNotUnderstood:NotUnderstood:SKU is required" \
    "thenNotUnderstood"
  expect_steps "$IJ" "no command" "whenInput:Input:externalInput thenNoCommand:NoCommand:" "thenNoCommand"

  echo ""
  echo "=== Test: a flow with two whenCommands keeps both, in order ==="
  expect_steps "$FJ" "place and ship" \
    "Place.whenCommand:Command:PlaceOrder Place.thenEvent:Event:OrderPlaced Auto.whenReacts:Sweep: Auto.thenIssuesCommand:Command:ShipOrder Ship.whenCommand:Command:ShipOrder Ship.thenEvent:Event:OrderShipped" \
    "every act of the flow, each with the module it runs through"
  expect_group "$FJ" "place and ship" "when" "Command:ShipOrder" "the when group keeps the last act"
fi

# ─── The source reader (reventless-ppx-read) ─────────────────────────
#
# docs/plans/done/source-reader-with-spans.md. The reader is built by the dune build
# above; bsc is the workspace's own.

echo ""
echo "=== Test: the source reader over examples/online-shop-hybrid ==="
# REVENTLESS_PPX_READ_BIN points at a published reader, as REVENTLESS_PPX_BIN does
# for the PPX (publish-ppx.yml's drift guard).
READER="${REVENTLESS_PPX_READ_BIN:-$PPX_DIR/src/_build/default/read/read.exe}"
while IFS= read -r line; do
  case "$line" in
    ok:*) pass "${line#ok: }" ;;
    FAIL:*) fail "${line#FAIL: }" "see above" ;;
    *) echo "$line" ;;
  esac
done < <(node "$PPX_DIR/test/reader-spans.mjs" "$READER" "$REPO_ROOT" 2>&1)

echo ""
echo "=== Test: the source reader reads markers and a verb without parentheses ==="
READ_DIR="$TMPDIR/reader"
mkdir -p "$READ_DIR"
cat > "$READ_DIR/Marker_GWT.res" <<'EOF'
@@reventless.gwt

describe("PlaceOrder", () => {
  // scenario-id: 7f3a
  test("marked", () => givenEvents([])->whenCmd(PlaceOrder({orderId: o1}))->thenNoEvent)

  test("unmarked", () => givenEvents([])->whenCmd(PlaceOrder({orderId: o2}))->thenNoEvent)
})
EOF
BSC=$(find "$REPO_ROOT/node_modules/@rescript" -path '*/bin/bsc.exe' | head -1)
READ_OUT=$("$READER" --bsc "$BSC" "$READ_DIR/Marker_GWT.res")
echo "$READ_OUT" > "$READ_DIR/Marker_GWT.read.json"
assert_js_contains "$READ_DIR/Marker_GWT.read.json" '"title":"marked","scenarioId":"7f3a"' \
  "the marker above a test is its scenario id"
assert_js_contains "$READ_DIR/Marker_GWT.read.json" '"title":"unmarked","scenarioId":null' \
  "a test without a marker has none"
assert_js_contains "$READ_DIR/Marker_GWT.read.json" '{"verb":"thenNoEvent","args":\[\]}' \
  "->thenNoEvent is a step with no values"
printf 'let x = f(~qty=-2, -.3.5, 3 - 1)\n' > "$READ_DIR/Negative.res"
"$READER" --bsc "$BSC" "$READ_DIR/Negative.res" > "$READ_DIR/Negative.read.json"
assert_js_contains "$READ_DIR/Negative.read.json" '"value":"-2","span":{"start":[0-9]*,"end":[0-9]*},"text":"-2"' \
  "a negative constant's span starts at its minus"
assert_js_contains "$READ_DIR/Negative.read.json" '"value":"-3.5","span":{"start":[0-9]*,"end":[0-9]*},"text":"-.3.5"' \
  "a negative float's span starts at its -."
assert_js_contains "$READ_DIR/Negative.read.json" '"text":"3 - 1"' "a subtraction is left as it is"
printf 'let a = f("Thanks — we have it", 7)\nlet b = f("😀", 8)\nlet c = f(/* é */ 9)\n' > "$READ_DIR/Unicode.res"
"$READER" --bsc "$BSC" "$READ_DIR/Unicode.res" > "$READ_DIR/Unicode.read.json"
for v in 7 8 9; do
  assert_js_contains "$READ_DIR/Unicode.read.json" "\"value\":\"$v\",\"span\":{\"start\":[0-9]*,\"end\":[0-9]*},\"text\":\"$v\"" \
    "a value after non-ASCII text on its line is spanned in bytes ($v)"
done
printf 'let synced = (~id, ~name, ~price=2500.0, ()) => (id, name, price)\n' > "$READ_DIR/Builder.res"
"$READER" --bsc "$BSC" "$READ_DIR/Builder.res" > "$READ_DIR/Builder.read.json"
assert_js_contains "$READ_DIR/Builder.read.json" '"label":"~id","default":null' \
  "a labelled parameter has no default"
assert_js_contains "$READ_DIR/Builder.read.json" '"label":"?price","default":{"kind":"float","value":"2500.0"' \
  "a parameter with a default is optional and carries its default"
echo 'let x = (' > "$READ_DIR/Broken.res"
if "$READER" --bsc "$BSC" "$READ_DIR/Broken.res" >/dev/null 2>&1; then
  fail "a file bsc cannot parse" "the reader exited 0"
else
  pass "a file bsc cannot parse exits non-zero"
fi

echo ""
echo "=== Test: the reader prints the vocabulary ==="
# docs/plans/done/attribute-vocabulary-from-the-ppx.md. The version is the release's,
# so the golden holds a placeholder for it.
VOCAB_OUT="$READ_DIR/vocabulary.json"
if ! "$READER" --vocabulary > "$VOCAB_OUT"; then
  fail "--vocabulary" "the reader exited non-zero"
elif ! grep -qE '^  "version": "[^"]+",$' "$VOCAB_OUT"; then
  fail "--vocabulary" "no version (the reader found no package.json above itself)"
elif diff <(sed -E '2s/"version": "[^"]*"/"version": "<version>"/' "$VOCAB_OUT") \
     "$PPX_DIR/test/golden/vocabulary.golden.json"; then
  pass "--vocabulary matches test/golden/vocabulary.golden.json"
else
  fail "--vocabulary" "differs from test/golden (refresh it in the commit that changes Vocabulary.ml)"
fi

echo ""
echo "─────────────────────────"
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
