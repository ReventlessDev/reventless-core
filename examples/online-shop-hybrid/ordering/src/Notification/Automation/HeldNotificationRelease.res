// HeldNotificationRelease AutomationSlice.
//
// Releases a notification that waits once its time is up. One item per waiting
// notification, with the time it is due and the wording to send; the recipient
// looking at the subject first completes it, and nothing is sent.
//
// The tick sweeps every minute, sooner than the plugin's heartbeat, so a
// notification is late by at most that.

@@reventless.spec

// The rule somebody configured, where one asked. An `origin` is a string or an object,
// which the item's public list could only show as text.
@schema
type configuredRule = {ruleId: string, ruleVersion: string}

@schema
type todoItem = {
  recipientId: string,
  reference: string,
  subjectType: string,
  subjectRef: string,
  subject: string,
  @pii("recipientId") body: string,
  configuredRule?: configuredRule,
  dueAt: float,
}

@schema
type command =
  | ReleaseHeldNotification({
      recipientId: string,
      reference: string,
      subjectType: string,
      subjectRef: string,
      subject: string,
      @pii("recipientId") body: string,
      origin: NotificationPreferences.origin,
    })

// An hour of sweeps. One given up on would wait for good, and every later one about
// the same subject would join it.
let maxRetries = 60
let targetName = "NotificationPreferences"
let schedule = Some(Reventless.Schedule.Every(Minutes(1)))
