/**
Facts of a command's request: the network address it was sent from, the browser that
sent it, when it was sent and the language its page was shown in. Neither the caller
nor the app fills them: the platform does, on the command path, as it fills an
`@owner` field.

A record that proves how something was done keeps them: a consent, an acceptance of
terms, a withdrawal sent through a public form. A decision that checks a moment (a
sale window) or writes words in the reader's language reads them too.

- the write path **overwrites** a marked field with what the transport read off the
  request, so a caller who writes an address of their own gets the same value as one
  who sends none;
- an exempt caller (the platform's own traffic, an operator) keeps a non-empty value
  it sends, which is how example data and migrations carry their own;
- a request with nothing to give fills `unknown`, so a missing header never refuses
  a consent; a language with nothing to give is the app's first;
- `sentAt` is the platform's clock when the command path takes the command, and the
  command's events take the same instant as `meta.time`; a command that never passes that
  path (one a translation or an automation sends) takes, as it is decoded, the moment its
  meta was made at, so a decision may require the field;
- the field is optional for callers: the API's argument may be left out, and a form
  asks nothing for it;
- an address or a browser is sensitive: kept out of log lines. Mark the event field
  that records it `@pii`, as any value about a person. A moment and a language
  identify nobody and are not.

@example
```rescript
@schema type command =
  | GiveConsent({
      @partitionTag memberId: string,
      @sourceAddress givenFrom?: string,
      @userAgent givenWith?: string,
      @sentAt givenAt?: Reventless.DateTime.t,
      @pageLanguage shownIn?: Reventless.Language.t,
    })
```
*/
type fact =
  | SourceAddress
  | UserAgent
  | SentAt
  | PageLanguage

let factName = (fact: fact): string =>
  switch fact {
  | SourceAddress => "sourceAddress"
  | UserAgent => "userAgent"
  | SentAt => "sentAt"
  | PageLanguage => "pageLanguage"
  }

/** Whether a fact is about a person: an address and a browser are, a moment and a
    language are not. */
let isPersonal = (fact: fact): bool =>
  switch fact {
  | SourceAddress | UserAgent => true
  | SentAt | PageLanguage => false
  }

let originId: S.Metadata.Id.t<fact> = S.Metadata.Id.make(
  ~namespace="reventless",
  ~name="requestOrigin",
)

/** What a request with nothing to give fills a marked field with. */
let unknown = "unknown"

/** The longest browser string kept: a proof keeps what was sent, up to here. */
let maxLength = 512

/** Marks a schema as the field the platform fills with `fact`, and a personal fact as
    sensitive. Layers onto whatever the schema already says, as `Owner.mark` does. */
let mark = (schema: S.t<'a>, fact: fact): S.t<'a> => {
  let marked = schema->S.Metadata.set(~id=originId, fact)
  fact->isPersonal ? marked->Sensitive.mark : marked
}

/** `@s.matches(Reventless.RequestOrigin.sourceAddress)`: the request's network address. */
let sourceAddress: S.t<string> = S.string->mark(SourceAddress)

/** `@s.matches(Reventless.RequestOrigin.userAgent)`: the browser's `User-Agent` header. */
let userAgent: S.t<string> = S.string->mark(UserAgent)

/** `@s.matches(Reventless.RequestOrigin.sentAt)`: when the command path took the command. */
let sentAt: S.t<DateTime.t> = DateTime.schema->mark(SentAt)

/** `@s.matches(Reventless.RequestOrigin.pageLanguage)`: the language the page was shown in. */
let pageLanguage: S.t<Language.t> = Language.schema->mark(PageLanguage)

/** The page's language from what a request says: the kit's own header, else the first
    tag the browser prefers, each only when it is a well-formed tag. */
let languageOf = (~shown: option<string>, ~accepted: option<string>): option<Language.t> => {
  let tag = raw =>
    raw
    ->String.split(";")
    ->Array.get(0)
    ->Option.map(String.trim)
    ->Option.flatMap(t => t == "" || t == "*" ? None : Some(t))
    ->Option.flatMap(t => t->Language.fromInput->Result.mapOr(None, l => Some(l)))
  switch shown->Option.flatMap(tag) {
  | Some(l) => Some(l)
  | None => accepted->Option.flatMap(a => a->String.split(",")->Array.get(0))->Option.flatMap(tag)
  }
}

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

/** The moment a command's `sentAt` field holds, read off its encoded fields: what its
    events take as `meta.time`. `None` for a command without one. */
let sentAtOf = (schema: S.t<unknown>, ~variant: string, data: dict<JSON.t>): option<string> =>
  variantFields(schema, ~variant)
  ->Array.find(((_, fact)) => fact == SentAt)
  ->Option.flatMap(((field, _)) => data->Dict.get(field))
  ->Option.flatMap(JSON.Decode.string)
