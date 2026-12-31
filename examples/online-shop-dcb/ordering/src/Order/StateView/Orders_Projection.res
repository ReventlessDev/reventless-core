@@reventless.projection

let project = ({event}) =>
  switch event {
  | OrderPlaced({orderId, customerId, items}) => [
      Set(orderId, {orderId, customerId, productIds: items, lifecycle: Placed}),
    ]
  | OrderShipped({orderId}) => [Update(orderId, state => {...state, lifecycle: Shipped})]
  | OrderCancelled({orderId}) => [Update(orderId, state => {...state, lifecycle: Cancelled})]
  }
