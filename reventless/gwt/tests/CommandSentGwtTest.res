open JestGlobals

// `whenCmdSent` decodes the command through its schema, as the platform decodes
// what a caller sends, so a field's value type applies its rules; `thenRefusedBy`
// names the rule that refused it. One refused scenario per rule of a field.

module ContactSlice = {
  let name = "Contact"

  @schema
  type consumedEvent = ContactOpened({contactId: @s.matches(Reventless.DcbTag.string) string})

  @schema
  type command =
    | SetContact({
        contactId: @s.matches(Reventless.DcbTag.string) string,
        phone: Reventless.Phone.t,
        seats: @s.matches(Reventless.Count.atLeast(1)) int,
      })

  @schema
  type error = unit

  @schema
  type event = ContactSet({contactId: @s.matches(Reventless.DcbTag.string) string})

  type role
  let authorizationOf = (_: string): Reventless.Authorization.rule<role> => AllowAnonymous
}

module Contact = Decision_GWT.Make(
  ContactSlice,
  {
    type state = unit
    let initialState = ()
    let evolve = (_state, _event: ContactSlice.consumedEvent) => ()
    let decide = (_state, command: ContactSlice.command): result<
      array<ContactSlice.event>,
      ContactSlice.error,
    > =>
      switch command {
      | SetContact({contactId}) => Ok([ContactSet({contactId: contactId})])
      }
  },
)

let opened = [ContactSlice.ContactOpened({contactId: "c1"})]
let contact = (~phone="+4930123456", ~seats=2) => ContactSlice.SetContact({
  contactId: "c1",
  phone,
  seats,
})

describe("a command sent through its schema", () => {
  Contact.test("a value its type accepts reaches the decision", () =>
    Contact.givenEvents(opened)
    ->Contact.whenCmdSent(contact())
    ->Contact.thenEvent(ContactSet({contactId: "c1"}))
  )

  Contact.test("a phone number its type refuses, by the phone's rule", () =>
    Contact.givenEvents(opened)
    ->Contact.whenCmdSent(contact(~phone="030 123456"))
    ->Contact.thenRefusedBy("phone")
  )

  Contact.test("a count below the field's own bound, by its rule", () =>
    Contact.givenEvents(opened)
    ->Contact.whenCmdSent(contact(~seats=0))
    ->Contact.thenRefusedBy("count.atLeast")
  )
})

describe("thenRefusedBy fails", () => {
  testSync("when another rule refused", () =>
    expect(
      Contact.givenEvents(opened)
      ->Contact.whenCmdSent(contact(~seats=0))
      ->Contact.thenRefusedBy("phone")
      ->Result.isError,
    )->toBe(true)
  )

  testSync("when nothing refused", () =>
    expect(
      Contact.givenEvents(opened)
      ->Contact.whenCmdSent(contact())
      ->Contact.thenRefusedBy("phone")
      ->Result.isError,
    )->toBe(true)
  )

  testSync("and any other then* fails after a refusal", () =>
    expect((
      Contact.givenEvents(opened)
      ->Contact.whenCmdSent(contact(~phone="030"))
      ->Contact.thenNoEvent
      ->Result.isError,
      Contact.givenEvents(opened)
      ->Contact.whenCmdSent(contact(~phone="030"))
      ->Contact.thenForbidden
      ->Result.isError,
    ))->toEqual((true, true))
  )

  testSync("the next command starts with no refusal", () => {
    let _ = Contact.givenEvents(opened)->Contact.whenCmdSent(contact(~phone="030"))
    expect(
      Contact.givenEvents(opened)
      ->Contact.whenCmd(contact())
      ->Contact.thenEvent(ContactSet({contactId: "c1"})),
    )->toEqual(Ok())
  })
})
