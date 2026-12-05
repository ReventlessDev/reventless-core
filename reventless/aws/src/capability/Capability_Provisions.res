// What a deployed platform provisions, per capability: the provider and whether it
// is set up. Read from the values a plugin stack hands its slices (the platform
// stack's outputs, `""` for one it did not provision), by both the plugin deploy's
// refusal and the platform API's `Platform_Provisioned`, so the two cannot disagree.
//
// No Pulumi here: the function serving the read imports it.

let emailProviderKey = "messagingEmailProvider"
let emailSenderKey = "messagingEmailSender"

/** The configuration a deploy used, as the plugin stacks read it. `""` is unset. */
@schema
type configuration = {
  placeIndex: string,
  /** `messagingEmailProvider`: `""` is the default, `ses`. */
  emailProvider: string,
  emailSender: string,
  identityProviderId: string,
  stash: string,
  /** Both the site key and the secret of the person check are set. */
  personCheckReady: bool,
}

let emailProviderWord = (raw: string): string =>
  switch raw->String.trim->String.toLowerCase {
  | "" => "ses"
  | word => word
  }

let provisions = (c: configuration): array<Reventless.Capabilities.provision> => {
  let given = (value: string) => value == "" ? None : Some(value)
  let messagingMissing = switch emailProviderWord(c.emailProvider) {
  | "log" => `no sender: pass \`Capability_Messaging.make\` to the platform as \`~messagingSender\`.`
  | _ =>
    `no sender: set \`platform:${emailSenderKey}\` (or REVENTLESS_MESSAGING_EMAIL_SENDER) ` ++
    `and verify it with SES, or set ` ++
    `\`platform:${emailProviderKey}: log\` to log every message and send none; the root ` ++ `passes \`Capability_Messaging.make\` to the platform as \`~messagingSender\`.`
  }
  [
    {
      need: Geocoding,
      provider: "aws-location",
      setUp: c.placeIndex != "",
      detail: ?given(c.placeIndex),
      missing: ?(
        c.placeIndex == ""
          ? Some(`no place index: pass \`Capability_Geocoding_AwsLocation.make\` to the platform as \`~geocoderPlaceIndex\`.`)
          : None
      ),
    },
    {
      need: Messaging,
      provider: emailProviderWord(c.emailProvider),
      setUp: c.emailSender != "",
      detail: ?given(c.emailSender),
      missing: ?(c.emailSender == "" ? Some(messagingMissing) : None),
    },
    {
      need: IdentityProvider,
      provider: "cognito",
      setUp: c.identityProviderId != "",
      detail: ?given(c.identityProviderId),
      missing: ?(
        c.identityProviderId == ""
          ? Some(`the platform stack exports no \`identityProviderId\`: deploy the platform first.`)
          : None
      ),
    },
    {
      need: Stash,
      provider: "dynamodb",
      setUp: c.stash != "",
      detail: ?given(c.stash),
      missing: ?(
        c.stash == ""
          ? Some(`the platform stack exports no \`stash\`: deploy the platform again first.`)
          : None
      ),
    },
    {
      need: PersonCheck,
      provider: "turnstile",
      setUp: c.personCheckReady,
      missing: ?(
        c.personCheckReady
          ? None
          : Some(
              `set \`${Reventless.PersonCheck.siteKeyConfigKey}\` and the secret ` ++
              `\`${Reventless.PersonCheck.secretConfigKey}\` on the platform stack.`,
            )
      ),
    },
  ]
}

/** The answer `Platform_Provisioned` gives: the provisions, and the needs the
    plugins' structures declare that they leave unmet. */
let answer = (
  c: configuration,
  ~structures: array<(string, Reventless.Plugin.pluginStructure)>,
): Reventless.Capabilities.provisioned =>
  Reventless.Capabilities.answer(
    ~provisions=provisions(c),
    ~declared=ReventlessCore.Platform_ProvisionedApi.declaredBy(structures),
  )

/** The environment variable the platform stack hands the configuration to the
    function serving the read in. Carries no secret: the person check is a flag. */
let envVariable = "PROVISIONED_CONFIGURATION"

let toJsonString = (c: configuration): string =>
  c->Reventless.Util_Sury.toJsonString(configurationSchema)

let fromJsonString = (raw: string): configuration =>
  raw->Reventless.Util_Sury.fromJsonString(configurationSchema)
