@@reventless.decision

type state = {
  exists: bool,
  shipped: bool,
  cancelled: bool,
  productIds: array<CatalogSpec.ProductId.t>,
}

let initialState = {exists: false, shipped: false, cancelled: false, productIds: []}

let evolve = (state, event) =>
  switch event {
  | OrderPlaced({items}) => {exists: true, shipped: false, cancelled: false, productIds: items}
  | OrderShipped => {...state, shipped: true}
  | OrderCancelled => {...state, cancelled: true}
  }

let decide = (state, command) =>
  switch command {
  | CancelOrder({orderId: theId}) =>
    if !state.exists {
      Error(OrderNotFound)
    } else if state.shipped {
      Error(OrderAlreadyShipped)
    } else if state.cancelled {
      Ok([]) // idempotent — already cancelled
    } else {
      Ok([OrderCancelled({orderId: theId, productIds: state.productIds})])
    }
  }
