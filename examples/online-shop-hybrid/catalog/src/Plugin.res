// AUTO-GENERATED — do not edit. Run `npm run generate` to update.

@val external uiBundleUrl: option<string> = "process.env.CATALOG_UI_BUNDLE_URL"

let dcbSliceSchemas: array<Reventless.DcbTag.sliceSchemas> = [
  {
    name: AddCategory.name,
    commandSchema: AddCategory.commandSchema->S.castToUnknown,
    consumedEventSchema: AddCategory.consumedEventSchema->S.castToUnknown,
    eventSchema: AddCategory.eventSchema->S.castToUnknown,
    moduleUrl: AddCategory.moduleUrl,
  },
  {
    name: AddProduct.name,
    commandSchema: AddProduct.commandSchema->S.castToUnknown,
    consumedEventSchema: AddProduct.consumedEventSchema->S.castToUnknown,
    eventSchema: AddProduct.eventSchema->S.castToUnknown,
    moduleUrl: AddProduct.moduleUrl,
  },
  {
    name: AnnounceSale.name,
    commandSchema: AnnounceSale.commandSchema->S.castToUnknown,
    consumedEventSchema: AnnounceSale.consumedEventSchema->S.castToUnknown,
    eventSchema: AnnounceSale.eventSchema->S.castToUnknown,
    moduleUrl: AnnounceSale.moduleUrl,
  },
  {
    name: ApplySalePrice.name,
    commandSchema: ApplySalePrice.commandSchema->S.castToUnknown,
    consumedEventSchema: ApplySalePrice.consumedEventSchema->S.castToUnknown,
    eventSchema: ApplySalePrice.eventSchema->S.castToUnknown,
    moduleUrl: ApplySalePrice.moduleUrl,
  },
  {
    name: ArchiveCategory.name,
    commandSchema: ArchiveCategory.commandSchema->S.castToUnknown,
    consumedEventSchema: ArchiveCategory.consumedEventSchema->S.castToUnknown,
    eventSchema: ArchiveCategory.eventSchema->S.castToUnknown,
    moduleUrl: ArchiveCategory.moduleUrl,
  },
  {
    name: ArchiveProduct.name,
    commandSchema: ArchiveProduct.commandSchema->S.castToUnknown,
    consumedEventSchema: ArchiveProduct.consumedEventSchema->S.castToUnknown,
    eventSchema: ArchiveProduct.eventSchema->S.castToUnknown,
    moduleUrl: ArchiveProduct.moduleUrl,
  },
  {
    name: CategoryImages.name,
    commandSchema: CategoryImages.commandSchema->S.castToUnknown,
    consumedEventSchema: CategoryImages.consumedEventSchema->S.castToUnknown,
    eventSchema: CategoryImages.eventSchema->S.castToUnknown,
    moduleUrl: CategoryImages.moduleUrl,
  },
  {
    name: ChangeProductDescription.name,
    commandSchema: ChangeProductDescription.commandSchema->S.castToUnknown,
    consumedEventSchema: ChangeProductDescription.consumedEventSchema->S.castToUnknown,
    eventSchema: ChangeProductDescription.eventSchema->S.castToUnknown,
    moduleUrl: ChangeProductDescription.moduleUrl,
  },
  {
    name: ChangeProductName.name,
    commandSchema: ChangeProductName.commandSchema->S.castToUnknown,
    consumedEventSchema: ChangeProductName.consumedEventSchema->S.castToUnknown,
    eventSchema: ChangeProductName.eventSchema->S.castToUnknown,
    moduleUrl: ChangeProductName.moduleUrl,
  },
  {
    name: ChangeProductPrice.name,
    commandSchema: ChangeProductPrice.commandSchema->S.castToUnknown,
    consumedEventSchema: ChangeProductPrice.consumedEventSchema->S.castToUnknown,
    eventSchema: ChangeProductPrice.eventSchema->S.castToUnknown,
    moduleUrl: ChangeProductPrice.moduleUrl,
  },
  {
    name: DiscontinueProduct.name,
    commandSchema: DiscontinueProduct.commandSchema->S.castToUnknown,
    consumedEventSchema: DiscontinueProduct.consumedEventSchema->S.castToUnknown,
    eventSchema: DiscontinueProduct.eventSchema->S.castToUnknown,
    moduleUrl: DiscontinueProduct.moduleUrl,
  },
  {
    name: ProductImages.name,
    commandSchema: ProductImages.commandSchema->S.castToUnknown,
    consumedEventSchema: ProductImages.consumedEventSchema->S.castToUnknown,
    eventSchema: ProductImages.eventSchema->S.castToUnknown,
    moduleUrl: ProductImages.moduleUrl,
  },
  {
    name: RecordProductDemand.name,
    commandSchema: RecordProductDemand.commandSchema->S.castToUnknown,
    consumedEventSchema: RecordProductDemand.consumedEventSchema->S.castToUnknown,
    eventSchema: RecordProductDemand.eventSchema->S.castToUnknown,
    moduleUrl: RecordProductDemand.moduleUrl,
  },
  {
    name: RenameCategory.name,
    commandSchema: RenameCategory.commandSchema->S.castToUnknown,
    consumedEventSchema: RenameCategory.consumedEventSchema->S.castToUnknown,
    eventSchema: RenameCategory.eventSchema->S.castToUnknown,
    moduleUrl: RenameCategory.moduleUrl,
  },
  {
    name: UnarchiveCategory.name,
    commandSchema: UnarchiveCategory.commandSchema->S.castToUnknown,
    consumedEventSchema: UnarchiveCategory.consumedEventSchema->S.castToUnknown,
    eventSchema: UnarchiveCategory.eventSchema->S.castToUnknown,
    moduleUrl: UnarchiveCategory.moduleUrl,
  },
  {
    name: UnarchiveProduct.name,
    commandSchema: UnarchiveProduct.commandSchema->S.castToUnknown,
    consumedEventSchema: UnarchiveProduct.consumedEventSchema->S.castToUnknown,
    eventSchema: UnarchiveProduct.eventSchema->S.castToUnknown,
    moduleUrl: UnarchiveProduct.moduleUrl,
  },
]

