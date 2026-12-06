# Plan: one inbound translation takes several messages

**Date:** 2026-12-06<br/>
**Status:** ✅ Built 2026-12-06, steps [IM1 to IM5](#2-the-steps), not yet released; tested on the
local platform only ([§4](#4-known-limits)).<br/>
**From:** the author's review of Amperia's Charging system on 2026-12-06: three inbound
translations, *Take Start Session From Charger*, *Take Report Meter Reading From Charger* and
*Take End Session From Charger*, all hear the same charger, and could be one, as its outbound
side became one *tell the charger*.<br/>
**Relates to:** the tools' plan that uses this,
reventless-tools `docs/plans/one-translation-hears-a-device.md`;
the tools' outbound plan,
reventless-tools `docs/plans/one-translation-tells-a-device.md`;
[stand-ins play what sits at an app's edge](done/stand-ins-play-what-sits-at-an-apps-edge.md);
[the inbound translation guide](../../packages/doc/docs-app/components/inboundtranslationslice.md).

> **Questions and short answers**
>
> - *Could one inbound translation send several commands before?* **Yes.** `command` is an open
>   type, and each command is checked against its own rule ([§1](#1-what-there-was)).
> - *What was missing?* **A way to say which message came in that keeps each message's required
>   fields.** A record with a `kind` field and every other field optional worked, and lost them
>   ([§1](#1-what-there-was)).
> - *What is the input now?* **A variant with a case per message**
>   ([IM1](#im1-a-variant-input-is-a-mutation-per-case)).
> - *What does the sender see?* **One URL and one secret; the body names its message in `TAG`.**
>   A signed-in caller sees one mutation per message
>   ([IM1](#im1-a-variant-input-is-a-mutation-per-case)).
> - *Does the spec name several targets?* **No.** The platform knows which slice declares each
>   command and publishes it as that slice's
>   ([IM2](#im2-each-command-is-published-as-its-own-slices), [IMQ1](#3-what-was-decided)).
> - *Does an existing translation change?* **No.** A record input keeps its one mutation and its
>   name.

The steps are numbered IM1 to IM5, IM for *inbound messages*; the decisions IMQ1 to IMQ3.

## 1. What there was

- **`command` is open.** A translation returns `(targetId, command)` pairs of any constructor, and
  [InboundTranslationSlice_Callback.res](../../reventless/core/src/components/InboundTranslationSlice/InboundTranslationSlice_Callback.res)
  checks each against its own rule.
- **`targetName` is one string.** Every command was stamped with it as its service, whichever
  slice it went to. Nothing routes on it for a DCB slice, whose events are published under their
  log's name, so a command for another slice still arrived; it only said the wrong sender.
- **The mutation's arguments are read from an object.**
  `GraphQL_FragmentGenerator.deriveMutationFieldFromObject` gives a variant input a mutation with no
  arguments, so a variant input was reachable through its webhook only, and neither a seed's play
  nor a stand-in, which check a body against that mutation, could send to it.
- **A sensitive field was found on an object only**, so a variant input's were written to the audit
  row.

## 2. The steps

### IM1. A variant input is a mutation per case

- `InboundTranslationSlice_Callback.mutationDoors` answers a slice's mutations: one named
  `<Plugin>_<Slice>` for a record, one named `<Plugin>_<Slice>_<Case>` per case of a variant, each
  with the schema its arguments are read from.
- `inputOf` puts a case's tag back on the arguments its mutation was called with, so `receive`
  parses what the webhook is posted. A case that holds nothing is its name alone.
- [Dcb_Builder.res](../../reventless/core/src/components/Dcb/Dcb_Builder.res) registers, binds
  and routes one mutation per door where it had one per slice; the schema generator already finds
  a field's case by the last part of its name.
- **Tests:** `InboundTranslationCasesTest` in the local package.

### IM2. Each command is published as its own slice's

- `Dcb_Builder` knows which StateChangeSlice declares each command, and `retargeted` stamps a
  command with that slice before it is published. A command no slice declares, an aggregate's,
  keeps `targetName`.
- The spec does not change: see [IMQ1](#3-what-was-decided).

### IM3. A variant input's sensitive fields are withheld

- `sensitiveFields` reads every case; a field marked in any of them is withheld from the audit row.

### IM4. A seed and a stand-in check a body by its case

- [Seed_Commands.res](../../reventless/seed/src/Seed_Commands.res) gains `casesForSlice`,
  `describesSlice` and `checkDoorBody`: a body that names its case in `TAG` is checked against
  that case's mutation, and one that names none, or a case the door has not, is refused with the
  cases there are.
- `Seed_Play` and `Standin_Runtime` use them where they looked for the slice's one mutation.
- **Tests:** `Seed_CommandsTest`.

### IM5. The fixture app takes two messages through one door

- The stand-in fixture gains `TakeFromCharger`, a variant of *joined* and *reading*, beside its
  `MeterCharger`. `Standin_PlatformTest` posts both cases through the one signed URL of a running
  local platform, is refused by the register decision on a repeat, and records a reading sent as
  its case's mutation.
- [The inbound translation guide](../../packages/doc/docs-app/components/inboundtranslationslice.md#one-slice-for-several-messages)
  and [the stand-ins guide](../../packages/doc/docs-app/components/standins.md) say it.

## 3. What was decided

**IMQ1.** Does the spec name several targets? **No.** The commands' type already says where they
go, and the platform reads it. A second list in the spec would be a place to disagree with it, and
a new spec member needs a PPX release before any spec compiles. `targetName` stays, as the first
target.

**IMQ2.** What is a case's mutation called? **`<Plugin>_<Slice>_<Case>`.** A case is usually named
after the command it becomes, and `<Plugin>_<Case>` is that command's own mutation.

**IMQ3.** How does a body say its case? **In `TAG`**, as every variant the platform writes does: a
command, an event. A sender that cannot write that field keeps a record input with a field of its
own, as before.

## 4. Known limits

1. **Not run on AWS.** The AppSync resolvers and the command Lambda's routing are made from the
   same list of doors, and no deploy has exercised a variant input yet.
2. **A mutation name over 48 characters gets no subscription**, as any does; a case's name is
   longer than its slice's.
3. **A plugin's definition still names one `targetName`.** A reader that draws where a translation
   sends reads its `commandTypes`.
4. **No order between a device's messages**, as with one translation each.
