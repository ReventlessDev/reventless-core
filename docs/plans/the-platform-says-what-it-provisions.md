# Plan: the platform says what it provisions

**Date:** 2026-12-05<br/>
**Status:** ✅ Built 2026-12-05 ([PV1](#pv1-a-record-per-capability) to
[PV4](#pv4-a-logged-message-has-a-stated-shape)); the AWS read not yet tried on a deployed stack.<br/>
**Repos:** `reventless-core` only.<br/>
**Builds on:** [the-local-platform-serves-what-is-watched.md](the-local-platform-serves-what-is-watched.md)
(the platform API's reads for a tool that watches a running app).

> **Questions and short answers**
>
> - *What is missing?* **A way to ask a running platform which capabilities it provisions, through
>   which provider, and whether each is set up.** The local platform knows it
>   (`LocalCapabilities.provisioned`) and uses it at start for its warning and its admission check;
>   the AWS deploy knows it from configuration and refuses an unmet need. Neither tells anyone who
>   asks later.
> - *Who asks?* **Any tool that shows an app's dependencies on its platform**: which transport
>   sends its mail, whether a sender is set, which needs of its plugins are unmet.
> - *What is added?* **One provider-neutral record per capability, and one admin read on the
>   platform API that returns them**, the same on both platforms ([PV1](#pv1-a-record-per-capability),
>   [PV2](#pv2-the-local-platform-answers), [PV3](#pv3-a-deployed-platform-answers)).
> - *Does a logged message need anything?* **Its line becomes a stated shape**, so a reader can
>   list what was sent without parsing prose ([PV4](#pv4-a-logged-message-has-a-stated-shape)).

The steps are numbered PV1 to PV4; PV stands for *provisioned*.

## 1. What there is

- `CapabilityNeed.t` names what a plugin may declare: Geocoding, Messaging, IdentityProvider,
  Stash, PersonCheck ([CapabilityNeed.res](../../reventless/spec/src/semantic/CapabilityNeed.res));
  `capabilities.json` is written per plugin from its structure.
- The local platform provisions from refs and lists them in `provisioned()`; `unmetWarning` warns
  for a declared need it does not meet
  ([LocalCapabilities.res](../../reventless/local/src/adapter/LocalCapabilities.res)).
- On AWS the messaging transport and sender are configuration (`messagingEmailProvider`,
  `messagingEmailSender`), and `Platform.deployPlatform` refuses a platform whose plugins declare
  Messaging without a sender
  ([Capability_Messaging.res](../../reventless/aws/src/capability/Capability_Messaging.res)).
- The log transport accepts every message, delivers none and prints each to the log; both
  platforms can use it
  ([Messaging_Log_Backend.res](../../reventless/core/src/adapter/Messaging/Messaging_Log_Backend.res)).
- The platform API already serves admin reads such as `Platform_LogLevels` and
  `Platform_PluginStructures`.

## 2. The steps

### PV1. A record per capability

`Capabilities.provision`: the need, the provider as a short stable word (`log`, `ses`, `places`,
`aws-location`, `account-store`, `cognito`, `memory`, `pass-all`), whether it is set up, and,
where it is not, what is missing in one sentence naming the configuration key. Built from the same
refs and configuration that hand each slice its capabilities, so the answer cannot disagree with
what a slice is given.

**Test.** The record for each provider, set up and not.

**Built 2026-12-05.** `Capabilities.provision` in `reventless-spec`, with `needsMet`, `answer`
(provisions against each plugin's declared needs) and `unmetMessage`;
`LocalCapabilities.provisions()` on the local platform and the pure
`Capability_Provisions.provisions` on AWS, which reads the values a plugin stack hands its slices.
Choices, made alone:

- *A `detail` field beside the plan's four*: the value a provision is set up with (the sender, the
  place index, the pool, the stash table), because [PV3](#pv3-a-deployed-platform-answers)'s test
  asks for the sender and the record had nowhere to carry it. Optional, so dropping it later
  breaks no reader.
- *Two provider words the plan's list lacks*: `dynamodb` for the AWS stash table and `turnstile`
  for the AWS person check. The plan names only the local providers of those two needs.

### PV2. The local platform answers

An admin read `Platform_Provisioned` on the local platform API: every capability the platform
provisions, as [PV1](#pv1-a-record-per-capability)'s record, and every need a plugin declares that is not met, with the plugin and
the component that declares it. `unmetWarning` is written from the same answer.

**Test.** A platform with a messaging sender and no places file answers Messaging set up through
`log`, and Geocoding declared by a plugin and not met.

**Built 2026-12-05.** The SDL and encoder are core's `Platform_ProvisionedApi`, carried by the
admin base fragment, so the AWS platform API declares the same field and it is admin-only there by
the base's directive. The local resolver is `LocalPlatformObserve.provisioned`, admin-checked like
the other observe fields; the platform-api golden moved with it.

### PV3. A deployed platform answers

The same read on the AWS platform API, admin only, from the configuration the deploy used. The
deploy's refusal and this answer read one function.

**Test.** A stack on `messagingEmailProvider: log` answers `log`; one on `ses` answers `ses` and
the sender.

**Built 2026-12-05.** The platform stack hands the function behind `Platform_ComponentDefinitions`
the configuration it exports for its plugin stacks (place index, email transport and sender, pool,
stash, whether the person check is set), as `PROVISIONED_CONFIGURATION`; the person check travels
as a flag, never its secret. A third resolver on the same data source invokes it with
`{provisioned: true}`, and the handler answers `Capability_Provisions.answer` over the scanned
structures. The plugin deploy's gate now reads the same `Capability_Provisions.provisions` for its
refusal and its admission check, so the refusal's per-need hint is the record's `missing`
sentence. Choice, made alone: the same function rather than one of its own, because the unmet
needs come from the very scan it already makes, and a second reader of the structures could
disagree with it about which version of a plugin is deployed. Not verified on a deployed stack in
this run: the resolver is gated on the admin schema push like `Platform_PluginStructures`.

*Review, 2026-12-05.* Fixed: a plugin whose persisted structure this version cannot read is left
out of the answer and logged, rather than failing it for every plugin; the `ses` sentence names
the env var again. Left as they are, with the reason:

- The platform stack's own refusals in `deployPlatform` (Geocoding, Messaging) keep their text.
  They run at graph construction, before any value is resolved, and read whether the root passed
  a handle at all; the refusal that reads the resolved values is the plugin deploy's, and that one
  now shares `Capability_Provisions`.
- An unset `messagingEmailProvider` answers `ses`, because that is what the runtime falls back
  to; a reader then sees the transport the platform would use.
- A refused SMS names its number in the record, as an accepted email names its address.
- The local platform's dynamic-plugin admin server answers over its own structure store, as its
  `Platform_ComponentDefinitions` beside it does.

### PV4. A logged message has a stated shape

The log transport's line carries the message's number, channel, recipient, subject and the
command that caused it as fields of the log record, not only as text, and a test pins the shape.
A reader can then list the messages a platform sent from its log feed.

**Test.** The shape, for an accepted message and for a refused channel.

**Built 2026-12-05.** Each record carries `detail` `{kind: "message", outcome, number, ref,
channel, recipient, subject, language, command, causedBy}` (`outcome` is `logged` or `refused`;
a refused one has no number and is logged at `warn`), and the flow's ids as the
`correlationId`/`causationId` annotations a feed narrows by. A push recipient is named by its
service only, since its token is a credential. Choice, made alone: the command reaches the
transport as an optional `causedBy` on `Messaging.message`, set by the outbound runtime through
`Messaging.withCause` from the item's source and never by a translation. The record had no other
way to learn it, and an optional field breaks no sender.

## 3. Order

[PV1](#pv1-a-record-per-capability), then [PV2](#pv2-the-local-platform-answers) and
[PV4](#pv4-a-logged-message-has-a-stated-shape), which are independent; [PV3](#pv3-a-deployed-platform-answers) last.

## 4. Open questions

**PVQ1.** *Is PersonCheck's local provider worth a word of its own?* **Recommendation: yes,
`pass-all`**, so a reader can say plainly that the local check lets everyone through.
*Decided 2026-12-05, by the recommendation:* the local platform answers PersonCheck through
`pass-all` ([PV1](#pv1-a-record-per-capability)).