module Make = (Platform: ReventlessInfra.Platform.T) => {
  // StateChangeSlices
  module AddCategorySlice = Platform.StateChangeSlice.Make(AddCategory, AddCategory_Decision)
  module AddProductSlice = Platform.StateChangeSlice.Make(AddProduct, AddProduct_Decision)
  module AnnounceSaleSlice = Platform.StateChangeSlice.Make(AnnounceSale, AnnounceSale_Decision)
  module ApplySalePriceSlice = Platform.StateChangeSlice.Make(
    ApplySalePrice,
    ApplySalePrice_Decision,
  )
  module ArchiveCategorySlice = Platform.StateChangeSlice.Make(
    ArchiveCategory,
    ArchiveCategory_Decision,
  )
  module ArchiveProductSlice = Platform.StateChangeSlice.Make(
    ArchiveProduct,
    ArchiveProduct_Decision,
  )
  module CategoryImagesSlice = Platform.StateChangeSlice.Make(
    CategoryImages,
    CategoryImages_Decision,
  )
  module ChangeProductDescriptionSlice = Platform.StateChangeSlice.Make(
    ChangeProductDescription,
    ChangeProductDescription_Decision,
  )
  module ChangeProductNameSlice = Platform.StateChangeSlice.Make(
    ChangeProductName,
    ChangeProductName_Decision,
  )
  module ChangeProductPriceSlice = Platform.StateChangeSlice.Make(
    ChangeProductPrice,
    ChangeProductPrice_Decision,
  )
  module DiscontinueProductSlice = Platform.StateChangeSlice.Make(
    DiscontinueProduct,
    DiscontinueProduct_Decision,
  )
  module ProductImagesSlice = Platform.StateChangeSlice.Make(ProductImages, ProductImages_Decision)
  module RecordProductDemandSlice = Platform.StateChangeSlice.Make(
    RecordProductDemand,
    RecordProductDemand_Decision,
  )
  module RenameCategorySlice = Platform.StateChangeSlice.Make(
    RenameCategory,
    RenameCategory_Decision,
  )
  module UnarchiveCategorySlice = Platform.StateChangeSlice.Make(
    UnarchiveCategory,
    UnarchiveCategory_Decision,
  )
  module UnarchiveProductSlice = Platform.StateChangeSlice.Make(
    UnarchiveProduct,
    UnarchiveProduct_Decision,
  )

  // StateViewSliceStreams
  module CategoriesStreamSlice = Platform.StateViewSliceStream.Make(
    Categories,
    Categories_Projection,
  )
  module ProductDemandStreamSlice = Platform.StateViewSliceStream.Make(
    ProductDemand,
    ProductDemand_Projection,
  )
  module ProductsStreamSlice = Platform.StateViewSliceStream.Make(Products, Products_Projection)

  // AutomationSlices
  module MarkDownCategoryForSaleSlice = Platform.AutomationSlice.Make(
    MarkDownCategoryForSale,
    MarkDownCategoryForSale_Automation,
  )

