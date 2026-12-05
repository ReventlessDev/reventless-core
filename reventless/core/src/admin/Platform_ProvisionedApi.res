// SDL types and JSON encoder for the `Platform_Provisioned` admin query: every
// capability the platform provisions, by which provider and whether it is set up,
// and every need a plugin declares that it does not meet. Shared by both
// platforms, so one client query reads either.
//
// `need` and `provider` are Strings, not enums, for the reason a declared
// capability is: a newer platform's word still decodes in an older reader.

let sdlTypes: array<string> = [
  `type Platform_Provision {\n  need: String!\n  provider: String!\n  setUp: Boolean!\n  detail: String\n  missing: String\n}`,
  `type Platform_UnmetNeed {\n  need: String!\n  plugin: String!\n  component: String!\n}`,
  `type Platform_Provisioned {\n  provisions: [Platform_Provision!]!\n  unmet: [Platform_UnmetNeed!]!\n}`,
]

let field = "Platform_Provisioned"

let sdlQueryField: string = `  ${field}: Platform_Provisioned!`

let encodeProvision = (p: Reventless.Capabilities.provision): JSON.t =>
  [
    ("need", p.need->Reventless.CapabilityNeed.toString->JSON.Encode.string),
    ("provider", JSON.Encode.string(p.provider)),
    ("setUp", JSON.Encode.bool(p.setUp)),
  ]
  ->Array.concat(p.detail->Option.mapOr([], d => [("detail", JSON.Encode.string(d))]))
  ->Array.concat(p.missing->Option.mapOr([], m => [("missing", JSON.Encode.string(m))]))
  ->Dict.fromArray
  ->JSON.Encode.object

let encodeUnmetNeed = (u: Reventless.Capabilities.unmetNeed): JSON.t =>
  Dict.fromArray([
    ("need", u.need->Reventless.CapabilityNeed.toString->JSON.Encode.string),
    ("plugin", JSON.Encode.string(u.plugin)),
    ("component", JSON.Encode.string(u.component)),
  ])->JSON.Encode.object

let encode = (answer: Reventless.Capabilities.provisioned): JSON.t =>
  Dict.fromArray([
    ("provisions", answer.provisions->Array.map(encodeProvision)->JSON.Encode.array),
    ("unmet", answer.unmet->Array.map(encodeUnmetNeed)->JSON.Encode.array),
  ])->JSON.Encode.object

/** The `(plugin, [(capability, component)])` pairs a set of plugin structures declares. */
let declaredBy = (structures: array<(string, Reventless.Plugin.pluginStructure)>): array<(
  string,
  array<(string, string)>,
)> =>
  structures->Array.map(((pluginId, s)) => (
    Plugin.name(pluginId),
    s.requiredCapabilities->Option.getOr([])->Array.map(d => (d.capability, d.component)),
  ))
