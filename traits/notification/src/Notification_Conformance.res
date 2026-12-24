/**
The conformance suite, run by a host against its own graft. `Make(Binding).register()`
inside a Jest test file registers one `describe` block over the binding.

What it asserts is the competency, not the host: the directory, the fallback to
the host's posture, and — the part worth being strict about — that the different
ways to send nothing stay different facts.
*/
/** The suite's title, composed once and read twice: the suite registers it,
    and `certify-trait` computes the same string to find the run's assertions in
    a test report. Exported rather than inlined so neither side parses the
    other's prose. */
let suiteName = (host: string) => `${host} conforms to the notification trait`

module Make = (B: Notification.Binding) => {
  module G = ReventlessGwt.Decision_GWT.Make(B.Spec, B.Decision)
  module R = Notification_Rules

  let refOf = (reference, channel) => R.deliveryRef(~reference, ~channel, ~position=1)
  let requested = (category, reference, channel, address) =>
    B.requested(category, reference, channel, address, ~deliveryRef=refOf(reference, channel))
  let requestedConfigured = (category, reference, channel, address) =>
    B.requestedConfigured(
      category,
      reference,
      channel,
      address,
      ~deliveryRef=refOf(reference, channel),
    )

  // A host's posture may keep a kind by default, and then every request below would
  // carry a second fact. Off by choice, the address channels are asserted alone.
  let created = Array.concat(
    B.Consumed.created,
    [B.Consumed.unsubscribed(B.transactional, Inbox), B.Consumed.unsubscribed(B.optional, Inbox)],
  )
  let announced = Array.concat(created, [B.Consumed.announced(B.addressA)])

  let register = () =>
    G.describe(suiteName(B.Spec.name), () => {
      G.test("an announced contact is recorded", () =>
        G.givenEvents(B.Consumed.created)
        ->G.whenCmd(B.announce(B.addressA))
        ->G.thenEvent(B.announced(B.addressA))
      )

      // The relay re-announces on every contact event a host publishes, and its
      // row completes on the publish rather than on an event coming back — so
      // saying nothing is safe here, and recording a change that did not happen
      // is not.
      G.test("re-announcing the address already on file is a no-op", () =>
        G.givenEvents(announced)->G.whenCmd(B.announce(B.addressA))->G.thenNoEvent
      )

      G.test("a changed address is recorded", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.announce(B.addressB))
        ->G.thenEvent(B.announced(B.addressB))
      )

      // A person is at the other end of this one, so they are told rather than
      // having a fact recorded about them.
      G.test("managing preferences for an unannounced recipient is refused", () =>
        G.givenEvents(B.Consumed.created)
        ->G.whenCmd(B.subscribe(B.optional, B.announcedChannel))
        ->G.thenError(B.recipientUnknown)
      )

      G.test("opting in to a kind that is off by default is recorded", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.subscribe(B.optional, B.announcedChannel))
        ->G.thenEvent(B.subscribed(B.optional, B.announcedChannel))
      )

