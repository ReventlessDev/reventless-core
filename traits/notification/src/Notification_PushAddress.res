/**
A push address as the one string the directory stores.

`Reventless.Messaging.pushAddress` differs per service, and the directory holds a
flat address per contact. The string names its service first, so it can be sent to:
`apns:<token>`, `fcm:<token>`, `webpush:<subscription as JSON>`.
*/
type service =
  | Apns
  | Fcm
  | WebPush

/** An address from the plain fields a client has. `address` is the token, or the
    subscription's endpoint; the two keys are Web Push's and required there. */
let make = (~service, ~address, ~p256dh=?, ~auth=?): result<
  Reventless.Messaging.pushAddress,
  string,
> =>
  switch (service, address, p256dh, auth) {
  | (_, "", _, _) => Error("a push address is empty")
  | (Apns, deviceToken, _, _) => Ok(Apns({deviceToken: deviceToken}))
  | (Fcm, registrationToken, _, _) => Ok(Fcm({registrationToken: registrationToken}))
  | (WebPush, endpoint, Some(p256dh), Some(auth)) if p256dh != "" && auth != "" =>
    // The platform posts to it, and every push service's endpoint is https.
    endpoint->String.startsWith("https://")
      ? Ok(WebPush({endpoint, p256dh, auth}))
      : Error("a Web Push endpoint is an https address")
  | (WebPush, _, _, _) => Error("a Web Push address needs its two keys")
  }

let toString = (address: Reventless.Messaging.pushAddress) =>
  switch address {
  | Apns({deviceToken}) => `apns:${deviceToken}`
  | Fcm({registrationToken}) => `fcm:${registrationToken}`
  | WebPush({endpoint, p256dh, auth}) =>
    let fields = Dict.fromArray([
      ("endpoint", JSON.Encode.string(endpoint)),
      ("p256dh", JSON.Encode.string(p256dh)),
      ("auth", JSON.Encode.string(auth)),
    ])
    `webpush:${fields->JSON.Encode.object->JSON.stringify}`
  }

let after = (stored, prefix) =>
  stored->String.startsWith(prefix)
    ? Some(stored->String.slice(~start=prefix->String.length))
    : None

let fromString = (stored: string): result<Reventless.Messaging.pushAddress, string> =>
  switch (stored->after("apns:"), stored->after("fcm:"), stored->after("webpush:")) {
  | (Some(token), _, _) => make(~service=Apns, ~address=token)
  | (_, Some(token), _) => make(~service=Fcm, ~address=token)
  | (_, _, Some(json)) =>
    switch JSON.parseOrThrow(json) {
    | Object(dict{
        "endpoint": JSON.String(address),
        "p256dh": JSON.String(p256dh),
        "auth": JSON.String(auth),
      }) =>
      make(~service=WebPush, ~address, ~p256dh, ~auth)
    | _ => Error("a stored Web Push address is missing a part")
    | exception JsExn(_) => Error("a stored Web Push address is not JSON")
    }
  | _ => Error("a stored push address names no service")
  }

/** What names the install: a subscription's endpoint, without its keys. */
let installOf = (stored: string) =>
  switch fromString(stored) {
  | Ok(WebPush({endpoint})) => `webpush:${endpoint}`
  | Ok(_) | Error(_) => stored
  }

/** Whether a stored address is the install a client names by these two fields. */
let names = (stored: string, ~service, ~address) =>
  installOf(stored) ==
    switch service {
    | Apns => `apns:${address}`
    | Fcm => `fcm:${address}`
    | WebPush => `webpush:${address}`
    }