  // InboundTranslationSlices
  module ImportProductSlice = Platform.InboundTranslationSlice.Make(
    ImportProduct,
    ImportProduct_Translation,
  )

  // Tasks
  module ImportProductsTask = Platform.Task.Make(ImportProducts)

  // ExtensionPoints
  module Products_ExtensionPoint = Platform.ExtensionPoint.Make(Products_ExtensionPointMapping)

  // Extensions
  module Orders_Extension = Platform.Extension.Make(Orders_Extension.Mapping)

  let pluginStructure = Platform.Plugin.makePluginDefinition(
    ~name="Catalog",
    ~stateViewSlices=[
      module(CategoriesStreamSlice),
      module(ProductDemandStreamSlice),
      module(ProductsStreamSlice),
    ],
    ~stateChangeSlices=[
      module(AddCategorySlice),
      module(AddProductSlice),
      module(AnnounceSaleSlice),
      module(ApplySalePriceSlice),
      module(ArchiveCategorySlice),
      module(ArchiveProductSlice),
      module(CategoryImagesSlice),
      module(ChangeProductDescriptionSlice),
      module(ChangeProductNameSlice),
      module(ChangeProductPriceSlice),
      module(DiscontinueProductSlice),
      module(ProductImagesSlice),
      module(RecordProductDemandSlice),
      module(RenameCategorySlice),
      module(UnarchiveCategorySlice),
      module(UnarchiveProductSlice),
    ],
    ~automationSlices=[module(MarkDownCategoryForSaleSlice)],
    ~inboundTranslationSlices=[module(ImportProductSlice)],
    ~extensions=[module(Orders_Extension)],
    ~extensionPoints=[module(Products_ExtensionPointMapping)],
    ~componentChapters=Dict.fromArray([
      ("AddCategory", "Category"),
      ("AddProduct", "Product"),
      ("AnnounceSale", "Sale"),
      ("ApplySalePrice", "Product"),
      ("ArchiveCategory", "Category"),
      ("ArchiveProduct", "Product"),
      ("Categories", "Category"),
      ("CategoryImages", "Category"),
      ("ChangeProductDescription", "Product"),
      ("ChangeProductName", "Product"),
      ("ChangeProductPrice", "Product"),
      ("DiscontinueProduct", "Product"),
      ("ImportProduct", "Product"),
      ("MarkDownCategoryForSale", "Sale"),
      ("ProductDemand", "ProductDemand"),
      ("ProductImages", "Product"),
      ("Products", "Product"),
      ("RecordProductDemand", "ProductDemand"),
      ("RenameCategory", "Category"),
      ("UnarchiveCategory", "Category"),
      ("UnarchiveProduct", "Product"),
    ]),
    ~lifecycleModel=LifecycleModel.model,
    ~identities=[CategoryId.key, SaleId.key],
  )

  let make = () =>
    Platform.Plugin.make(
      ~name="Catalog",
      ~heartbeatInterval=5,
      ~extensionPoints=[module(Products_ExtensionPoint)],
      ~extensions=[module(Orders_Extension)],
      ~tasks=[module(ImportProductsTask)],
      ~stateChangeSlices=[
        module(AddCategorySlice),
        module(AddProductSlice),
        module(AnnounceSaleSlice),
        module(ApplySalePriceSlice),
        module(ArchiveCategorySlice),
        module(ArchiveProductSlice),
        module(CategoryImagesSlice),
        module(ChangeProductDescriptionSlice),
        module(ChangeProductNameSlice),
        module(ChangeProductPriceSlice),
        module(DiscontinueProductSlice),
        module(ProductImagesSlice),
        module(RecordProductDemandSlice),
        module(RenameCategorySlice),
        module(UnarchiveCategorySlice),
        module(UnarchiveProductSlice),
      ],
      ~stateViewSlices=[
        module(CategoriesStreamSlice),
        module(ProductDemandStreamSlice),
        module(ProductsStreamSlice),
      ],
      ~automationSlices=[module(MarkDownCategoryForSaleSlice)],
      ~inboundTranslationSlices=[module(ImportProductSlice)],
      ~pluginStructure,
      ~uiFragments=?uiBundleUrl->Option.map(url =>
        Platform.Plugin.makeAutoUIManifest(
          ~remoteEntryUrl=url,
          ~name="Catalog",
          ~pluginStructure,
          ~readModelPositions=["platform-summary"],
          ~aggregatePositions=["resource-detail"],
        )
      ),
    )
}
