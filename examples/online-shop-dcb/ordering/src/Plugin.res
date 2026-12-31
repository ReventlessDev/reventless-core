// AUTO-GENERATED — do not edit. Run `npm run generate` to update.

@val external uiBundleUrl: option<string> = "process.env.ORDERING_UI_BUNDLE_URL"

let dcbSliceSchemas: array<Reventless.DcbTag.sliceSchemas> = [
  {
    name: CancelOrder.name,
    commandSchema: CancelOrder.commandSchema->S.castToUnknown,
    consumedEventSchema: CancelOrder.consumedEventSchema->S.castToUnknown,
    eventSchema: CancelOrder.eventSchema->S.castToUnknown,
    moduleUrl: CancelOrder.moduleUrl,
  },
  {
    name: ChangeAddress.name,
    commandSchema: ChangeAddress.commandSchema->S.castToUnknown,
    consumedEventSchema: ChangeAddress.consumedEventSchema->S.castToUnknown,
    eventSchema: ChangeAddress.eventSchema->S.castToUnknown,
    moduleUrl: ChangeAddress.moduleUrl,
  },
  {
    name: ChangeEmail.name,
    commandSchema: ChangeEmail.commandSchema->S.castToUnknown,
    consumedEventSchema: ChangeEmail.consumedEventSchema->S.castToUnknown,
    eventSchema: ChangeEmail.eventSchema->S.castToUnknown,
    moduleUrl: ChangeEmail.moduleUrl,
  },
  {
    name: DeactivateCustomer.name,
    commandSchema: DeactivateCustomer.commandSchema->S.castToUnknown,
    consumedEventSchema: DeactivateCustomer.consumedEventSchema->S.castToUnknown,
    eventSchema: DeactivateCustomer.eventSchema->S.castToUnknown,
    moduleUrl: DeactivateCustomer.moduleUrl,
  },
  {
    name: PlaceOrder.name,
    commandSchema: PlaceOrder.commandSchema->S.castToUnknown,
    consumedEventSchema: PlaceOrder.consumedEventSchema->S.castToUnknown,
    eventSchema: PlaceOrder.eventSchema->S.castToUnknown,
    moduleUrl: PlaceOrder.moduleUrl,
  },
  {
    name: RegisterCustomer.name,
    commandSchema: RegisterCustomer.commandSchema->S.castToUnknown,
    consumedEventSchema: RegisterCustomer.consumedEventSchema->S.castToUnknown,
    eventSchema: RegisterCustomer.eventSchema->S.castToUnknown,
    moduleUrl: RegisterCustomer.moduleUrl,
  },
  {
    name: ShipOrder.name,
    commandSchema: ShipOrder.commandSchema->S.castToUnknown,
    consumedEventSchema: ShipOrder.consumedEventSchema->S.castToUnknown,
    eventSchema: ShipOrder.eventSchema->S.castToUnknown,
    moduleUrl: ShipOrder.moduleUrl,
  },
  {
    name: SyncCatalogProduct.name,
    commandSchema: SyncCatalogProduct.commandSchema->S.castToUnknown,
    consumedEventSchema: SyncCatalogProduct.consumedEventSchema->S.castToUnknown,
    eventSchema: SyncCatalogProduct.eventSchema->S.castToUnknown,
    moduleUrl: SyncCatalogProduct.moduleUrl,
  },
]

let eventVersions: array<Reventless.EventVersions.t> = Array.flat([PlaceOrder_Versions.versions])
let () = Reventless.EventVersions.register(
  ~slicesLog="OrderingDcbEventLog",
  ~aggregates=[],
  eventVersions,
)

module Make = (Platform: ReventlessInfra.Platform.T) => {
  // StateChangeSlices
  module CancelOrderSlice = Platform.StateChangeSlice.Make(CancelOrder, CancelOrder_Decision)
  module ChangeAddressSlice = Platform.StateChangeSlice.Make(ChangeAddress, ChangeAddress_Decision)
  module ChangeEmailSlice = Platform.StateChangeSlice.Make(ChangeEmail, ChangeEmail_Decision)
  module DeactivateCustomerSlice = Platform.StateChangeSlice.Make(
    DeactivateCustomer,
    DeactivateCustomer_Decision,
  )
  module PlaceOrderSlice = Platform.StateChangeSlice.Make(PlaceOrder, PlaceOrder_Decision)
  module RegisterCustomerSlice = Platform.StateChangeSlice.Make(
    RegisterCustomer,
    RegisterCustomer_Decision,
  )
  module ShipOrderSlice = Platform.StateChangeSlice.Make(ShipOrder, ShipOrder_Decision)
  module SyncCatalogProductSlice = Platform.StateChangeSlice.Make(
    SyncCatalogProduct,
    SyncCatalogProduct_Decision,
  )

