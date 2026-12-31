@@reventless.versions

module ProductListed = {
  module V2 = {
    @schema
    type event = ProductListed({productId: string, title: string})

    // Before drafts existed, every listed product was listed.
    let upcast = (ProductListed({productId, title})) => Next.ProductListed({
      productId,
      title,
      listed: true,
    })
  }

  module V1 = {
    @schema
    type event = ProductListed({productId: string, name: string})

    // `name` is now called `title`.
    let upcast = (ProductListed({productId, name})) => Next.ProductListed({productId, title: name})
  }
}
