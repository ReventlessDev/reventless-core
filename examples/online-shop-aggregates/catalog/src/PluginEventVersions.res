// AUTO-GENERATED — do not edit. Run `npm run generate` to update.
// The old versions of the Catalog plugin's events, registered as this module
// loads. `Plugin.res` uses it, and a deployed function loads it on its own.

let eventVersions: array<Reventless.EventVersions.t> = Array.flat([Category_Versions.versions])
let () = Reventless.EventVersions.register(
  ~slicesLog="CatalogDcbEventLog",
  ~aggregates=[Category.name, Product.name, ProductDemand.name],
  ~moduleUrl="@reventlessdev/online-shop-aggregates-catalog/src/PluginEventVersions.res.mjs",
  eventVersions,
)
