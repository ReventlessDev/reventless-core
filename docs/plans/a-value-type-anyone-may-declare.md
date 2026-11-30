# Plan: a value type anyone may declare

**Date:** 2026-11-29<br/>
**Status:** 🔨 In progress. [VC1 to VC3](#steps) (the generic types) built 2026-11-29, not yet
released; [VC4](#vc4-a-recorded-event-is-read-by-its-shape) (reading history) and
[VC5](#vc5-valuemake) (the maker, the PPX's reading of declared text types) and
[VC6](#vc6-declared-values-on-the-platform-entries) (published values) built, not yet released;
[VC7](#vc7-the-text-types-become-abstract) (abstract types) not started, and not part of this
run; [VC8](#vc8-the-energy-and-charging-types) (the energy types) built, released as
`@reventlessdev/trait-energy` and moved 2026-11-30 to `values/energy` as
`@reventlessdev/values-energy`, not yet released under that name, its German words awaiting review;
[VC9](#vc9-a-value-types-other-languages-are-catalogues) (other languages as catalogues) built
2026-11-30, not yet released.<br/>
**Part of:** a wider plan that orders this work with the screens and the authoring tools; this plan
holds core's part, and nothing in it waits on another repo until [VC7](#vc7-the-text-types-become-abstract).<br/>
**Facts from:** this repo at `a7ebd20b8`, surveyed 2026-11-29.

## In plain words

Most fields of an app are a plain `string`, `int` or `bool`, even where the value is a name, a
count or a month. Core has types for an email, a phone number, a day and more in
[`semantic/`](../../reventless/spec/src/semantic), each with a factory that says why it refused,
but it has no type for a name, a person's name, longer text, a count, a probability, a month or a
language. Where a type exists, its reason is lost on the way to the caller: `Semantic.refined`
turns the factory into a sury refinement with one fixed message. And only core can add a type.

This plan adds the missing generic types, carries a refusal's reason and rule id to whoever sent
the value, marks the types whose value is about a person, and then gives everyone one maker for
a type of their own, with its rules written as data.

The steps are **VC1 to VC9**. **VC** stands for *value types, core*. **VCD** are the decisions.

| Step | What | Size |
|---|---|---|
| VC1 | `Name`, `PersonName`, `LongText`, `Count`, `Probability`, `YearMonth`, `Language`: strict and lenient factories, a sample, words in English and German, listed in `brandedStrings` or `valueTypes` and in the PPX's list | M |
| VC2 | A refusal carries the factory's reason and a rule id through the decode error to the caller | S |
| VC3 | *Personal by nature* in the marker: `Email`, `Phone`, `PersonName` | S–M |
| VC4 | Event schemas read in a trusted mode that checks shape, not value rules | M |
| VC5 | `Value.Make`, with rules as data, emitted into the JSON Schema; the PPX stops keeping its own list | M |
| VC6 | Each declared value in a `values` list on the platform entries, beside `quantities` | S–M |
| VC7 | `Email` and `Phone` become abstract, then the other text types one at a time | M |
| VC8 | A package of energy and charging types, a type family in `values/`, `EvseId`, `ChargePointId`, `MeterReading`, made with `Value.Make` | S–M |
| VC9 | A type's words in code are English only; each other language is a catalogue the declaring package ships | S–M |

[VC1 to VC3](#steps) are released together as one alpha; [VC4 to VC6](#steps) as another. The two
groups are independent. [VC4](#vc4-a-recorded-event-is-read-by-its-shape) comes first in its group:
until recorded events are read without their value rules, a rule added to a field with history can
make that history unreadable.

## Steps

### VC1. The generic types

- [x] Each in `reventless/spec/src/semantic/`, transparent like its neighbours
  ([VCD1](#decisions)), with `unsafe`, a strict factory (`fromString`, `fromInt`, `fromFloat`:
  only the canonical form) and a lenient one (`fromInput`: what a person typed, normalized, then
  checked). Both return `result<t, Semantic.refusal>`, a reason and a rule id.

  | Type | Shape | Rules | Lenient form |
  |---|---|---|---|
  | `Name` | text | 1 to 200 characters, one line, no control characters, no spaces at the ends or twice | trims, collapses spaces, NFC |
  | `PersonName` | text | as `Name`, and personal ([VC3](#vc3-personal-by-nature)) | as `Name` |
  | `LongText` | text | up to a bound (`upTo(n)`, 4000 by default), lines and tabs allowed, no other control characters | `\r\n` becomes `\n`, ends trimmed, NFC |
  | `Count` | whole number | at least 0; a field may say more (`atLeast(1)`, `between(3, 50)`) | `" 3 "`, `"3.0"` |
  | `Probability` | number | 0 to 1, finite | `"0,4"`, `"40 %"` |
  | `YearMonth` | text | `YYYY-MM`, month 01 to 12 | `"2026-3"`, `"2026/03"` |
  | `Language` | text | a well-formed BCP 47 tag in its canonical case (`de-AT`, `de-x-du`) | `"de_at"` becomes `de-AT` |

- [x] Each listed in `Semantic.brandedStrings` (the text types) or `Semantic.valueTypes` (`Count`,
  `Probability`), with a sample and its words in English and German (`words`, one and many). The
  German words are proposals until a German reviewer has read them.
- [x] The text types in the PPX's list (`branded_string_modules` in
  [`Util.ml`](../../packages/reventless-ppx/src/ppx/Util.ml)), which
  [VC5](#vc5-valuemake) removes.
- [x] Tests: each rule refused with its rule id, each lenient form, the samples; person names from
  several scripts accepted.

### VC2. A refusal says why

- [x] `Semantic.refinedBy` throws the factory's refusal from inside the refinement, so sury keeps
  its reason; `Semantic.refined` (the older factories, which return a string) does the same with
  the semantic id as the rule.
- [x] `Semantic.refusalOf` reads the refusal and the field's path back from a decode error.
- [x] [`CommandGenerator_Callback.res`](../../reventless/core/src/components/CommandGenerator/CommandGenerator_Callback.res)
  tells the caller `<field>: <reason>`, carries `{field, rule, reason}` on the caller-fault error,
  and logs only the field and the rule. The local GraphQL server puts `field` and `rule` in the
  error's extensions.
- [x] On AppSync the refusal carries them too ([VCD15](#decisions)): the command Lambda's
  AppSync route answers a refused command with a result under `__reventlessRefused`
  (`CommandGeneratorEntryPoint_Ops.refusedResult`), and the command resolvers' response
  (`invokeCommandGenerator`, `invokeDcbMutation`) makes it the field error: the message,
  `errorType` `BAD_USER_INPUT`, and `errorInfo: {field, rule}`. Any other failure is thrown as
  before. Code and tests only; a deploy puts the new resolver code in place. Tests:
  `CommandGeneratorRefusedResultTest` in `reventless/aws`, `AppSync_Resolver_FunctionsTest` in
  `rescript/pulumi-aws`. A client reads `extensions.field` locally and `errorInfo.field` on
  AppSync.
- [x] The refusal comes from the aggregate the command is for. An aggregate Lambda may host
  several aggregates, and its AppSync route tried each handler in turn and answered with the
  first refusal, so with two aggregates sharing a command name the refusal could be the wrong
  one's. The route now picks the aggregate from the mutation field
  (`<plugin>_<aggregate>_<command>`, `CommandGeneratorEntryPoint_Ops.aggregateOfField`), as the
  queue route picks it by its queue; only without such a field does it try each in turn.
  `refusedResult` also takes the plain JS error a shell catches: before, it read only a
  ReScript exception, so neither shell turned a refusal into the result. Test:
  `AggregateAppSyncRoutingTest` in `reventless/aws`.
- [x] Decision tests send a command through its schema ([VCD16](#decisions)): `whenCmdSent(c)`
  in `Decision_GWT` (both the slice and the aggregate form) encodes `c` without the rules, then
  decodes it as the platform decodes a caller's command, every value type's rule applied; a
  command the types accept goes on to `decide`. `thenRefusedBy(rule)` passes when a field was
  refused by that rule id (`phone`, `count.atLeast`); it fails for another rule or none, and
  any other `then*` after the refusal fails. The PPX writes the two steps into the scenario
  sidecar: `whenCmdSent` as a `Command`, `thenRefusedBy` as `InputRefused` with the rule as
  its element. Documented in
  [`given-when-then.md`](../../packages/doc/docs-app/given-when-then.md#a-value-a-fields-type-refuses-whencmdsent-and-thenrefusedby).
  Tests: `CommandSentGwtTest` in `reventless/gwt`, the PPX's sidecar unit test. The tools can
  now write one refused scenario per rule of a typed command field.

### VC3. Personal by nature

- [x] The marker (`Semantic.t`) gains `nature?: Personal`. `Email`, `Phone` and `PersonName` carry
  it; `Semantic.isPersonal` reads it through an optional wrapper.
- [x] Log lines withhold a field that is personal by its type, as they do a `@pii` field.
- [x] The JSON Schema says `x-reventless-personal: true` on such a field.
- [x] `Pii.unmarkedPersonalFields` lists the fields that are personal by their type but name no
  subject, so a check can ask whose data they are. The type does not name the subject: that stays
  on the field (`@pii("memberId")`) or the thing.

### VC4. A recorded event is read by its shape

Events are decoded with the same schemas as commands, so a rule added or tightened later would
refuse what was recorded.

- [x] `Semantic.readingRecorded(read)` runs a decode in which every rule made with
  `Semantic.refinedBy` or `Semantic.refined` passes; the shape is still checked.
  `Semantic.isReadingRecorded()` says whether one is under way. Decoding is synchronous, so a
  counter around the one decode is enough.
- [x] Every place an event is decoded reads in that mode: `Message.decodeEvent` (new),
  `Message.decodeEvent'` in the spec and in core, the event log's `DcbDecode` decoder, the event
  mapper, the side-effect handler, the event log's replay and the deployed view's projection.
  A command is still decoded with `Message.decode`, rules and all.
- [x] Test: `RecordedEventReadTest`, a field tightened to `Count.atLeast(1)` whose recorded event
  holds 0: the command path refuses it, every event path reads it, a wrong shape is still
  refused, and the rules apply again after a reading that failed.

- [x] Stored state is read and written by its shape too, since it is derived from recorded events:
  a view's row (`QueryDb_Operations` decodes and encodes it for the local and Postgres stores;
  the deployed Lambdas handle rows as JSON and decode none), the state an update hands to
  `Projection.rewriteAction` and back, the row a change report encodes, a projection target's
  state, an aggregate's snapshot, an automation's or outbound translation's stored item, and
  the platform's own plugin and UI fragment rows. The GraphQL read side passes rows through
  without decoding them. Test: `StoredRowReadTest`, a view field tightened to
  `Count.atLeast(1)` whose stored row holds 0: the row loads, an update reads it, rewrites
  its trail and stores it, and the rule still refuses the value as input.

### VC5. `Value.Make`

A functor in the pattern of `Quantity.Make`, in
[`Value.res`](../../reventless/spec/src/semantic/Value.res), with the rules as data in
[`ValueRule.res`](../../reventless/spec/src/semantic/ValueRule.res).

- [x] `ValueRule`: the base (`Text`, `Number`, `Whole`; a whole number is a base, not a rule) and
  the rules `Pattern`, `Length`, `Range`, `Codes`, `Normalize` (`Trim`, `CollapseSpaces`, `Upper`,
  `Lower`, `LineEnds`, `Compose`) and `Check` (`Mod97`, `Luhn`, `GtinDigit`), each with its JSON
  Schema keyword (`toJsonSchema`), and the three checksums.
- [x] `Value.Make` (an extension's or an app's type, its rules all data), `Value.MakePersonal` (the
  same, personal by nature) and core's own maker, seen only inside `Value.res`, which may add a
  rule that cannot be data and say its nature. Each gives `def`, `fromValue`, `fromValueWith`, `fromInput`,
  `schema`, `schemaWith` (a field's own bound) and `sample`.
- [x] `Value.declare` checks a declaration: a name in lower camel case and none of core's
  (`Value.coreIds`) unless it is core's, rules that fit the base, each kind once, each rule's own
  sense, and a sample of the base that the rules accept. A refused declaration fails where the
  module is made.
- [x] A refusal's rule id is the type's name and the rule: `siteCode.pattern`, `.normalized`,
  `.empty`, `.tooShort`, `.tooLong`, `.codes`, `.check`, `.finite`, `.whole`, `.atLeast`,
  `.atMost`. The reason names the type by its English words, never the value.
- [x] The marker (`Semantic.t`) gains `rules?`, the type's and the field's; the JSON Schema states
  them (`pattern`, `minLength`, `maxLength`, `minimum`, `maximum`, `enum`,
  `x-reventless-normalize`, `x-reventless-check`), the tightest bound winning.
  `Value.defOf(schema)` reads the declaration a field is of.
- [x] Core's types of [VC1](#vc1-the-generic-types) are made with core's maker, in `Value.Core`. Their rule ids
  changed where a data rule took over: `name.spaces` is `name.normalized`, `count.negative` is
  `count.atLeast`, `probability.range` is `.atLeast` or `.atMost`, `yearMonth.form` is
  `yearMonth.pattern`. A stored `LongText` is now in its normal form too (`\n` line ends, trimmed).
- [x] Tests: `ValueMakeTest` (each rule, the declaration's checks, the checksums, the keywords,
  core's types and their registry words agree), `GenericValueTypesTest`, and
  `SuryToJsonSchemaTest` in core for the emitted keywords.
- [x] Only core makes a type with core's names ([VCD13](#decisions)): `Value.resi` shows `Make`,
  `MakePersonal`, `declare` (which never takes a core name) and `Value.Core`, the seven types of
  [VC1](#vc1-the-generic-types) made inside `Value.res`. The maker that may take one of core's
  names or a rule that is a function is not in the interface, so an extension cannot call it.
  `Name.rules`, `Name.lineCheck` and `Language.canonical` are `Value.Core`'s. Test:
  `ValueMakeTest` (the compiled module exports no other maker; `Make` with a core name fails).
- [x] The PPX learns declared text types ([VCD14](#decisions)). The PPX reads one file's syntax
  at a time, so it cannot see a functor's base in another module. A field's type says it
  instead: codegen writes `@s.matches(SiteCode.schema) @reventless.text SiteCode.t` for a value
  whose base is text (`Value.textAttribute`). The PPX's `Util.branded_string_module` takes such
  a type as text, as for core's own types: `@partitionTag` and `@crossPartition` compose onto
  `SiteCode.schema` (tested), and every other pass that asks whether a field is text sees it as
  text. The attribute is
  in the PPX's vocabulary. `branded_string_modules` keeps core's own text types only, which a
  hand-written field names without the attribute; `SemanticBrandedStringsTest` still checks it
  against the sources, and now also that the PPX reads the attribute `Value.textAttribute`
  names. Tests: the PPX's `test/run.sh` (a declared value with and without the attribute).
  The tools' codegen writes the attribute for a text value; until it does, such a field is
  decoded with every rule but its markers do not compose.

### VC6. Declared values on the platform entries

- [x] `pluginStructure.values?`: each value type the plugin's fields are of, once, core's own
  among them, collected as `quantities` are (into records and lists). Two fields declaring one
  name differently fail the plugin's build.
- [x] `Platform_ComponentDefinitions` and `Platform_PluginStructures` carry `values:
  [Platform_ValueDef!]` (name, base, rules as `Platform_ValueRuleDef`, sample as written, words
  by language, personal), nullable as `quantities` is. The GraphQL goldens and the
  required-scalars tripwire are updated.
- [x] The catalogue: a type an extension or the app declares gets a key in its English words
  (core's own get none, as with quantities). First `<Plugin>.valueType.<name>`, with its other
  languages copied out of the code into the app's `i18n/<lang>.json`;
  [VC9](#vc9-a-value-types-other-languages-are-catalogues) replaced both.
- [x] Tests: `PluginStructureTest` (`values`), the two API tests and `AdminApiSchemaDriftTest`,
  `CatalogueTest`.

### VC7. The text types become abstract

Not started, and not part of this run. Waits until codegen writes the factory at each place a
field is written. `Email` and `Phone` first, each further type its own release.

### VC8. The energy and charging types

The first family made outside core's own types, with the maker of
[VC5](#vc5-valuemake): a package in [`values/`](../../values), since its rules are industry
standards with no customer in them. It adds types and words and cannot change core's:
`Value.Make` refuses a name core ships, and its rules are all data.

It is a semantic type family, the first level of reuse, and not a domain trait
([VCD11](#decisions)). A trait in [`traits/`](../../traits) brings rules a host must keep, a
contract the host binds, a conformance suite and a scaffold to graft; this package brings value
types and one function on two readings, nothing a host binds or grafts.

- [x] `values/energy` (`@reventlessdev/values-energy`, namespace `ValuesEnergy`), wired into the
  workspace, the build and the release as the traits are, and left out of `check:traits`; its
  tests are a jest project of their own (`values-energy`), built by the root `pnpm run build`
  and selected in CI when the package changes. First released as `@reventlessdev/trait-energy`
  from `traits/energy` (namespace `TraitEnergy`); moved 2026-11-30.

  | Type | Base | Rules | Words (en / de) |
  |---|---|---|---|
  | `EvseId` | text | the eMI3 form: country, operator, `E`, outlet (`AT*ABC*E1234*1`), separators optional; capitals, trimmed | *EVSE id* / *EVSE-ID* |
  | `ChargePointId` | text | 1 to 48 characters from letters, digits and `* - _ = : + \| @ .`, the identity OCPP allows; trimmed | *charge point id* / *Ladestations-ID* |
  | `MeterReading` | number | at least 0, in kWh as the field says | *meter reading* / *Zählerstand* |

- [x] `MeterReading.delivered(~earlier, ~later)`: the energy between two readings, from
  `Reventless.Energy.between`; a later reading that is lower is refused by its rule id
  (`meterReading.wentBack`), without quoting either number. A single reading cannot know it
  went back, so this is the rule a decision calls.
- [x] `EnergyValues.all`: the three declarations, for a listing.
- [x] Tests in the package (`EnergyValuesTest`), run by the root jest config: each rule refused
  by its id, the lenient forms, the samples, the words in both languages, `delivered`, and no
  name among core's.
- [ ] The German words are proposals until a German reviewer has read them. Since
  [VC9](#vc9-a-value-types-other-languages-are-catalogues) they are in `values/energy/i18n/de.json`,
  each key listed in `de.review.json` until it is reviewed.
  **Open:** a review by a person, not a step this repo can do alone.

### VC9. A value type's other languages are catalogues

Core's server messages already keep English in code and every other language in a catalogue
([VCD17](#decisions)); a value type's words now do the same.

- [x] A declaration gives its English words only: `let words = {Reventless.Semantic.one: "meter
  reading", other: "meter readings"}` (`Value.Def.words: words`, no longer by language). What is
  published keeps its shape and holds the English under `en`: `Value.def.words`, the registry's
  `words` (`Semantic.brandedStrings`, `Semantic.valueTypes`) and `Platform_ValueDef.words`. Tests
  (`ValueMakeTest`, `GenericValueTypesTest`, `EnergyValuesTest`) say no other language is in code.
- [x] One key per type in every catalogue, `valueType.<name>`, its text the ICU plural the
  catalogue already writes for a unit: `{count, plural, one {meter reading} other {meter
  readings}}` ([VCD18](#decisions)). `Catalogue.valueTypeKey(name)`.
- [x] Each package that declares types ships `i18n/en.json` (`Catalogue.valueTypeCatalogue` of
  its declarations), `i18n/de.json` with the German moved out of the code, and
  `i18n/de.review.json`, the sorted keys of `de.json` no person has reviewed yet (all of them).
  Core's seven are in [`reventless/spec/i18n`](../../reventless/spec/i18n) (`Value.Core.all`), the
  energy family's in [`values/energy/i18n`](../../values/energy/i18n). Both packages publish the
  folder.
- [x] `pnpm run check:server-catalogues` (`--update` writes `en.json`) keeps each `en.json` equal
  to the code, and each other catalogue to its English: no key the English lacks, every text
  parses with the English's placeholders, and each review list sorted and naming only keys its
  catalogue holds.
- [x] The app's own catalogue gives a declared type the same key, `valueType.<name>`, in its
  English, so a deployment that lists core's `i18n/`, then each extension's, then the plugins'
  and the app's overrides merges them as any catalogue: the last source with the key wins, so the
  app's words win. `Catalogue.wordsIn`, `wordLanguages` and `fillBelow` are gone, and
  `generate-catalogue` no longer writes `i18n/<lang>.json`. An app catalogue's old
  `<Plugin>.valueType.<name>` keys are reported as orphans on the next run.
- [x] A screen or a tool reads a type's name in another language from the deployment's merged
  catalogue under `valueType.<name>`, and the English from the registry or `Platform_ValueDef`.

## Decisions

| # | Decision | Why |
|---|---|---|
| **VCD1** | The new types ship transparent (`type t = string`) | Typing a field must stay free until codegen writes the factory everywhere ([VC7](#vc7-the-text-types-become-abstract)) |
| **VCD2** | Longer text is `LongText`, id `text` | `Reventless.Text` is already the server's words in a reader's language; the id stays the short word, as `CalendarDate` carries `date` |
| **VCD3** | A reason never quotes the value | The reason reaches log lines, and the value may be a person's name |
| **VCD4** | `PersonName` refuses only what is empty, too long or holds a control character | Any rule on letters or scripts refuses real people; a format character (a joiner) is part of some scripts and stays |
| **VCD5** | Personal is not sensitive | A person's name is withheld from logs, but a message may greet them by it; only a contact detail is sensitive by its type, as before |
| **VCD6** | `Language` checks the tag's form, not a list | Every well-formed BCP 47 tag is somebody's language; a list would refuse the ones it forgot |
| **VCD7** | A recorded event is read without its value rules, by a counter around the decode | Decoding is synchronous, and every event path is in core; a second set of event schemas would double every schema an app has |
| **VCD8** | A whole number is a base (`Whole`), not a rule | The base decides the field's type (`int`), so it cannot be one rule among others |
| **VCD9** | A stored value in another normal form is refused, except for composed accents | The form is what a screen writes as a person types; two spellings of one accent are the same text, and refusing one refuses some keyboards |
| **VCD10** | Only core's own maker takes a rule that is a function | An extension's or an app's rules are all data, so any client applies every one without new code |
| **VCD11** | The energy family is a type family on the first level of reuse, a package in `values/` of core's repo, not part of `reventless/spec` and not a trait | Only charging needs it; a package keeps it out of every other app, and it moves to an extension repo of its own when there is one. It holds value types and their words only: no rules a host keeps, no contract a host binds, no conformance suite, nothing grafted, so it is not a trait. First placed in `traits/` as `trait-energy`; moved 2026-11-30 |
| **VCD12** | A meter reading that went back is refused between two readings, not by the type | One value cannot know its predecessor; the decision that holds both calls `delivered` |
| **VCD13** | Core's seven types are made inside `Value.res`, and `Value.resi` leaves out the maker that may take core's names | ReScript has no package-private module: any maker a sibling file can call, an extension can call too. Moving seven short declarations is smaller than a token or a registry, and reversible |
| **VCD14** | The PPX learns a declared text type from an attribute on the field's type, `@reventless.text`, that codegen writes; core's own text types stay on the PPX's list | Some PPX passes write code onto a field that works only when its value is a string at runtime. A DCB tag (`@partitionTag`, `@crossPartition`, auto-tagging in a slice folder) is an index key, `@displayName` joins the values, and `@owner` compares the value to the caller's id. So the PPX asks of each field whether it is text, and it must answer no for `Count.t` or a record, where a tag is refused. It knows `Email.t` from its list. `SiteCode.t` is made in another file, which the PPX does not read, so without help it answers no: `@partitionTag` fails to compile and auto-tagging skips the field, so the slice reads the wrong events. The pass must also compose onto `SiteCode.schema`, not swap in a plain string schema, or the type's rules are lost. Weighed: (a) the attribute: one file, no reading elsewhere, removed by deleting one line in the PPX and one in codegen; (b) a naming rule such as `SiteCode.text` for the type: changes every field's type and sury-ppx's schema name; (c) a registry file the PPX reads: the PPX then reads across files and a stale registry is a silent wrong; (d) only the hand list and a test: cannot list an app's own types. (a) is the smallest and reversible, so it is taken. Hand-written fields of core's types do not carry the attribute, so the list stays for them, kept by its test |
| **VCD15** | On AppSync a refused command is a result the resolver turns into the field error, its field and rule in `errorInfo` | A Lambda error reaches the resolver as a message and a type only, so the field and the rule cannot ride on it; packing them into the message would make every client parse it. `errorInfo` is where AppSync puts what `extensions` holds on the local server. A refusal is the caller's fault, so it is not counted as a Lambda error either |
| **VCD16** | A refused scenario is `whenCmdSent(c)->thenRefusedBy(rule)`, typed like `whenCmd`; its sidecar step is the existing `InputRefused` kind | A typed command lets the tools write the scenario as they write any other, changing one field's value; `whenCmd` keeps handing the command to `decide` as written. `InputRefused` already means an input refused before the logic, with a word as its element, so readers of the sidecar need no new kind |
| **VCD17** | A value type's words in code are English only; every other language is a catalogue the declaring package ships, with a review list per language | Translators never edit code; a language needs no code release, only a catalogue a deployment lists; one source serves the screens and the tools, which read the same merged catalogue; and a review is marked per key, so a person sees which words no one has read. English stays in code so a deployment with no catalogue still names every type |
| **VCD18** | One key per type, `valueType.<name>`, holding an ICU plural, and no plugin in it | The catalogue already writes a unit's and a type's words as one plural message, and the parser and the release gate read it; two keys (`.one`, `.other`) would be a second shape for the same thing and would not serve a language with more plural forms. A type is one per app whichever package declares it, so a plugin-free key lets the package's catalogue and the app's override meet on the same key |

## Verification

- `reventless/spec`: `SemanticBrandedStringsTest`, `SemanticValueTypesTest`, `SemanticScalarsTest`,
  a test per new type, `LogRedactionTest`, `PiiTest`.
- `packages/reventless-ppx`: its tests still pass with the longer list.
- `reventless/core`: `CommandGeneratorCallbackTest` sees the reason and rule of a refused field.
- `reventless/spec`: `RecordedEventReadTest`, `ValueMakeTest`, `CatalogueTest`.
- `reventless/core`: `SuryToJsonSchemaTest` (the rules' keywords), `PluginStructureTest`
  (`values`), `Platform_ComponentDefinitionsApiTest`, `Platform_PluginStructuresApiTest`,
  `AdminApiSchemaDriftTest`, `PluginDefinitionRequiredScalarsTest`.
- `pnpm run check:graphql` is clean with the updated goldens.
- `values/energy`: `EnergyValuesTest`.
- `pnpm run check:server-catalogues` is clean: each `en.json` is the code's, each `de.json` fits it.

## Out of scope

- `Country` and a structured address, in their own plan.
- The time of day and the time zone.
- Named GraphQL scalars.
