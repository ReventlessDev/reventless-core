// Mixed-source read model: profile fields from the Customer aggregate,
// `orderCount` from the Ordering DCB log. Mappings in `Customers_Projections.res`.

@@reventless.spec

module Id = CustomerId

// Operator surface: everyone's profile, so operator-only. A shopper reads their
// own orders instead.
@@reventless.authorize(AllowRoles([Admin, Fulfilment]))

// A state rather than a flag beside one, so a command can say where it belongs:
// `Moves([Deactivated], Active)` on `Reactivate`. `@retired` withdraws
// the row from ordinary reads without deleting it.
@schema
type accountStatus =
  | Active
  | @retired Deactivated

@schema
type customerType =
  | Private
  | Business

// `customerId` is declared so the row is filterable and joinable against
// `Orders.customerId`; the Relay global `id` alone is not comparable. No `@id`
// needed — the name matches the component.
@schema
type state = {
  customerId: CustomerId.t,
  @displayName email: string,
  address: string,
  // Absent on a row written before customers had a type, until it is rebuilt, and on one
  // whose order arrived before its registration.
  customerType?: customerType,
  // The map pin is drawn from the `Located` arm's declared point. Not the
  // record's `@lifecycle` — no command branches on it; `accountStatus` is that.
  geolocation: Reventless.Geolocation.t,
  // Annotated rather than named `lifecycle`, which is what the annotation is for.
  @lifecycle accountStatus: accountStatus,
  // Whether the address in `email` has been proven. The *outcome* projects
  // freely; the challenge that produced it never does — it holds a secret, and a
  // read model is the one place it must not reach.
  emailVerified: bool,
  orderCount: int,
}
