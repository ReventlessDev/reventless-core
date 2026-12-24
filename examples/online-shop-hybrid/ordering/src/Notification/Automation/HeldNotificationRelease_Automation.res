@@reventless.automation

module OrderingDcbSource = {
  let name = "OrderingDcbEventLog"

  @schema
  type event =
    | NotificationHeld({
        recipientId: string,
        reference: string,
        subjectType: string,
        subjectRef: string,
        subject: string,
        // Written out, since `@pii` is read on a file's own types only.
        body: @s.matches(Reventless.Pii.marked(~subject="recipientId", S.string))
        Reventless.Pii.t<string>,
        origin: NotificationPreferences.origin,
        holdSeconds: int,
      })
    // The two ways a wait ends.
    | NotificationDropped({recipientId: string, reference: string})
    | NotificationCameDue({recipientId: string, reference: string})
}

// Two recipients told about one thing share its reference.
let itemId = (~recipientId, ~reference) => `${recipientId}:${reference}`

let configuredRuleOf = (origin: NotificationPreferences.origin) =>
  switch origin {
  | Default => None
  | Configured({ruleId, ruleVersion}) => Some({HeldNotificationRelease.ruleId, ruleVersion})
  }

let originOf = (item: HeldNotificationRelease.todoItem): NotificationPreferences.origin =>
  switch item.configuredRule {
  | None => Default
  | Some({ruleId, ruleVersion}) => Configured({ruleId, ruleVersion})
  }

module FromOrderingDcb = Mapping.Make(
  OrderingDcbSource,
  HeldNotificationRelease,
  {
    open OrderingDcbSource

    let collect = (event, ~sourceId as _, ctx: Reventless.AutomationSlice.context) =>
      switch event {
      | NotificationHeld({
          recipientId,
          reference,
          subjectType,
          subjectRef,
          subject,
          body: Value(body),
          origin,
          holdSeconds,
        }) => [
          (
            itemId(~recipientId, ~reference),
            (
              {
                recipientId,
                reference,
                subjectType,
                subjectRef,
                subject,
                body,
                configuredRule: ?configuredRuleOf(origin),
                dueAt: TraitNotification.Notification_Rule.dueAt(
                  ~recordedAt=ctx.recordedAt,
                  ~seconds=holdSeconds,
                ),
              }: HeldNotificationRelease.todoItem
            ),
          ),
        ]
      // The recipient was erased while it waited: nobody is left to tell.
      | NotificationHeld(_)
      | NotificationDropped(_)
      | NotificationCameDue(_) => []
      }

    let resolve = event =>
      switch event {
      | NotificationDropped({recipientId, reference})
      | NotificationCameDue({recipientId, reference}) =>
        Some(itemId(~recipientId, ~reference))
      | NotificationHeld(_) => None
      }
  },
)

// The tick makes no item: it only wakes the sweep.
module FromClock = Mapping.Make(
  Reventless.Clock,
  HeldNotificationRelease,
  {
    let collect = (_tick, ~sourceId as _, _ctx) => []
    let resolve = _ => None
  },
)

let mappings: array<module(Mapping)> = [module(FromOrderingDcb), module(FromClock)]

let process = (_id, item: HeldNotificationRelease.todoItem, ~now) =>
  now >= item.dueAt
    ? Some((
        item.recipientId,
        ReleaseHeldNotification({
          recipientId: item.recipientId,
          reference: item.reference,
          subjectType: item.subjectType,
          subjectRef: item.subjectRef,
          subject: item.subject,
          body: item.body,
          origin: originOf(item),
        }),
      ))
    : None

// The delivery view still shows it waiting.
let onExhausted = (_id, _item) => None
