// A logging messaging transport: accepts every message, delivers none, prints
// each one to the log.
//
// Provider-neutral and therefore here rather than beside either platform's own
// transport: both use it, and two copies would drift into two different ideas of
// what a logged send looks like. It is the counterpart to
// `Messaging_Ses_Backend` and deliberately the same shape — `channels` derived
// from the sender, `send` answering the shared `Messaging` vocabulary, `provider`
// closing over the sender. A slice reaches it through the injected capability
// record and cannot tell which one it got, which is the property that makes
// running a shop against it worth anything.
//
// **Accepting is the honest answer here, not a shortcut.** The alternative is
// `Capabilities.none`, which reports `Unavailable` — a *retryable* outage, so
// every notification is retried three times and then recorded as failed. A
// delivery view that is all failures teaches the wrong thing about a competency
// that works. Nothing leaves the process either way; the difference is only
// whether the outcome tells the truth about the domain.
//
// It refuses nothing a real provider would refuse, and that is the tradeoff to
// know: SES rejects a message with no subject, this does not, so a bug of that
// shape is caught on the real transport and not here.
//
// Runtime-pure: no Pulumi import, so it can be bundled into a Lambda entry point
// without dragging deploy-time modules into the cold-start graph.

/** Logged messages are numbered rather than given a random id: someone reading two
    log lines wants to know they are two messages, and a counter says so at a
    glance where a uuid does not. Per process, like the transport itself. */
let sent = ref(0)

/**
The channels this transport can attempt.

Derived from the sender exactly as SES derives it, so a platform that chose this
transport but named no address publishes the same empty list an unprovisioned
deployment does. SMS and push are absent for the same reason they are absent
there — no transport — and answer `UnsupportedChannel`, which is settled rather
than retried.
*/
let channels = (~sender: string): array<Reventless.Messaging.channel> => sender == "" ? [] : [Email]

/** The message as it would have gone out, headers and all.

    The whole point of the transport: someone checking that a notification says the
    right thing needs the words, not a line saying words were sent. Rendered as
    one record rather than a line per header so two concurrent sends cannot
    interleave into one unreadable message. */
let render = (
  ~ref_: string,
  ~sender: string,
  ~to_: string,
  ~message: Reventless.Messaging.message,
) =>
  [
    `${ref_} — logged, not sent`,
    `  From:    ${sender}`,
    `  To:      ${to_}`,
    `  Subject: ${message.subject->Option.getOr("(none)")}`,
    ...message.language->Option.mapOr([], language => [`  Content-Language: ${language}`]),
    "",
    message.body,
  ]->Array.join("\n")

/** Where a recipient is reached, as the record names it. A push address is named by
    its service only: its token is a credential, not a name. */
let recipientName = (recipient: Reventless.Messaging.recipient): string =>
  switch recipient {
  | ToEmail(address) => address->Reventless.Email.toString
  | ToSms(phone) => phone->Reventless.Phone.toString
  | ToPush(address) =>
    address->Reventless.Messaging.serviceOf->Reventless.Messaging.pushServiceToString
  }

/**
The fields of a message's log record, beside its text: a reader lists what a
platform sent from them without parsing prose.

`outcome` is `logged` for an accepted message, which carries its `number` and `ref`,
and `refused` for one on a channel this transport has none for. `command` is the
id of the command whose flow sent it, and `causedBy` the message whose handling
did, where the runtime said.
*/
let fields = (
  ~number: option<int>,
  ~recipient: Reventless.Messaging.recipient,
  ~message: Reventless.Messaging.message,
): JSON.t =>
  [
    ("kind", JSON.Encode.string("message")),
    ("outcome", JSON.Encode.string(number->Option.isSome ? "logged" : "refused")),
  ]
  ->Array.concat(
    number->Option.mapOr([], n => [
      ("number", JSON.Encode.int(n)),
      ("ref", JSON.Encode.string(`log:${n->Int.toString}`)),
    ]),
  )
  ->Array.concat([
    (
      "channel",
      recipient
      ->Reventless.Messaging.channelOf
      ->Reventless.Messaging.channelToString
      ->JSON.Encode.string,
    ),
    ("recipient", recipient->recipientName->JSON.Encode.string),
  ])
  ->Array.concat(message.subject->Option.mapOr([], s => [("subject", JSON.Encode.string(s))]))
  ->Array.concat(message.language->Option.mapOr([], l => [("language", JSON.Encode.string(l))]))
  ->Array.concat(
    message.causedBy->Option.mapOr([], c => [
      ("command", JSON.Encode.string(c.correlationId)),
      ("causedBy", JSON.Encode.string(c.msgId)),
    ]),
  )
  ->Dict.fromArray
  ->JSON.Encode.object

let comp = "Messaging:Log"

/** The record of one message: its text, its fields as `detail`, and its flow's ids as
    annotations, so a feed narrowed to a correlation id shows it. */
let record = (
  ~level: Logger.level,
  ~number: option<int>,
  ~recipient: Reventless.Messaging.recipient,
  ~message: Reventless.Messaging.message,
  text: string,
) =>
  if Logger.shouldLog(level, ~comp, ()) {
    Logger.emit(
      ~level,
      ~comp,
      ~detail=fields(~number, ~recipient, ~message),
      ~annotations=?message.causedBy->Option.map(c =>
        Dict.fromArray([("correlationId", c.correlationId), ("causationId", c.msgId)])
      ),
      text,
    )
  }

/** Accept the message, print it, deliver nothing. A message on a channel this
    transport has none for is refused, and its record says so. */
let send = async (
  ~sender: string,
  ~recipient: Reventless.Messaging.recipient,
  ~message: Reventless.Messaging.message,
): result<Reventless.Messaging.receipt, Reventless.Messaging.failure> =>
  switch recipient {
  | ToSms(_) | ToPush(_) =>
    let channel = recipient->Reventless.Messaging.channelOf
    record(
      ~level=Warn,
      ~number=None,
      ~recipient,
      ~message,
      `refused: the log transport has no ${channel->Reventless.Messaging.channelToString} channel`,
    )
    Error(UnsupportedChannel(channel))
  | ToEmail(address) =>
    if sender == "" {
      // The wording an unprovisioned platform gave before this transport existed.
      // It is what lands in the delivery view's `detail`, and a platform that
      // provisions nothing should still read the way it always did.
      Error(Unavailable("no messaging provider is configured for this platform"))
    } else {
      sent := sent.contents + 1
      let ref_ = `log:${sent.contents->Int.toString}`
      record(
        ~level=Info,
        ~number=Some(sent.contents),
        ~recipient,
        ~message,
        render(~ref_, ~sender, ~to_=address->Reventless.Email.toString, ~message),
      )
      Ok({ref: ref_})
    }
  }

/** The port, closed over the sender this platform was given. What a platform's
    capability record carries when logging is the chosen transport.

    No push service, so `makeProvider` publishes no `Push` channel — the same
    empty answer this transport gives for SMS, and for the same reason. */
let provider = (~sender: string): Reventless.Messaging.provider =>
  Reventless.Messaging.makeProvider(~emailAndSms=channels(~sender), ~pushServices=[], ~send=(
    ~recipient,
    ~message,
  ) => send(~sender, ~recipient, ~message))
