open JestGlobals

// The shell's self-registration key, read off the plugin structures: the two
// doors by their mutation names and the groups a visitor may sign up for.

let empty: Reventless.Plugin.pluginStructure = {
  readModels: [],
  stateViewSlices: [],
  stateChangeSlices: [],
  aggregates: [],
  automationSlices: [],
  outboundTranslationSlices: [],
  inboundTranslationSlices: [],
  extensions: [],
}

let registration: Reventless.Plugin.pluginStructure = {
  ...empty,
  admission: [
    {Reventless.Admission.role: "Shopper", strategy: SelfServiceWord},
    {Reventless.Admission.role: "Admin", strategy: ProvisionedWord},
  ],
  admissionDoors: [
    {Reventless.Admission.component: "SignUp", part: "start"},
    {Reventless.Admission.component: "CompleteRegistration", part: "complete"},
    {Reventless.Admission.component: "RegistrationWindows", part: "openRoles"},
  ],
}

describe("Platform_SelfRegistration", () => {
  testSync(
    "names the two doors by their mutation fields, the self-service groups, the open-roles query and the counts query",
    () =>
      expect(
        Platform_SelfRegistration.fromStructures(
          [("Catalog", empty), ("Registration", registration)],
          ~initially=InitiallyClosed,
        ),
      )->toEqual(
        Some({
          Platform_SelfRegistration.start: "Registration_SignUp",
          complete: "Registration_CompleteRegistration",
          roles: ["Shopper"],
          openRoles: "Registration_RegistrationWindows",
          initially: "closed",
          counts: "Registration_VisitorRequestCountsByIds",
        }),
      ),
  )

  testSync("the open-roles query is left out where no view is marked", () =>
    expect(
      Platform_SelfRegistration.fromStructures(
        [
          (
            "Registration",
            {
              ...registration,
              admissionDoors: registration.admissionDoors
              ->Option.getOr([])
              ->Array.filter(d => d.part != "openRoles"),
            },
          ),
        ],
        ~initially=InitiallyOpen,
      )->Option.flatMap(c => c.openRoles),
    )->toEqual(None)
  )

  testSync("absent without both doors", () =>
    expect(
      Platform_SelfRegistration.fromStructures(
        [
          (
            "Registration",
            {
              ...registration,
              admissionDoors: [{Reventless.Admission.component: "SignUp", part: "start"}],
            },
          ),
        ],
        ~initially=InitiallyOpen,
      ),
    )->toEqual(None)
  )

  testSync("writes the key the shell reads", () =>
    expect(
      Platform_SelfRegistration.configEntry({
        start: "Registration_SignUp",
        complete: "Registration_CompleteRegistration",
        roles: ["Shopper"],
        openRoles: "Registration_RegistrationWindows",
        initially: "closed",
        policy: {
          open_: "Registration_OpenRegistration",
          close: "Registration_CloseRegistration",
        },
        counts: "Registration_VisitorRequestCountsByIds",
      })
      ->Pair.second
      ->JSON.stringify,
    )->toEqual(`{"start":"Registration_SignUp","complete":"Registration_CompleteRegistration","roles":["Shopper"],"openRoles":"Registration_RegistrationWindows","initially":"closed","policy":{"open":"Registration_OpenRegistration","close":"Registration_CloseRegistration"},"counts":"Registration_VisitorRequestCountsByIds"}`)
  )

  // The door that invites, read against the plugin's own table: the groups one may invite to
  // as the choices, and the groups that invite as who is offered the form. None where the
  // table invites to no role, though the door is marked.
  testSync("names the door that invites, its choices and who invites, under its table", () => {
    let inviting = (admission): Reventless.Plugin.pluginStructure => {
      ...registration,
      admission,
      admissionDoors: registration.admissionDoors
      ->Option.getOr([])
      ->Array.concat([{Reventless.Admission.component: "Invite", part: "invite"}]),
    }
    let inviteOf = admission =>
      Platform_SelfRegistration.fromStructures(
        [("Registration", inviting(admission))],
        ~initially=InitiallyClosed,
      )->Option.flatMap(c => c.invite)
    let shop = [
      {Reventless.Admission.role: "Shopper", strategy: SelfServiceWord},
      {Reventless.Admission.role: "Merchandiser", strategy: InvitationWord, invitedBy: ["Admin"]},
      {Reventless.Admission.role: "Fulfilment", strategy: ProvisionedWord},
      {Reventless.Admission.role: "Admin", strategy: ProvisionedWord},
    ]
    let staff = [
      {Reventless.Admission.role: "Shopper", strategy: SelfServiceWord},
      {Reventless.Admission.role: "Merchandiser", strategy: InvitationWord, invitedBy: ["Admin"]},
      {
        Reventless.Admission.role: "Fulfilment",
        strategy: InvitationWord,
        invitedBy: ["Admin", "Merchandiser"],
      },
      {Reventless.Admission.role: "Admin", strategy: ProvisionedWord},
    ]
    expect((
      inviteOf(shop),
      inviteOf(staff),
      inviteOf(registration.admission->Option.getOr([])),
      Platform_SelfRegistration.fromStructures(
        [("Registration", inviting(shop))],
        ~initially=InitiallyClosed,
      )
      ->Option.map(c => c->Platform_SelfRegistration.configEntry->Pair.second->JSON.stringify)
      ->Option.mapOr(
        false,
        t =>
          t->String.includes(`"invite":{"mutation":"Registration_Invite","roles":["Merchandiser"],"by":["Admin"]}`),
      ),
    ))->toEqual((
      Some({
        Platform_SelfRegistration.mutation: "Registration_Invite",
        roles: ["Merchandiser"],
        by: ["Admin"],
      }),
      Some({
        Platform_SelfRegistration.mutation: "Registration_Invite",
        roles: ["Merchandiser", "Fulfilment"],
        by: ["Admin", "Merchandiser"],
      }),
      None,
      true,
    ))
  })

  testSync(
    "names the doors that resend and withdraw an invitation, and the list, where they are marked",
    () =>
      expect(
        Platform_SelfRegistration.fromStructures(
          [
            (
              "Registration",
              {
                ...registration,
                admission: [
                  {
                    Reventless.Admission.role: "Merchandiser",
                    strategy: InvitationWord,
                    invitedBy: ["Admin"],
                  },
                ],
                admissionDoors: registration.admissionDoors
                ->Option.getOr([])
                ->Array.concat([
                  {Reventless.Admission.component: "Invite", part: "invite"},
                  {Reventless.Admission.component: "ResendInvitation", part: "resend"},
                  {Reventless.Admission.component: "WithdrawInvitation", part: "withdraw"},
                  {Reventless.Admission.component: "Invitations", part: "invitations"},
                ]),
              },
            ),
          ],
          ~initially=InitiallyClosed,
        )
        ->Option.flatMap(c => c.invite)
        ->Option.map(i => (i.resend, i.withdraw, i.list)),
      )->toEqual(
        Some((
          Some("Registration_ResendInvitation"),
          Some("Registration_WithdrawInvitation"),
          Some("Registration_Invitations"),
        )),
      ),
  )

  let command = (name): Reventless.Plugin.commandDef => {
    name,
    schema: "{}",
    level: Collection,
    mutationField: `Registration_${name}`,
    references: [],
  }
  let policy = (commands): Reventless.Plugin.pluginStructure => {
    ...registration,
    stateChangeSlices: [
      {
        name: "RegistrationPolicy",
        commands,
        producedEventTypes: [],
        consumedEventTypes: [],
        linkedViews: [],
        events: [],
        errors: [],
      },
    ],
    admissionDoors: registration.admissionDoors
    ->Option.getOr([])
    ->Array.concat([{Reventless.Admission.component: "RegistrationPolicy", part: "policy"}]),
  }

  testSync("names the marked policy's mutations: the one that opens and the one that closes", () =>
    expect(
      Platform_SelfRegistration.fromStructures(
        [("Registration", policy([command("CloseRegistration"), command("OpenRegistration")]))],
        ~initially=InitiallyOpen,
      )->Option.map(c => (c.initially, c.policy)),
    )->toEqual(
      Some((
        "open",
        Some({
          Platform_SelfRegistration.open_: "Registration_OpenRegistration",
          close: "Registration_CloseRegistration",
        }),
      )),
    )
  )

  testSync("no switch where no policy is marked, or it lacks one of the two", () =>
    expect((
      Platform_SelfRegistration.fromStructures(
        [("Registration", registration)],
        ~initially=InitiallyOpen,
      )->Option.flatMap(c => c.policy),
      Platform_SelfRegistration.fromStructures(
        [("Registration", policy([command("OpenRegistration")]))],
        ~initially=InitiallyOpen,
      )->Option.flatMap(c => c.policy),
    ))->toEqual((None, None))
  )

  testSync("as a file, the settings say where the door for visitors is", () =>
    expect(
      Platform_SelfRegistration.fileJson(
        Some({
          start: "Registration_SignUp",
          complete: "Registration_CompleteRegistration",
          roles: ["Shopper"],
          initially: "closed",
        }),
        ~door={endpoint: "https://x.appsync-api.eu-west-1.amazonaws.com/graphql", apiKey: "da2-k"},
      )->JSON.stringify,
    )->toEqual(`{"start":"Registration_SignUp","complete":"Registration_CompleteRegistration","roles":["Shopper"],"initially":"closed","endpoint":"https://x.appsync-api.eu-west-1.amazonaws.com/graphql","apiKey":"da2-k"}`)
  )

  testSync(
    "a plugin with no door to sign up at writes only where its fields for visitors are",
    () =>
      expect(
        Platform_SelfRegistration.fileJson(
          None,
          ~door={endpoint: "https://x/graphql", apiKey: "da2-k"},
          ~personCheck={siteKey: "0x4A"},
        )->JSON.stringify,
      )->toEqual(`{"endpoint":"https://x/graphql","apiKey":"da2-k"}`),
  )

  testSync("the file names the person check's widget, by its public key only", () =>
    expect(
      Platform_SelfRegistration.fileJson(
        Some({
          start: "Registration_SignUp",
          complete: "Registration_CompleteRegistration",
          roles: ["Shopper"],
          initially: "closed",
        }),
        ~door={endpoint: "https://x/graphql", apiKey: "da2-k"},
        ~personCheck={siteKey: "0x4A"},
      )->JSON.stringify,
    )->toEqual(`{"start":"Registration_SignUp","complete":"Registration_CompleteRegistration","roles":["Shopper"],"initially":"closed","endpoint":"https://x/graphql","apiKey":"da2-k","personCheck":{"siteKey":"0x4A"}}`)
  )
})
