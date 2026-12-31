@@reventless.versions

module Added = {
  module V1 = {
    @schema
    type event = Added({name: string})

    // Before categories could be featured, none was.
    let upcast = (Added({name})) => Next.Added({name, featured: false})
  }
}
