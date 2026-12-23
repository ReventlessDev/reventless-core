// Notices StateViewSliceStream.
//
// The notices a recipient reads in the shop itself, behind a bell: one row per
// request on the `Inbox` channel. Trait-owned, like the directory.

@@reventless.spec

// Declared unread first, which is the order the list shows its sections in.
@schema
type reading =
  | Unread
  | Read

@schema
type state = {
  // A recipient reads their own notices and nobody else's. The same field
  // `MarkNotificationRead` is `@owner`-stamped on.
  @owner @scan @scanSort recipientId: string,
  // What `MarkNotificationRead` names the notice by.
  reference: string,
  category: NotificationPreferences.category,
  // `@scan` so a bell can ask for the unread ones alone.
  @scan @groupBy reading: reading,
  @displayName subject: string,
  body: string,
  // What the notice is about, for a link to it. Both may be empty.
  subjectType: string,
  subjectRef: string,
  @scanSort noticedAt: Reventless.DateTime.t,
  readAt?: Reventless.DateTime.t,
}

@schema
type consumedEvent =
  | NotificationRequested({
      recipientId: string,
      category: NotificationPreferences.category,
      reference: string,
      channel: NotificationPreferences.channel,
      subjectType: string,
      subjectRef: string,
      subject: string,
      @pii body: string,
    })
  | NotificationRead({recipientId: string, reference: string})
