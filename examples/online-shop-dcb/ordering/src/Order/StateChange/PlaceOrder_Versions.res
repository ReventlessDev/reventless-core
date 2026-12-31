@@reventless.versions

module OrderPlaced = {
  module V1 = {
    @schema
    type event =
      | OrderPlaced({
          orderId: OrderId.t,
          customerId: CustomerId.t,
          productIds: array<CatalogSpec.ProductId.t>,
        })

    // `productIds` is now called `items`.
    let upcast = (OrderPlaced({orderId, customerId, productIds})) => Next.OrderPlaced({
      orderId,
      customerId,
      items: productIds,
    })
  }
}
