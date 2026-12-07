@@reventless.decision

type shelf = Listed | Archived | Discontinued

type state = {
  added: bool,
  shelf: shelf,
  sale: option<Reventless.Percent.t>,
  // The sales this product was priced for: a product is in many sales over time.
  pricedFor: array<SaleId.t>,
}

let initialState = {added: false, shelf: Listed, sale: None, pricedFor: []}

let evolve = (state, event) =>
  switch event {
  | ProductAdded => {...state, added: true, shelf: Listed}
  | ProductArchived => {...state, shelf: Archived}
  | ProductUnarchived => {...state, shelf: Listed}
  | ProductDiscontinued => {...state, shelf: Discontinued}
  | SaleAnnounced({percentOff}) => {...state, sale: Some(percentOff)}
  | SalePriceApplied({saleId}) => {...state, pricedFor: state.pricedFor->Array.concat([saleId])}
  }

let decide = (state, command) =>
  switch command {
  | ApplySalePrice({productId, saleId}) =>
    switch (state.added, state.sale) {
    | (false, _) => Error(ProductNotFound)
    | (_, None) => Error(SaleNotFound)
    | _ if state.pricedFor->Array.includes(saleId) => Ok([]) // idempotent — priced for this sale already
    | _ if state.shelf != Listed => Error(ProductNotListed)
    | (_, Some(percentOff)) => Ok([SalePriceApplied({productId, saleId, percentOff})])
    }
  }
