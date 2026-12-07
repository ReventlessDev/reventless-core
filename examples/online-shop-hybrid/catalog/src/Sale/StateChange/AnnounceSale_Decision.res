@@reventless.decision

type state = {announced: bool}

let initialState = {announced: false}

let evolve = (_state, event) =>
  switch event {
  | SaleAnnounced => {announced: true}
  }

let decide = (state, command) =>
  switch command {
  | AnnounceSale({saleId, categoryId, percentOff, starts, ends}) =>
    if !Reventless.DateTime.isBefore(starts, ends) {
      Error(EndsBeforeItStarts)
    } else if state.announced {
      Ok([]) // idempotent — the sale is announced once
    } else {
      Ok([SaleAnnounced({saleId, categoryId, percentOff, starts, ends})])
    }
  }
