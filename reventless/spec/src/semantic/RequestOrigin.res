/**
Where a command's request came from: the network address it was sent from and the
browser that sent it. Facts of the request, so neither the caller nor the app fills
them: the platform does, on the command path, as it fills an `@owner` field.

A record that proves how something was done keeps them: a consent, an acceptance of
terms, a withdrawal sent through a public form.

- the write path **overwrites** a marked field with what the transport read off the
  request, so a caller who writes an address of their own gets the same value as one
  who sends none;
- an exempt caller (the platform's own traffic, an operator) keeps a non-empty value
  it sends, which is how example data and migrations carry their own;
- a request with nothing to give fills `unknown`, so a missing header never refuses
  a consent;
- the field is optional for callers: the API's argument may be left out, and a form
  asks nothing for it;
- a marked field is sensitive: kept out of log lines. Mark the event field that
  records it `@pii`, as any value about a person.

@example
```rescript
@schema type command =
  | GiveConsent({@partitionTag memberId: string, @sourceAddress givenFrom?: string, @userAgent givenWith?: string})
```
*/
type fact =
  | SourceAddress
  | UserAgent

let factName = (fact: fact): string =>
  switch fact {
  | SourceAddress => "sourceAddress"
  | UserAgent => "userAgent"
  }

let originId: S.Metadata.Id.t<fact> = S.Metadata.Id.make(
  ~namespace="reventless",
  ~name="requestOrigin",
)

/** What a request with nothing to give fills a marked field with. */
let unknown = "unknown"

/** The longest browser string kept: a proof keeps what was sent, up to here. */
let maxLength = 512

/** Marks a schema as the field the platform fills with `fact`, and as sensitive.
    Layers onto whatever the schema already says, as `Owner.mark` does. */
let mark = (schema: S.t<'a>, fact: fact): S.t<'a> =>
  schema->S.Metadata.set(~id=originId, fact)->Sensitive.mark

/** `@s.matches(Reventless.RequestOrigin.sourceAddress)`: the request's network address. */
let sourceAddress: S.t<string> = S.string->mark(SourceAddress)

/** `@s.matches(Reventless.RequestOrigin.userAgent)`: the browser's `User-Agent` header. */
let userAgent: S.t<string> = S.string->mark(UserAgent)

/** The fact this exact schema is marked with. Does not look through wrappers. */
let factOf = (schema: S.t<unknown>): option<fact> => S.Metadata.get(schema, ~id=originId)

/** The fact of a field, wherever inside the field's type the marker sits: an optional
    field keeps it inside the union wrapper. */
let fieldFact = (schema: S.t<unknown>): option<fact> =>
  switch factOf(schema) {
  | Some(f) => Some(f)
  | None => schema->Semantic.unwrapOptional->Option.flatMap(factOf)
  }

/** The marked fields of an object schema with their facts, in declaration order. */
let fieldsOf = (schema: S.t<unknown>): array<(string, fact)> =>
  switch schema {
  | Object({properties}) =>
    properties
    ->Dict.toArray
    ->Array.filterMap(((name, field)) => field->fieldFact->Option.map(f => (name, f)))
  | _ => []
  }

let fieldNames = (schema: S.t<unknown>): array<string> =>
  schema->fieldsOf->Array.map(((name, _)) => name)

/** The marked fields of one constructor of a command union, by its tag: only the
    variant being issued is filled. `[]` for an unknown tag. */
let variantFields = (schema: S.t<unknown>, ~variant: string): array<(string, fact)> =>
  schema->Semantic.unionVariant(~variant)->Option.mapOr([], fieldsOf)
