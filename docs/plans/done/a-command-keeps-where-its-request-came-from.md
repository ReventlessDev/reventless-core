# Plan: a command keeps where its request came from

> **Status:** ✅ Done, 2026-12-02: [RXC1 to RXC7](#4-steps) built; [RXCQ1 to
> RXCQ3](#5-open-questions) settled as their recommendations say. Where the build differs from
> the steps:
> - the markers live in `spec/src/semantic/RequestOrigin.res` as `sourceAddress` and `userAgent`,
>   with `variantFields(schema, ~variant)` answering each field with its fact
>   ([RXC1](#4-steps));
> - a marked command field is also sensitive, so log lines leave it out. The marker cannot name
>   whose data it is, so the event field that keeps the value is the app's to mark `@pii`, as any
>   value about a person ([RXCD5](#3-decisions));
> - the fill's tests are `RequestOriginStampingTest`, with the mutation argument and the JSON
>   Schema key ([RXC2](#4-steps), [RXC4](#4-steps));
> - [RXC3](#4-steps): the local platform's test reads the origin off the context the server
>   builds (`LocalRequestOriginTest`); the event that records it is pinned by the shop's scenario
>   and played by its seed player. On AWS both mutation kinds send the origin, and the visitor's
>   door now counts by the same last forwarded-for entry ([RXCQ1](#5-open-questions));
>   `AppSync_RequestOriginTest` runs the request code. Not yet seen on a deployed stack;
> - [RXC4](#4-steps): the UI kit's half is in the UI repo: `SchemaAnnotations` reads
>   `x-reventless-request-origin`, and a generated command form draws no input for it;
> - [RXC5](#4-steps): `@sourceAddress` / `@userAgent` take a `string` field, optional or not, one
>   marker per field; the ppx's vocabulary lists both;
> - [RXC7](#4-steps): the hybrid shop's `PlaceOrder` keeps `placedFrom` and `placedWith`, proof
>   that the shopper agreed to the terms, and `OrderPlaced` records them `@pii`. The seed sends
>   documentation addresses of its own, which its exempt caller keeps.
>
> **Questions and short answers:**
>
> 1. *What is it for?* **A record that has to show how and from where something was done.** A
>    consent given on a booking form, an acceptance of terms, a withdrawal sent through a public
>    form: the app keeps the network address and the browser it came from, as proof
>    ([§1](#1-in-plain-words)).
> 2. *Why can the app not ask for them?* **Because the caller would choose them.** A field a form
>    sends is the caller's to fill; proof must come from the request itself, as the owner of a
>    record comes from the caller's identity, never from the arguments ([RXCD1](#3-decisions)).
> 3. *How is it written in a spec?* **A marker on the command field the platform fills**:
>    `@s.matches(Reventless.RequestOrigin.sourceAddress)` or
>    `@s.matches(Reventless.RequestOrigin.userAgent)` on a `string` field, written `@sourceAddress`
>    and `@userAgent` by the ppx ([RXC1](#4-steps), [RXC5](#4-steps)).
> 4. *Where is the value filled?* **On the command path, beside the owner stamp and the issued
>    code**, from what the transport read off the request; the decision gets it as an argument, and
>    the event records it ([RXCD2](#3-decisions), [RXC2](#4-steps)).
> 5. *Where does the platform read it?* **Where it reads it today for the limit on anonymous
>    doors**: the local platform from the socket, AWS from the forwarded-for header AppSync adds;
>    the browser from the `User-Agent` header ([§2](#2-what-there-is-today), [RXC3](#4-steps)).
> 6. *Can a caller send it?* **No: a value a caller sends is replaced**, as an owner is. An exempt
>    caller (the platform's own traffic, example data, a migration) keeps a value it sends
>    ([RXCD3](#3-decisions)).
> 7. *Is it personal data?* **Yes**, and a field so marked is personal as any name is: it is
>    redacted and encrypted as [the personal-field plan](../a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md)
>    marks fields ([RXCD5](#3-decisions)).
>
> **Relates to:** the stamp this mirrors,
> [owner-scoped-identity-and-reads.md](owner-scoped-identity-and-reads.md) · the issued code
> filled in the same place, [a-reference-code-is-made-by-the-platform.md](../a-reference-code-is-made-by-the-platform.md)
> · personal fields,
> [a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md](../a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md).
>
> **Ids:** `RXCD` (request context, decision) in [§3](#3-decisions), `RXC` (step) in
> [§4](#4-steps), `RXCQ` (question) in [§5](#5-open-questions).

---

## 1. In plain words

Some records prove how something was done. A visitor ticks *I agree to the terms* on a booking
form, or gives consent to be written to; later, someone may ask when, and from where. The usual
proof is the time, the version of what was agreed to, the network address the request came from,
and the browser that sent it.

The time is the event's own. The version is what the form showed, the app's to say. The address
and the browser are neither the caller's nor the app's: they are facts of the request. Today a
spec can only make them fields of the command, which the form then fills, so a caller can write
any address and any browser into the proof. This plan lets a command field say it is filled from
the request, by the platform, as an owner field is filled from the caller's identity.

## 2. What there is today

- **The owner stamp.** `CommandGenerator_Callback.stampOwnerFields` overwrites every
  `Owner`-marked field of the command being issued with the caller's id, in the one function every
  transport's payload passes through ([the owner plan](owner-scoped-identity-and-reads.md)).
  `stampIssuedFields` fills a reference code in the same place
  ([the reference-code plan](../a-reference-code-is-made-by-the-platform.md)). An exempt caller is
  left alone by both.
- **The request's address, read for the limit on anonymous doors.** The local platform reads it
  off the socket (`Auth_GraphqlContext.sourceAddressOf`, not a forwarded header, which the caller
  writes) and puts it in the resolver context as `sourceAddress`; the command and view resolvers
  pass it to the limit. On AWS, a visitor's door sends `sourceAddress` from the forwarded-for
  header AppSync adds (`AppSync_VisitorCode.sourceAddress`). Neither reaches the command.
- **The request context at sign-in.** `Auth_Adapter.requestContext` has `sourceIp` and
  `userAgent`, read when a request authenticates, and kept nowhere after.
- **The command payload.** `CommandGenerator.payload` carries the command's name, its arguments,
  the caller's identity and the message meta: nothing of where the request came from.

## 3. Decisions

| # | Decision | Why |
|---|---|---|
| **RXCD1** | A **marker** on a command field says it is filled from the request: `RequestOrigin.sourceAddress`, `RequestOrigin.userAgent`; the field's type stays `string` | Only the command is filled from the request; the event and the view carry the value as any string. One marker per fact, as one per owner and per issued code |
| **RXCD2** | The value is filled on the command path, before the handler, beside the owner stamp | `decide` stays a function of its input, the event records the value, and a replay gives the same state; the stamp's place already sees every transport's payload |
| **RXCD3** | The field is overwritten for every caller but an exempt one, which keeps a non-empty value it sends; a request with nothing to give fills `unknown` | A caller who writes their own address must get the same result as one who sends none; example data and migrations carry their own; a missing value must not refuse a consent |
| **RXCD4** | The transport reads what it already trusts: the socket's address on the local platform, the forwarded-for header AppSync writes on AWS, the `User-Agent` header on both | The same address the anonymous-door limit counts by; a header the caller writes is no proof of address |
| **RXCD5** | A field so marked is personal data | An address and a browser identify a person; they are redacted and encrypted with the other personal fields, and erased with them |

## 4. Steps

| Step | What | Size |
|---|---|---|
| RXC1 | `RequestOrigin`: the two markers, and the JSON Schema key that carries them | S |
| RXC2 | The command path fills a marked field from the payload's origin | S |
| RXC3 | The transports put the origin on the payload: local, AWS | S–M |
| RXC4 | The API and the UI kit leave a marked field out of what a caller sends | S |
| RXC5 | The ppx: `@sourceAddress`, `@userAgent` | S |
| RXC6 | The docs: how to use it | S |
| RXC7 | An open example uses it | S |

**RXC1. The markers.** `spec/src/semantic/RequestOrigin.res`, beside `ReferenceCode`:
`sourceAddress` and `userAgent`, each a schema refinement of `string` that writes
`x-reventless-request-origin: "sourceAddress"` (or `"userAgent"`) into the field's JSON Schema, and
`variantFieldNames(schema, ~variant, ~origin)` to find them, as `Owner.variantFieldNames` does.
*Exit:* a spec test reads both markers off a command's schema.

**RXC2. The fill.** `stampOriginFields(obj, ~commandSchema, ~command, ~scope, ~origin)` in
`CommandGenerator_Callback`, called after `stampOwnerFields`: each marked field set from the
payload's origin, an exempt caller's non-empty value kept, `unknown` where the origin has nothing.
`CommandGenerator.payload` gains `origin?: {sourceAddress?: string, userAgent?: string}`.
*Exit:* `CommandGeneratorTest`: a caller's value replaced; an exempt caller's kept; an empty
origin gives `unknown`.

**RXC3. The transports.** The local platform puts `sourceAddress` (already read) and the
`User-Agent` header into the resolver context and the payload. On AWS the command resolver's
request code sends the forwarded-for header's first entry and the `User-Agent` header, as the
visitor's door sends its source today. *Exit:* a local integration test reads both off a recorded
event; the AWS resolver code's test sees both in the payload.

**RXC4. Left out of what a caller sends.** A marked field is optional in the API's input, as an
issued field is, and the UI kit draws no input for it. *Exit:* the SDL of a command with a marked
field has it optional; the kit's form test draws none.

**RXC5. The ppx.** `@sourceAddress` and `@userAgent` on a `string` field of a command record write
the markers. *Exit:* the ppx's fixture.

**RXC6. The docs.** A section beside the reference code's in
[ui-configuration.md §2.7](../../../packages/doc/docs-app/ui-configuration.md#27-semantics--what-a-value-is):
what the markers mean, who fills them, and that they are personal.

**RXC7. An open example.** One of core's examples gains a command that keeps an acceptance or a
consent with its time, its address and its browser, its event carrying them, and a scenario that
pins the event. *Exit:* the example's GWT and its seed data, which an exempt caller fills.

## 5. Open questions

All three were settled as their recommendations say.

**RXCQ1.** *Is the forwarded-for header's first entry the right address on AWS?* AppSync appends
the address it saw; the first entry may be one a client wrote. **Recommendation:** take the last
entry AppSync added, not the first, and say so beside `AppSync_VisitorCode.sourceAddress`, which
should then read the same, so the limit and the proof count one address.

**RXCQ2.** *Should the browser be kept whole?* A `User-Agent` header can be long and says more
than a proof needs. **Recommendation:** keep it whole, capped at 512 characters: a proof is read
by a person who wants what was sent, and a shortened one could no longer be compared.

**RXCQ3.** *Should other facts of the request follow (the language the browser asked for, the
time zone)?* **Recommendation:** not now. Each is a marker of its own in `RequestOrigin` when an
app needs it; none is needed for proof.

## 6. Acceptance

- A command field marked `@sourceAddress` or `@userAgent` is filled by the platform on both
  platforms, never by the caller but an exempt one, and recorded by the event.
- The API and the UI kit ask nobody for it.
- It is personal data, redacted and encrypted with the others.
- An open example and the docs show it.

## 7. Out of scope

- **Where the user is.** An address is kept as a fact, never looked up.
- **Fingerprinting a browser.** Only the header the browser sends is kept.
- **The version of what was agreed to.** It is the app's to say, from what its form showed: a field
  as any other.
