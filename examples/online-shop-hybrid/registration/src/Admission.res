// How each of the shop's roles is admitted. Shoppers sign themselves up;
// merchandisers are invited by an administrator; fulfilment and administrators
// are made by hand, from the accounts file locally and by `provision-accounts` on
// AWS. An administrator may still make an account for an invited role by hand,
// as the accounts files do for `merch`. This table is the hard cap: no policy an
// administrator records can open a role it does not declare self-service, and no
// inviter grants a role it does not declare by invitation from them.
let table = Reventless.Admission.declare([
  (Roles.Shopper, SelfService),
  (Merchandiser, Invitation({by: [Roles.Admin]})),
  (Fulfilment, Provisioned),
  (Admin, Provisioned),
])

/** Whether visitors may sign themselves up for `role`. A role the table does
    not know is not. */
let isSelfService = (role: Reventless.Role.name) => table->Reventless.Admission.isSelfService(role)
