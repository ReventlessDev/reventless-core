@@reventless.versions

module Registered = {
  module V1 = {
    @schema
    type event = Registered({@pii email: string, @pii address: string})

    // Before companies could register, every customer was a private person.
    let upcast = (Registered({email, address})) => Next.Registered({
      email,
      address,
      customerType: Private,
    })
  }
}
