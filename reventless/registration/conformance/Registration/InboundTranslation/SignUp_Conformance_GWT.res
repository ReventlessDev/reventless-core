// The door a registration starts at, for any admission table. The time on the command is the
// moment the request arrived, read here at the edge, so it is not compared whole.

module Make = (App: Reventless.Admission.Declaration) => {
  module AppSignUp = SignUp_Translation.Make(App)
  open SignUp
  include ReventlessGwt.InboundTranslation_GWT.FromSlice(SignUp, AppSignUp)
  open Registration_Conformance_Examples

  module Outcome = ReventlessGwt.Outcome

  let needing = needs =>
    (name, body) =>
      switch unmet(needs) {
      | None => test(name, body)
      | Some(why) => ReventlessGwt.JestBind.todo(`${name} (${why})`)
      }

  let selfServiceRoles = selfService(App.table)
  let roleName = selfServiceRoles->first->nameOf

  let thenRegisters = async (pending, expected) =>
    switch (await pending).outcome {
    | Translated([(id, Register({emailId, role, _}))]) =>
      let actual = `${id}|${emailId->ContactAddressId.toString}|${(role :> string)}`
      actual == expected
        ? Outcome.pass
        : Outcome.fail(TranslateError({expected, actual: Some(actual)}))
    | _ => Outcome.fail(TranslateError({expected, actual: None}))
    }

  // The visitor has no account to say what they read, so the request says it, and the ledger
  // carries it to the mail. A value that is no language tag picks no words.
  let thenLanguage = async (pending, expected) =>
    switch (await pending).outcome {
    | Translated([(_, Register({?language}))]) if language == expected => Outcome.pass
    | Translated([(_, Register({?language}))]) =>
      Outcome.fail(
        TranslateError({
          expected: expected->Option.getOr("(none)"),
          actual: Some(language->Option.getOr("(none)")),
        }),
      )
    | _ => Outcome.fail(TranslateError({expected: "a Register", actual: None}))
    }

  // The deployment checks that a person sent the request before anything is relayed. This
  // check knows one good token.
  let checking = fakes(
    ~personCheck={
      verify: async (~token) => token == "person" ? Ok() : Error(Rejected("Turnstile said no")),
    },
    (),
  )

  describe("SignUp InboundTranslationSlice", () => {
    // One address, however it was typed: the claim is on the address, so two spellings of it
    // must not be two claims.
    // scenario-id: 469fba42-1c66-4548-8014-a5258953e14b
    test("an address registers for the role it names, as one spelling", () =>
      whenInput({email: "  Alice@Example.com ", role: roleName})->thenRegisters(
        `${aliceId}|${aliceId}|${roleName}`,
      )
    )

    // The door relays whatever role it is asked for; the ledger is what answers a role no
    // visitor may have, and it answers it as it answers a closed one.
    // scenario-id: 9e1b7d3f-6a2c-4e8b-b0d4-3c5a7e9f1b2d
    test("a role no visitor may have is relayed, not refused at the door", () => {
      let stranger = App.table->unknownRole->nameOf
      whenInput({email: aliceAddress, role: stranger})->thenRegisters(
        `${aliceId}|${aliceId}|${stranger}`,
      )
    })

    test("the language the visitor reads in travels with the registration", () =>
      whenInput({email: aliceAddress, role: roleName, language: " de-AT "})->thenLanguage(
        Some("de-AT"),
      )
    )

    test("a language that is not a tag is dropped, and the registration goes on", () =>
      whenInput({email: aliceAddress, role: roleName, language: "<script>"})->thenLanguage(None)
    )

    // scenario-id: 2547a470-7044-45b6-b7a0-530595f08567
    test("something that is not an address is not understood", () =>
      whenInput({email: "alice", role: roleName})->thenNotUnderstood("not an email address")
    )

    // scenario-id: 608df706-9341-480c-9b8f-d86d0520a868
    test("starting a registration reaches no capability", () =>
      whenInput({email: aliceAddress, role: roleName})->thenNothingSent
    )

    test("a sign-up without the check's token relays nothing", () =>
      whenInput({email: aliceAddress, role: roleName}, ~fakes=checking)->thenNotUnderstood(
        SignUp_Translation.personCheckRejected,
      )
    )

    test("a sign-up whose token does not pass relays nothing", () =>
      whenInput(
        {email: aliceAddress, role: roleName, personCheck: "script"},
        ~fakes=checking,
      )->thenNotUnderstood(SignUp_Translation.personCheckRejected)
    )

    test("a sign-up whose token passes registers", () =>
      whenInput(
        {email: aliceAddress, role: roleName, personCheck: "person"},
        ~fakes=checking,
      )->thenRegisters(`${aliceId}|${aliceId}|${roleName}`)
    )

    // Refused rather than let through, and said so: a check that is down must not open the door
    // to scripts, nor tell a person to wait for mail that never comes.
    test("a check that cannot be asked relays nothing", () =>
      whenInput(
        {email: aliceAddress, role: roleName, personCheck: "person"},
        ~fakes=fakes(
          ~personCheck=Reventless.PersonCheck.unavailable(~reason="Turnstile cannot be reached"),
          (),
        ),
      )->thenNotUnderstood(SignUp_Translation.personCheckUnavailable)
    )

    let test = needing([hasOne(selfServiceRoles, ~kind="self-service")])

    // A table with one self-service role lets a sign-up leave it out.
    // scenario-id: 5a9c3e7b-2d4f-4b6a-8c1e-7f0d2a4b6c8e
    test("a sign-up naming no role asks for the one self-service role", () =>
      whenInput({email: aliceAddress})->thenRegisters(`${aliceId}|${aliceId}|${roleName}`)
    )
  })
}
