// What the conformance suites share: one address, and the roles of each kind a scenario needs,
// read off the app's table. A scenario needing a kind the table lacks is listed, not run.

let alice = ContactAddressId.makeFromString("fp:contactAddress:alice@example.com")
/** The ledger's id for the address, as the test secrets fingerprint it. */
let aliceId = "fp:contactAddress:alice@example.com"
let aliceAddress = "alice@example.com"
let aliceMail = Reventless.Email.unsafe(aliceAddress)
let personal = Reventless.Pii.Value(aliceMail)
let goodPassword = "correct horse battery"
let secretHash = "hash-of-the-secret"

let nameOf = (role: Reventless.Role.name): string => (role :> string)

/** The roles a visitor may sign up for. */
let selfService = (table: Reventless.Admission.t) => table->Reventless.Admission.selfService

/** The roles a person is invited to. */
let byInvitation = (table: Reventless.Admission.t): array<Reventless.Role.name> =>
  table->Array.filterMap(e =>
    switch e.strategy {
    | Invitation(_) => Some(e.role)
    | SelfService | Provisioned => None
    }
  )

/** The roles the table declares and no visitor may sign up for. */
let notSelfService = (table: Reventless.Admission.t): array<Reventless.Role.name> =>
  table->Array.filterMap(e =>
    switch e.strategy {
    | SelfService => None
    | Invitation(_) | Provisioned => Some(e.role)
    }
  )

/** A role the table does not declare. */
let unknownRole = (table: Reventless.Admission.t): Reventless.Role.name => {
  let rec find = name => table->Array.some(e => nameOf(e.role) == name) ? find(name ++ "X") : name
  Reventless.Role.make(find("Stranger"))
}

/** A need a scenario has of the table: present, or the reason it cannot run. */
type need = option<string>

let has = (roles: array<Reventless.Role.name>, ~kind: string): need =>
  roles == [] ? Some(`the table declares no ${kind} role`) : None

let hasOne = (roles: array<Reventless.Role.name>, ~kind: string): need =>
  Array.length(roles) == 1 ? None : Some(`the table does not declare exactly one ${kind} role`)

/** The first of the needs that is not met. */
let unmet = (needs: array<need>): option<string> =>
  needs->Array.find(Option.isSome)->Option.flatMap(n => n)

/** A role to put in a scenario's values: the first of its kind, or a stand-in when the table
    has none, in which case the scenario is listed rather than run. */
let first = (roles: array<Reventless.Role.name>): Reventless.Role.name =>
  roles->Array.get(0)->Option.getOr(Reventless.Role.make("Absent"))
