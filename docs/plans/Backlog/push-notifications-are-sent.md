# Plan: push notifications are sent

> **Status:** Backlog. Decided 2026-12-24: push is built here, after the release, and the
> release does not wait for it. Nothing below is started.
>
> **Questions and short answers:**
>
> 1. *What is missing?* **The part that sends, and the browser's part.** Addresses, preferences,
>    several devices per person and the removal of a dead device are built
>    ([§2](#2-what-is-there-and-what-is-missing)).
> 2. *Which push service first?* **Web Push.** One key pair reaches every browser, and no account
>    with a vendor is needed ([PNQ1](#4-open-questions)).
> 3. *Why not before the release?* **Email and the list kept in the app already tell people.**
>    Push adds speed, and it needs work in the browser as well as on the server.
>
> **Relates to:** [a-push-channel-is-not-one-provider.md](../done/a-push-channel-is-not-one-provider.md),
> which made the address and the capability ready for a first transport;
> [a-notice-waits-reaches-every-device-and-is-kept.md](../done/a-notice-waits-reaches-every-device-and-is-kept.md),
> which brought several devices; the guide
> [platform-capabilities.md](../../../packages/doc/docs-app/platform-capabilities.md#messaging-channels).
>
> **Ids:** `PNS` for the steps in [§3](#3-steps), `PNQ` for the questions in
> [§4](#4-open-questions).

---

## 1. In plain words

A push notification appears on a phone or a computer while the app is closed. The browser gives
the app an address for that one device. The server sends a sealed message to it, and the
browser's maker delivers it. A small script the browser keeps for the app (a *service worker*)
wakes up and shows the message.

Today a person can choose push and an app can store the device's address, but no platform sends
anything to it. The delivery is recorded as failed, and the device stays on file.

## 2. What is there and what is missing

| Part | State |
|---|---|
| The address of a device, for Apple, Google and Web Push | built: [Messaging.res](../../../reventless/spec/src/semantic/Messaging.res) |
| Several devices per person, added and withdrawn | built: the notification trait's `AnnounceDevice` and `WithdrawDevice` |
| One message per device, and a device refused for good taken off | built, and untested against a real push service |
| Push as a choice per kind of notice | built |
| Sending to a push service, on AWS and locally | **missing**: both transports answer `UnsupportedChannel` |
| Keys for sending, made and kept by a deployment | **missing** |
| The browser's part: asking for permission, the service worker, handing the address to the app | **missing** |

## 3. Steps

| Step | What | Done when |
|---|---|---|
| **PNS1** | A Web Push backend beside the email one: seals the message, signs the request, posts it. It answers `Refused` only when the service says the device is gone, `Unavailable` when a retry can help | its tests pass against a stand-in push service that accepts, refuses for good and is unreachable |
| **PNS2** | The key pair as deployment configuration: the private key kept secret, the public one readable by the browser. A platform with none offers no push | a platform publishes `Push` in `provider.channels` exactly when it holds keys |
| **PNS3** | The local platform records a push message the way it records an email, and sends for real only when asked to | a push message shows in the local message log |
| **PNS4** | What the browser needs, written as a contract: where the public key is read, what the service worker is sent, and which command takes the address | the guide describes it, and the online shop sends one push to a real browser |

[PNS1](#3-steps) to [PNS3](#3-steps) need no browser. Push is of use to a person only with
[PNS4](#3-steps).

## 4. Open questions

| Id | Question | Recommendation |
|---|---|---|
| **PNQ1** | Which service first: Web Push, Google's or Apple's? | **Web Push.** It serves an app in the browser on every system with one key pair. The other two are for apps from a store and can follow, each as a transport of its own |
| **PNQ2** | What does a push message say? It appears on a locked screen | **The subject and a link, not the body.** A person opens the app to read the rest, and a rule that wants more can say so later |
| **PNQ3** | What does a message too long for the service answer? `Refused` takes the device off file, which would be wrong here | **Shorten it before sending**, so that the case does not arise |

## 5. Limits to state in the guide

- On an iPhone or iPad, web push reaches only an app that was added to the home screen.
- A person must allow notifications in the browser, for each device.
- A push service does not promise that a message was seen, or when it arrives.
