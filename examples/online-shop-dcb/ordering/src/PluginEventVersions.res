// AUTO-GENERATED — do not edit. Run `npm run generate` to update.
// The old versions of the Ordering plugin's events, registered as this module
// loads. `Plugin.res` uses it, and a deployed function loads it on its own.

let eventVersions: array<Reventless.EventVersions.t> = Array.flat([PlaceOrder_Versions.versions])
let () = Reventless.EventVersions.register(
  ~slicesLog="OrderingDcbEventLog",
  ~aggregates=[],
  ~moduleUrl="@reventlessdev/online-shop-dcb-ordering/src/PluginEventVersions.res.mjs",
  eventVersions,
)
