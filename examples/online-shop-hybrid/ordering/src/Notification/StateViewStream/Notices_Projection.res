@@reventless.projection

// Keyed by recipient AND reference. Two people told about one thing share its
// reference, and a caller who marks a reference that is not theirs must reach no
// row at all.
let keyOf = (~recipientId, ~reference) => `${recipientId}:${reference}`

let project = ({event, meta}) =>
  switch event {
  // `UpdateWithDefault`, so a request that arrives twice does not turn a notice
  // that was read back into an unread one.
  | NotificationRequested({
      recipientId,
      category,
      reference,
      channel: Inbox,
      subjectType,
      subjectRef,
      subject,
      body: Value(body),
    }) => [
      UpdateWithDefault(
        keyOf(~recipientId, ~reference),
        {
          recipientId,
          reference,
          category,
          reading: Unread,
          subject,
          body,
          subjectType,
          subjectRef,
          noticedAt: meta.time,
        },
        state => state,
      ),
    ]
  // Sent on another channel, or kept for a recipient who has been erased.
  | NotificationRequested(_) => []
  // The first reading is the one the row dates.
  | NotificationRead({recipientId, reference}) => [
      Update(
        keyOf(~recipientId, ~reference),
        state =>
          switch state.reading {
          | Unread => {...state, reading: Read, readAt: meta.time}
          | Read => state
          },
      ),
    ]
  }