      // Already on by the host's posture. Recording a subscription would say the
      // recipient chose something they did not, and a later posture change would
      // then not reach them.
      G.test("subscribing to a kind already on by posture is a no-op", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.subscribe(B.transactional, B.announcedChannel))
        ->G.thenNoEvent
      )

      G.test("opting out of a kind that is on is recorded", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.unsubscribe(B.transactional, B.announcedChannel))
        ->G.thenEvent(B.unsubscribed(B.transactional, B.announcedChannel))
      )

      G.test("opting out of a kind already off is a no-op", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.unsubscribe(B.optional, B.announcedChannel))
        ->G.thenNoEvent
      )

      // The posture doing its job: somebody who has never seen a settings screen
      // still gets what they asked for by acting.
      G.test("a transactional request goes out with no explicit subscription", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.request(B.transactional, "ref-1"))
        ->G.thenEvent(requested(B.transactional, "ref-1", B.announcedChannel, B.addressA))
      )

      G.test("the address on the request is the one currently on file", () =>
        G.givenEvents(Array.concat(announced, [B.Consumed.announced(B.addressB)]))
        ->G.whenCmd(B.request(B.transactional, "ref-1"))
        ->G.thenEvent(requested(B.transactional, "ref-1", B.announcedChannel, B.addressB))
      )

      G.test("an optional request is suppressed with no explicit subscription", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.request(B.optional, "ref-2"))
        ->G.thenEvent(B.suppressed(B.optional, "ref-2"))
      )

      G.test("a recipient who opted out is suppressed", () =>
        G.givenEvents(
          Array.concat(announced, [B.Consumed.unsubscribed(B.transactional, B.announcedChannel)]),
        )
        ->G.whenCmd(B.request(B.transactional, "ref-3"))
        ->G.thenEvent(B.suppressed(B.transactional, "ref-3"))
      )

      // The case the directory exists for.
      G.test("a request for a recipient nobody announced is undeliverable", () =>
        G.givenEvents(created)
        ->G.whenCmd(B.request(B.transactional, "ref-4"))
        ->G.thenEvent(B.undeliverable(B.transactional, "ref-4"))
      )

      // ── The kept list ───────────────────────────────────────────────────────

      G.test("a kind enabled on the inbox is kept, with no address", () =>
        G.givenEvents(Array.concat(announced, [B.Consumed.subscribed(B.optional, Inbox)]))
        ->G.whenCmd(B.request(B.optional, "ref-11"))
        ->G.thenEvent(requested(B.optional, "ref-11", Inbox, ""))
      )

      G.test("a kind disabled on the inbox is suppressed", () =>
        G.givenEvents(announced)
        ->G.whenCmd(B.request(B.optional, "ref-12"))
        ->G.thenEvent(B.suppressed(B.optional, "ref-12"))
      )

      G.test("a kind on the inbox and an address is both sent and kept", () =>
        G.givenEvents(Array.concat(announced, [B.Consumed.subscribed(B.transactional, Inbox)]))
        ->G.whenCmd(B.request(B.transactional, "ref-13"))
        ->G.thenEvents([
          requested(B.transactional, "ref-13", B.announcedChannel, B.addressA),
          requested(B.transactional, "ref-13", Inbox, ""),
        ])
      )

      // The inbox is the app itself, so not having an address is no obstacle to
      // choosing it or to being told something there.
      G.test("the inbox can be chosen by a recipient nobody announced", () =>
        G.givenEvents(created)
        ->G.whenCmd(B.subscribe(B.optional, Inbox))
        ->G.thenEvent(B.subscribed(B.optional, Inbox))
      )

      G.test("a recipient nobody announced is still reached on the inbox", () =>
        G.givenEvents(Array.concat(created, [B.Consumed.subscribed(B.transactional, Inbox)]))
        ->G.whenCmd(B.request(B.transactional, "ref-14"))
        ->G.thenEvent(requested(B.transactional, "ref-14", Inbox, ""))
      )

      G.test("marking a notice read is recorded", () =>
        G.givenEvents(announced)->G.whenCmd(B.markRead("ref-11"))->G.thenEvent(B.read("ref-11"))
      )

      // ── Several devices ─────────────────────────────────────────────────────

      switch B.devices {
      | None => ()
      | Some(d) =>
        let one = Array.concat(announced, [d.consumedAnnounced(d.tokenA)])
        let two = Array.concat(one, [d.consumedAnnounced(d.tokenB)])
        // Push alone, so each assertion below is about the devices.
        let wanted = history =>
          Array.concat(
            history,
            [
              B.Consumed.subscribed(B.transactional, Push),
              B.Consumed.unsubscribed(B.transactional, B.announcedChannel),
            ],
          )
        let push = (reference, token, position) =>
          B.requested(
            B.transactional,
            reference,
            Push,
            d.addressOf(token),
            ~deliveryRef=R.deliveryRef(~reference, ~channel=Push, ~position),
          )

        G.test("a second device is added beside the first", () =>
          G.givenEvents(one)
          ->G.whenCmd(d.announce(d.tokenB))
          ->G.thenEvent(d.announced(d.tokenB, ~left=2))
        )

        G.test("announcing a device already on file is a no-op", () =>
          G.givenEvents(two)->G.whenCmd(d.announce(d.tokenA))->G.thenNoEvent
        )

        G.test("a request goes to every device, each message under its own key", () =>
          G.givenEvents(wanted(two))
          ->G.whenCmd(B.request(B.transactional, "ref-20"))
          ->G.thenEvents([push("ref-20", d.tokenA, 1), push("ref-20", d.tokenB, 2)])
        )

        G.test("a device that is withdrawn is taken off", () =>
          G.givenEvents(two)
          ->G.whenCmd(d.withdraw(d.tokenA))
          ->G.thenEvent(d.withdrawn(d.tokenA, ~left=1))
        )

        G.test("withdrawing a device nobody announced is a no-op", () =>
          G.givenEvents(one)->G.whenCmd(d.withdraw(d.tokenB))->G.thenNoEvent
        )

        G.test("a device its service refuses is taken off", () =>
          G.givenEvents(two)
          ->G.whenCmd(d.reportRefused("ref-21", "ref-21:Push:1", d.tokenA))
          ->G.thenEvents([d.deliveryFailed("ref-21", "ref-21:Push:1"), d.failed(d.tokenA, ~left=1)])
        )

        // Two messages were on their way when the device went.
        G.test("a second refusal of the same device records the delivery alone", () =>
          G.givenEvents(Array.concat(two, [d.consumedFailed(d.tokenA)]))
          ->G.whenCmd(d.reportRefused("ref-22", "ref-22:Push:1", d.tokenA))
          ->G.thenEvent(d.deliveryFailed("ref-22", "ref-22:Push:1"))
        )

        G.test("the device that is left still gets the next request", () =>
          G.givenEvents(wanted(Array.concat(two, [d.consumedFailed(d.tokenA)])))
          ->G.whenCmd(B.request(B.transactional, "ref-23"))
          ->G.thenEvent(push("ref-23", d.tokenB, 1))
        )

        G.test("push with no device left is undeliverable", () =>
          G.givenEvents(wanted(Array.concat(one, [d.consumedFailed(d.tokenA)])))
          ->G.whenCmd(B.request(B.transactional, "ref-24"))
          ->G.thenEvent(B.undeliverable(B.transactional, "ref-24"))
        )
      }

      // ── The wait ────────────────────────────────────────────────────────────

      switch B.waiting {
      | None => ()
      | Some(w) =>
        let subject = w.subject
        let waiting = Array.concat(announced, [w.consumedHeld(B.transactional, "ref-30", ~subject)])
        let hold = (~category=B.transactional, ~subject=subject, reference) =>
          w.hold(category, reference, ~subject, ~seconds=600)

        G.test("a request that waits sends nothing yet", () =>
          G.givenEvents(announced)
          ->G.whenCmd(hold("ref-30"))
          ->G.thenEvent(w.held(B.transactional, "ref-30", ~subject, ~seconds=600))
        )

        G.test("a second one about the same subject joins it, whatever its kind", () =>
          G.givenEvents(
            Array.concat(waiting, [B.Consumed.subscribed(B.optional, B.announcedChannel)]),
          )
          ->G.whenCmd(hold("ref-31", ~category=B.optional))
          ->G.thenEvent(w.joined(B.optional, "ref-31", ~joinedTo="ref-30"))
        )

        G.test("one about another subject waits on its own", () =>
          G.givenEvents(waiting)
          ->G.whenCmd(hold("ref-32", ~subject=w.otherSubject))
          ->G.thenEvent(w.held(B.transactional, "ref-32", ~subject=w.otherSubject, ~seconds=600))
        )

        G.test("asking again for the one that waits is a no-op", () =>
          G.givenEvents(waiting)->G.whenCmd(hold("ref-30"))->G.thenNoEvent
        )

        // Holding it back would make something that is meant to go at once late.
        G.test("a request that does not wait goes out beside one that does", () =>
          G.givenEvents(waiting)
          ->G.whenCmd(B.request(B.transactional, "ref-33"))
          ->G.thenEvent(requested(B.transactional, "ref-33", B.announcedChannel, B.addressA))
        )

        G.test("a kind the recipient does not want is suppressed, not held", () =>
          G.givenEvents(announced)
          ->G.whenCmd(hold("ref-34", ~category=B.optional))
          ->G.thenEvent(B.suppressed(B.optional, "ref-34"))
        )

        G.test("nobody reachable is undeliverable at once, not after the wait", () =>
          G.givenEvents(created)
          ->G.whenCmd(hold("ref-35"))
          ->G.thenEvent(B.undeliverable(B.transactional, "ref-35"))
        )

        G.test("a subject seen while it waits drops it", () =>
          G.givenEvents(waiting)->G.whenCmd(w.seen(subject))->G.thenEvent(w.dropped("ref-30"))
        )

        G.test("seeing another subject leaves it waiting", () =>
          G.givenEvents(waiting)->G.whenCmd(w.seen(w.otherSubject))->G.thenNoEvent
        )

        G.test("one that comes due is sent", () =>
          G.givenEvents(waiting)
          ->G.whenCmd(w.due("ref-30"))
          ->G.thenEvents([
            w.cameDue("ref-30"),
            requested(B.transactional, "ref-30", B.announcedChannel, B.addressA),
          ])
        )

        G.test("one that comes due goes to the address on file by then", () =>
          G.givenEvents(Array.concat(waiting, [B.Consumed.announced(B.addressB)]))
          ->G.whenCmd(w.due("ref-30"))
          ->G.thenEvents([
            w.cameDue("ref-30"),
            requested(B.transactional, "ref-30", B.announcedChannel, B.addressB),
          ])
        )

        G.test("one declined while it waited is suppressed when it comes due", () =>
          G.givenEvents(
            Array.concat(waiting, [B.Consumed.unsubscribed(B.transactional, B.announcedChannel)]),
          )
          ->G.whenCmd(w.due("ref-30"))
          ->G.thenEvents([w.cameDue("ref-30"), B.suppressed(B.transactional, "ref-30")])
        )

        G.test("one that was dropped is not sent when its time comes", () =>
          G.givenEvents(Array.concat(waiting, [w.consumedDropped("ref-30")]))
          ->G.whenCmd(w.due("ref-30"))
          ->G.thenNoEvent
        )

        G.test("one that was sent is not sent twice", () =>
          G.givenEvents(Array.concat(waiting, [w.consumedCameDue("ref-30")]))
          ->G.whenCmd(w.due("ref-30"))
          ->G.thenNoEvent
        )

        G.test("the next one after a dropped one waits anew", () =>
          G.givenEvents(Array.concat(waiting, [w.consumedDropped("ref-30")]))
          ->G.whenCmd(hold("ref-36"))
          ->G.thenEvent(w.held(B.transactional, "ref-36", ~subject, ~seconds=600))
        )
      }

      // ── The handover ────────────────────────────────────────────────────────
      //
      // A second producer takes over one source and the compiled table yields on
      // that source alone. The first of these is the one that matters most: it is
      // the assertion that a host with nobody claiming anything behaves exactly as
      // it did before any of this existed.

      G.test("with nothing claimed, a default request is decided as usual", () =>
        G.givenEvents(announced)
        ->G.whenCmd(
          B.requestFrom(B.transactional, "ref-6", ~source=B.defaultSource, ~origin=Default),
        )
        ->G.thenEvent(requested(B.transactional, "ref-6", B.announcedChannel, B.addressA))
      )

      G.test("a default request for a claimed source is deferred", () =>
        G.givenEvents(
          Array.concat(announced, [B.Consumed.claimed("other:Source", "second-producer")]),
        )
        ->G.whenCmd(
          B.requestFrom(B.transactional, "ref-7", ~source="other:Source", ~origin=Default),
        )
        ->G.thenEvent(B.deferred("ref-7", "other:Source"))
      )

      // The claim is per source, not per recipient or per deployment: the table
      // keeps firing everywhere it was not taken over. Without this, a single
      // claim would silence the whole competency.
      G.test("a claim on one source leaves every other source alone", () =>
        G.givenEvents(
          Array.concat(announced, [B.Consumed.claimed("other:Source", "second-producer")]),
        )
        ->G.whenCmd(
          B.requestFrom(B.transactional, "ref-8", ~source=B.defaultSource, ~origin=Default),
        )
        ->G.thenEvent(requested(B.transactional, "ref-8", B.announcedChannel, B.addressA))
      )

      // The producer that owns the source is the one that must get through, or
      // the handover would silence the entry rather than move it.
      G.test("a configured request for a claimed source goes through", () =>
        G.givenEvents(
          Array.concat(announced, [B.Consumed.claimed("other:Source", "second-producer")]),
        )
        ->G.whenCmd(
          B.requestFrom(B.transactional, "ref-9", ~source="other:Source", ~origin=Configured),
        )
        ->G.thenEvent(requestedConfigured(B.transactional, "ref-9", B.announcedChannel, B.addressA))
      )

      G.test("a released source stops deferring", () =>
        G.givenEvents(
          Array.concat(
            announced,
            [
              B.Consumed.claimed("other:Source", "second-producer"),
              B.Consumed.released("other:Source"),
            ],
          ),
        )
        ->G.whenCmd(
          B.requestFrom(B.transactional, "ref-10", ~source="other:Source", ~origin=Default),
        )
        ->G.thenEvent(requested(B.transactional, "ref-10", B.announcedChannel, B.addressA))
      )

      // Wanted, and unreachable — the distinction the whole `Undeliverable` arm
      // exists for. Skipped by a host that announces an address for every channel
      // it offers, because there is then no way to be in this state.
      switch B.unreachableChannel {
      | None => ()
      | Some(channel) =>
        G.test("a channel with no address on file is undeliverable, not suppressed", () =>
          G.givenEvents(
            Array.concat(
              announced,
              [
                B.Consumed.subscribed(B.transactional, channel),
                B.Consumed.unsubscribed(B.transactional, B.announcedChannel),
              ],
            ),
          )
          ->G.whenCmd(B.request(B.transactional, "ref-5"))
          ->G.thenEvent(B.undeliverable(B.transactional, "ref-5"))
        )
      }
    })
}
