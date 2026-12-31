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
    name: EmailVerificationChallenges.name,
    commandSchema: EmailVerificationChallenges.commandSchema->S.castToUnknown,
    consumedEventSchema: EmailVerificationChallenges.consumedEventSchema->S.castToUnknown,
    eventSchema: EmailVerificationChallenges.eventSchema->S.castToUnknown,
    moduleUrl: EmailVerificationChallenges.moduleUrl,
  },
  {
    name: NotificationPreferences.name,
    commandSchema: NotificationPreferences.commandSchema->S.castToUnknown,
    consumedEventSchema: NotificationPreferences.consumedEventSchema->S.castToUnknown,
    eventSchema: NotificationPreferences.eventSchema->S.castToUnknown,
    moduleUrl: NotificationPreferences.moduleUrl,
  },
  {
    name: NotificationSourceClaims.name,
    commandSchema: NotificationSourceClaims.commandSchema->S.castToUnknown,
    consumedEventSchema: NotificationSourceClaims.consumedEventSchema->S.castToUnknown,
    eventSchema: NotificationSourceClaims.eventSchema->S.castToUnknown,
    moduleUrl: NotificationSourceClaims.moduleUrl,
  },
  {
    name: PlaceOrder.name,
    commandSchema: PlaceOrder.commandSchema->S.castToUnknown,
    consumedEventSchema: PlaceOrder.consumedEventSchema->S.castToUnknown,
    eventSchema: PlaceOrder.eventSchema->S.castToUnknown,
    moduleUrl: PlaceOrder.moduleUrl,
  },
  {
    name: SetShippingFee.name,
    commandSchema: SetShippingFee.commandSchema->S.castToUnknown,
    consumedEventSchema: SetShippingFee.consumedEventSchema->S.castToUnknown,
    eventSchema: SetShippingFee.eventSchema->S.castToUnknown,
    moduleUrl: SetShippingFee.moduleUrl,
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

let eventVersions: array<Reventless.EventVersions.t> = Array.flat([])
let () = Reventless.EventVersions.register(
  ~slicesLog="OrderingDcbEventLog",
  ~aggregates=[Customer.name],
  eventVersions,
)

let aggregateEventSchemas: array<(string, S.t<unknown>)> = [
  (Customer.name, Customer.eventSchema->S.castToUnknown),
]

module Make = (Platform: ReventlessInfra.Platform.T) => {
  // StateChangeSlices
  module CancelOrderSlice = Platform.StateChangeSlice.Make(CancelOrder, CancelOrder_Decision)
  module EmailVerificationChallengesSlice = Platform.StateChangeSlice.Make(
    EmailVerificationChallenges,
    EmailVerificationChallenges_Decision,
  )
  module NotificationPreferencesSlice = Platform.StateChangeSlice.Make(
    NotificationPreferences,
    NotificationPreferences_Decision,
  )
  module NotificationSourceClaimsSlice = Platform.StateChangeSlice.Make(
    NotificationSourceClaims,
    NotificationSourceClaims_Decision,
  )
  module PlaceOrderSlice = Platform.StateChangeSlice.Make(PlaceOrder, PlaceOrder_Decision)
  module SetShippingFeeSlice = Platform.StateChangeSlice.Make(
    SetShippingFee,
    SetShippingFee_Decision,
  )
  module ShipOrderSlice = Platform.StateChangeSlice.Make(ShipOrder, ShipOrder_Decision)
  module SyncCatalogProductSlice = Platform.StateChangeSlice.Make(
    SyncCatalogProduct,
    SyncCatalogProduct_Decision,
  )

  // StateViewSliceStreams
  module AvailableProductsStreamSlice = Platform.StateViewSliceStream.Make(
    AvailableProducts,
    AvailableProducts_Projection,
  )
  module NoticesStreamSlice = Platform.StateViewSliceStream.Make(Notices, Notices_Projection)
  module NotificationDeliveriesStreamSlice = Platform.StateViewSliceStream.Make(
    NotificationDeliveries,
    NotificationDeliveries_Projection,
  )
  module NotificationSubscriptionsStreamSlice = Platform.StateViewSliceStream.Make(
    NotificationSubscriptions,
    NotificationSubscriptions_Projection,
  )
  module OrdersStreamSlice = Platform.StateViewSliceStream.Make(Orders, Orders_Projection)

  // AutomationSlices
  module AutoShipOrderSlice = Platform.AutomationSlice.Make(AutoShipOrder, AutoShipOrder_Automation)
  module CancelUnshippedOrderSlice = Platform.AutomationSlice.Make(
    CancelUnshippedOrder,
    CancelUnshippedOrder_Automation,
  )
  module HeldNotificationReleaseSlice = Platform.AutomationSlice.Make(
    HeldNotificationRelease,
    HeldNotificationRelease_Automation,
  )
  module MarketingDigestSlice = Platform.AutomationSlice.Make(
    MarketingDigest,
    MarketingDigest_Automation,
  )
  module NotificationIntakeSlice = Platform.AutomationSlice.Make(
    NotificationIntake,
    NotificationIntake_Automation,
  )

  // OutboundTranslationSlices
  module AnnounceRecipientContactSlice = Platform.OutboundTranslationSlice.Make(
    AnnounceRecipientContact,
    AnnounceRecipientContact_Translation,
  )
  module GeocodeCustomerAddressSlice = Platform.OutboundTranslationSlice.Make(
    GeocodeCustomerAddress,
    GeocodeCustomerAddress_Translation,
  )
  module SendNotificationSlice = Platform.OutboundTranslationSlice.Make(
    SendNotification,
    SendNotification_Translation,
  )
  module VerifyCustomerEmailSlice = Platform.OutboundTranslationSlice.Make(
    VerifyCustomerEmail,
    VerifyCustomerEmail_Translation,
  )

  // Aggregates
  module CustomerAggregate = Platform.Aggregate.Make(
    Customer,
    Customer_Decision,
    ReventlessInfra.NoEventMappings.Make(Customer),
  )

  // ReadModels
  module CustomersReadModel = Platform.ReadModelStream.Make(Customers, Customers_Projections)

  // ExtensionPoints
  module Orders_ExtensionPoint = Platform.ExtensionPoint.Make(Orders_ExtensionPointMapping)

  // Extensions
  module Products_Extension = Platform.Extension.Make(Products_Extension.Mapping)

  let pluginStructure = Platform.Plugin.makePluginDefinition(
    ~name="Ordering",
    ~aggregates=[module(CustomerAggregate)],
    ~readModels=[module(CustomersReadModel)],
    ~stateViewSlices=[
      module(AvailableProductsStreamSlice),
      module(NoticesStreamSlice),
      module(NotificationDeliveriesStreamSlice),
      module(NotificationSubscriptionsStreamSlice),
      module(OrdersStreamSlice),
    ],
    ~stateChangeSlices=[
      module(CancelOrderSlice),
      module(EmailVerificationChallengesSlice),
      module(NotificationPreferencesSlice),
      module(NotificationSourceClaimsSlice),
      module(PlaceOrderSlice),
      module(SetShippingFeeSlice),
      module(ShipOrderSlice),
      module(SyncCatalogProductSlice),
    ],
    ~automationSlices=[
      module(AutoShipOrderSlice),
      module(CancelUnshippedOrderSlice),
      module(HeldNotificationReleaseSlice),
      module(MarketingDigestSlice),
      module(NotificationIntakeSlice),
    ],
    ~outboundTranslationSlices=[
      module(AnnounceRecipientContactSlice),
      module(GeocodeCustomerAddressSlice),
      module(SendNotificationSlice),
      module(VerifyCustomerEmailSlice),
    ],
    ~extensions=[module(Products_Extension)],
    ~extensionPoints=[module(Orders_ExtensionPointMapping)],
    ~componentChapters=Dict.fromArray([
      ("AnnounceRecipientContact", "Notification"),
      ("AutoShipOrder", "Order"),
      ("AvailableProducts", "CatalogProduct"),
      ("CancelOrder", "Order"),
      ("CancelUnshippedOrder", "Order"),
      ("Customer", "Customer"),
      ("Customers", "Customer"),
      ("EmailVerificationChallenges", "Customer"),
      ("GeocodeCustomerAddress", "Customer"),
      ("HeldNotificationRelease", "Notification"),
      ("MarketingDigest", "Notification"),
      ("Notices", "Notification"),
      ("NotificationDeliveries", "Notification"),
      ("NotificationIntake", "Notification"),
      ("NotificationPreferences", "Notification"),
      ("NotificationSourceClaims", "Notification"),
      ("NotificationSubscriptions", "Notification"),
      ("Orders", "Order"),
      ("PlaceOrder", "Order"),
      ("SendNotification", "Notification"),
      ("SetShippingFee", "Shipping"),
      ("ShipOrder", "Order"),
      ("SyncCatalogProduct", "CatalogProduct"),
      ("VerifyCustomerEmail", "Customer"),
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
      ~aggregates=[module(CustomerAggregate)],
      ~readModels=[module(CustomersReadModel)],
      ~stateChangeSlices=[
        module(CancelOrderSlice),
        module(EmailVerificationChallengesSlice),
        module(NotificationPreferencesSlice),
        module(NotificationSourceClaimsSlice),
        module(PlaceOrderSlice),
        module(SetShippingFeeSlice),
        module(ShipOrderSlice),
        module(SyncCatalogProductSlice),
      ],
      ~stateViewSlices=[
        module(AvailableProductsStreamSlice),
        module(NoticesStreamSlice),
        module(NotificationDeliveriesStreamSlice),
        module(NotificationSubscriptionsStreamSlice),
        module(OrdersStreamSlice),
      ],
      ~automationSlices=[
        module(AutoShipOrderSlice),
        module(CancelUnshippedOrderSlice),
        module(HeldNotificationReleaseSlice),
        module(MarketingDigestSlice),
        module(NotificationIntakeSlice),
      ],
      ~outboundTranslationSlices=[
        module(AnnounceRecipientContactSlice),
        module(GeocodeCustomerAddressSlice),
        module(SendNotificationSlice),
        module(VerifyCustomerEmailSlice),
      ],
      ~pluginStructure,
      ~componentRuntime=Dict.fromArray([
        ("Customers", {ReventlessInfra.RuntimeHints.memorySize: 2048}),
        ("Customer", {ReventlessInfra.RuntimeHints.memorySize: 1536}),
        ("PlaceOrder", {ReventlessInfra.RuntimeHints.memorySize: 768, timeout: 60}),
        ("Orders", {ReventlessInfra.RuntimeHints.memorySize: 1024}),
      ]),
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
