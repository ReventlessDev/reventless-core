# Plan: a command knows when, and in which language, it was sent

> **Status:** 📝 Proposed, 2026-12-02: not started; [CWLQ1 to CWLQ3](#5-open-questions) to be
> settled first. The UI kit's half is
> [a form asks a list of choices as boxes, and a language from a list](https://github.com/ReventlessDev/reventless-ui/blob/HEAD/docs/plans/a-form-asks-a-list-of-choices-as-boxes-and-a-language-from-a-list.md).
>
> **Questions and short answers:**
>
> 1. *What is it for?* **A decision that needs when its command was sent, or the language the page
>    was read in, without asking the person.** A consent kept with when it was given and in which
>    language the text was shown; a booking checked against a sale window; a row named by when it
>    started (*started at 21:17*) ([§1](#1-in-plain-words)).
> 2. *Does an event not have its time already?* **It does, as `meta.time`, but a decision does not
>    see it.** `decide` is given its command and its state only, so a moment it checks or writes
>    words from must come in the command, where today the caller types it
>    ([§2](#2-what-there-is-today)).
> 3. *How is it written in a spec?* **Two more markers beside the request's address and browser**:
>    `@sentAt` on a `datetime` field, and `@pageLanguage` on a `Language` field
>    ([CWLD1](#3-decisions), [CWL1](#4-steps)).
> 4. *Where is the value filled?* **On the command path, beside the request origin's fill**: the
>    moment from the platform's clock, the same instant the command's events take as `meta.time`;
>    the language from what the UI kit says the page was shown in ([CWLD2](#3-decisions),
>    [CWL2](#4-steps)).
> 5. *Can a caller send it?* **No, as for the request's address: a value a caller sends is
>    replaced.** An exempt caller keeps a value it sends, so example data replays at its own
>    moments ([CWLD3](#3-decisions)).
> 6. *What does the form show?* **Nothing for either**: the kit draws no input for a marked field,
>    as it draws none for the request's address ([CWL4](#4-steps)).
>
> **Relates to:** the markers this joins,
> [done/a-command-keeps-where-its-request-came-from.md](done/a-command-keeps-where-its-request-came-from.md)
> · the owner stamp they all mirror,
> [done/owner-scoped-identity-and-reads.md](done/owner-scoped-identity-and-reads.md) · a value's
> words in the reader's language,
> [a-value-type-anyone-may-declare.md](a-value-type-anyone-may-declare.md).
>
> **Ids:** `CWLD` (decision) in [§3](#3-decisions), `CWL` (step) in [§4](#4-steps), `CWLQ`
> (question) in [§5](#5-open-questions).

---

## 1. In plain words

A form asks a person what they know: who comes, which ticket, which boxes they tick. It should not
ask them when they are filling it in, or in which language they are reading it: the platform knows
both better than they do, and a person can type anything.

Yet some decisions need them. A consent is kept with when it was given and the language of the text
that was shown; a booking is refused after its sale window closes; a session is named by when it
started. Each needs the moment, or the language, in its command. This plan lets a command field say
the platform fills it, as it fills the request's address and browser today.

## 2. What there is today

- **The request origin.** `RequestOrigin.sourceAddress` and `RequestOrigin.userAgent` mark a
  command's `string` field that the command path fills from the request, beside the owner stamp,
  replacing a caller's value; the kit draws no input for it
  ([done/a-command-keeps-where-its-request-came-from.md](done/a-command-keeps-where-its-request-came-from.md)).
- **An event's moment.** The command handler stamps `meta.time` on each event it records, the
  domain-meaningful time a projection reads. `decide` does not see it: it is given the command and
  the state.
- **A moment on a command today** is a `datetime` field the caller fills; a generated form asks
  for it, required, as for any other.
- **The reader's language.** The kit speaks the viewer's language and knows which one it shows; a
  request carries the browser's `Accept-Language` header, which is not the same thing once the
  reader picks another language in the app.

## 3. Decisions

| # | Decision | Why |
|---|---|---|
| **CWLD1** | Two markers in `RequestOrigin`: `sentAt` on a `datetime` field, `pageLanguage` on a `Language` field | Both are facts of the request the platform fills, as the address and browser are; one module keeps one rule |
| **CWLD2** | `sentAt` is the platform's clock when the command path takes the command, the instant its events' `meta.time` then takes; `pageLanguage` is the language the kit says the page was shown in, else the first of `Accept-Language`, else the app's first language | The decision sees the same moment its events record; the kit knows what it showed, the browser only what it prefers |
| **CWLD3** | The fill overwrites a caller's value, as the request origin's does; an exempt caller keeps a non-empty value it sends | Example data and migrations replay at their own moments and in their own languages; a caller must not choose either |
| **CWLD4** | Neither is personal data | A moment and a language identify nobody, unlike an address or a browser |

## 4. Steps

| Step | What | Size |
|---|---|---|
| CWL1 | `RequestOrigin.sentAt`, `RequestOrigin.pageLanguage`, the JSON Schema key's two new values | S |
| CWL2 | The command path fills them: the moment from its clock, the language from the payload's origin | S |
| CWL3 | The transports carry the page's language: the kit's header, else `Accept-Language` | S |
| CWL4 | The kit's half: it sends the language it shows, and draws no input for either | S, UI repo |
| CWL5 | The ppx: `@sentAt`, `@pageLanguage` | S |
| CWL6 | The docs, and an open example | S |

**CWL1. The markers.** In `spec/src/semantic/RequestOrigin.res`: `sentAt`, a refinement of the
`datetime` schema, and `pageLanguage`, one of the `Language` value type's, each writing
`x-reventless-request-origin` with its fact; `variantFields` answers them as it answers the
address and the browser. *Exit:* a spec test reads both off a command's schema.

**CWL2. The fill.** `stampOriginFields` fills a `sentAt` field with the command path's own time,
taken once per command from the platform's clock (the capability a test fixes), and keeps it for
the events' `meta.time`, so both are one instant; a `pageLanguage` field from the payload's origin.
*Exit:* `RequestOriginStampingTest`: a caller's moment and language replaced, an exempt caller's
kept, an event's `meta.time` the command's `sentAt`.

**CWL3. The transports.** The payload's origin gains `language`. The local platform and AWS read
the kit's header, `x-reventless-language` ([CWLQ1](#5-open-questions)), else the first tag of
`Accept-Language`. *Exit:* the local platform's origin test, and the AppSync request code's.

**CWL4. The kit.** In the UI repo
([its plan](https://github.com/ReventlessDev/reventless-ui/blob/HEAD/docs/plans/a-form-asks-a-list-of-choices-as-boxes-and-a-language-from-a-list.md)):
every request the kit sends says the language it shows, and a generated form draws no input for a
`sentAt` or `pageLanguage` field.

**CWL5. The ppx.** `@sentAt` on a `datetime` field, `@pageLanguage` on a `Language` field.
*Exit:* the ppx's fixture.

**CWL6. The docs and an example.** A section beside the request origin's in the UI configuration
docs; the hybrid shop's `PlaceOrder`, which keeps where an order was placed from, keeps when and in
which language, its scenario pinning the event and its seed sending its own.

## 5. Open questions

**CWLQ1.** *Which header carries the page's language?* **Recommendation:** `x-reventless-language`,
set by the kit on every request, beside the platform's other headers: `Accept-Language` says what
the browser prefers, not what the reader chose in the app.

**CWLQ2.** *Should `sentAt` be the time the command path takes the command, or the time the event
is stored?* **Recommendation:** the command path's, the one `meta.time` already is: storage time
(`recordedAt`) differs between platforms and is for diagnostics.

**CWLQ3.** *Should a client's own clock count, for a device that was offline?* **Recommendation:**
not through these markers: a device that knows when something happened sends it as a field of its
own, typed, as a meter reading's time is; the marker is the platform's word only.

## 6. Acceptance

- A command field marked `@sentAt` or `@pageLanguage` is filled by the platform, never by the
  caller but an exempt one, on both platforms.
- A `sentAt` and the events' `meta.time` are one instant.
- A generated form asks for neither.
- The docs and an open example show both.

## 7. Out of scope

- **A time zone of the reader.** The moment is an instant; words for it are written in the app's
  own zone, as today.
- **A preferred language kept on a person.** That is the app's to keep, from what the person
  chooses; this is the language one request was read in.
