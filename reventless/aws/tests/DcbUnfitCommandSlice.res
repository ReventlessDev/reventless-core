// Slice fixture for DcbUnfitCommandTest. Hand-written, so it declares the members
// the PPX would otherwise inject.

let name = "UnfitCommandTest"
let moduleUrl = "unfit-command-test://spec"

@schema
type event = ItemAdded({itemId: @s.matches(Reventless.DcbTag.string) string, name: string})

@schema
type consumedEvent = ItemAdded({itemId: @s.matches(Reventless.DcbTag.string) string})

@schema
type command = AddItem({itemId: @s.matches(Reventless.DcbTag.string) string, name: string})

@schema
type error = ItemExists

type role = Reventless.Role.name
let authorizationOf = (_: string): Reventless.Authorization.rule<role> => AllowAuthenticated
type lifecycleState = unit
let commandTransition = (_: command): Reventless.Transition.t<lifecycleState> => Unrestricted
let traits: array<Reventless.Trait.t> = []
let readConsistency = Reventless.ReadConsistency.EscalateOnRetry

module Decision = {
  type state = bool
  let initialState = false
  let moduleUrl = moduleUrl
  let evolve = (_: state, _: consumedEvent) => true
  let decide = (state, command): result<array<event>, error> =>
    switch command {
    | AddItem(_) if state => Error(ItemExists)
    | AddItem({itemId, name}) => Ok([ItemAdded({itemId, name})])
    }
}