  // StateViewSlices
  module AvailableProductsSlice = Platform.StateViewSlice.Make(
    AvailableProducts,
    AvailableProducts_Projection,
  )
  module CustomersSlice = Platform.StateViewSlice.Make(Customers, Customers_Projection)
  module OrdersSlice = Platform.StateViewSlice.Make(Orders, Orders_Projection)

  // AutomationSlices
  module AutoShipOrderSlice = Platform.AutomationSlice.Make(AutoShipOrder, AutoShipOrder_Automation)

  // OutboundTranslationSlices
  module SendOrderConfirmationSlice = Platform.OutboundTranslationSlice.Make(
    SendOrderConfirmation,
    SendOrderConfirmation_Translation,
  )

  // ExtensionPoints
  module Orders_ExtensionPoint = Platform.ExtensionPoint.Make(Orders_ExtensionPointMapping)

  // Extensions
  module Products_Extension = Platform.Extension.Make(Products_Extension.Mapping)

  let pluginStructure = Platform.Plugin.makePluginDefinition(
    ~name="Ordering",
    ~stateViewSlices=[module(AvailableProductsSlice), module(CustomersSlice), module(OrdersSlice)],
    ~stateChangeSlices=[
      module(CancelOrderSlice),
      module(ChangeAddressSlice),
      module(ChangeEmailSlice),
      module(DeactivateCustomerSlice),
      module(PlaceOrderSlice),
      module(RegisterCustomerSlice),
      module(ShipOrderSlice),
      module(SyncCatalogProductSlice),
    ],
    ~automationSlices=[module(AutoShipOrderSlice)],
    ~outboundTranslationSlices=[module(SendOrderConfirmationSlice)],
    ~extensions=[module(Products_Extension)],
    ~extensionPoints=[module(Orders_ExtensionPointMapping)],
    ~componentChapters=Dict.fromArray([
      ("AutoShipOrder", "Order"),
      ("AvailableProducts", "CatalogProduct"),
      ("CancelOrder", "Order"),
      ("ChangeAddress", "Customer"),
      ("ChangeEmail", "Customer"),
      ("Customers", "Customer"),
      ("DeactivateCustomer", "Customer"),
      ("Orders", "Order"),
      ("PlaceOrder", "Order"),
      ("RegisterCustomer", "Customer"),
      ("SendOrderConfirmation", "Order"),
      ("ShipOrder", "Order"),
      ("SyncCatalogProduct", "CatalogProduct"),
    ]),
    ~lifecycleModel=LifecycleModel.model,
    ~identities=[CustomerId.key, OrderId.key],
  )

  let make = () =>
    Platform.Plugin.make(
      ~name="Ordering",
      ~heartbeatInterval=5,
      ~extensionPoints=[module(Orders_ExtensionPoint)],
      ~extensions=[module(Products_Extension)],
      ~stateChangeSlices=[
        module(CancelOrderSlice),
        module(ChangeAddressSlice),
        module(ChangeEmailSlice),
        module(DeactivateCustomerSlice),
        module(PlaceOrderSlice),
        module(RegisterCustomerSlice),
        module(ShipOrderSlice),
        module(SyncCatalogProductSlice),
      ],
      ~stateViewSlices=[
        module(AvailableProductsSlice),
        module(CustomersSlice),
        module(OrdersSlice),
      ],
      ~automationSlices=[module(AutoShipOrderSlice)],
      ~outboundTranslationSlices=[module(SendOrderConfirmationSlice)],
      ~pluginStructure,
      ~uiFragments=?uiBundleUrl->Option.map(url =>
        Platform.Plugin.makeAutoUIManifest(
          ~remoteEntryUrl=url,
          ~name="Ordering",
          ~pluginStructure,
          ~readModelPositions=["platform-summary"],
          ~aggregatePositions=["resource-detail"],
        )
      ),
    )
}
