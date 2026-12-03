// What a deployment on a public address must have before a role may be signed up
// for: the door and its guards are deployed together, never one at a time. A
// starting state of closed does not relax this, because a demo opens the role on
// that same public address.
//
// Pure, so the refusal is tested without a deploy.

type guard =
  /** Addresses are kept as fingerprints, and the limit counts sources under one. */
  | FingerprintKey
  /** A check that a person, not a script, is signing up. */
  | PersonCheck
  /** A mail sender that keeps bounces off its list and stops at a daily cap. */
  | BoundedSender
  /** An alarm on what mail, accounts and requests cost. */
  | BillAlarm

/** What this deployment has. */
type has = {
  fingerprintKey: bool,
  personCheck: bool,
  boundedSender: bool,
  billAlarm: bool,
}

let describe = (guard: guard): string =>
  switch guard {
  | FingerprintKey => "a fingerprint key: set the secret platform:fingerprintKey on the platform stack (32 characters or more, and never changed afterwards)"
  | PersonCheck => "a check that a person is signing up: set platform:personCheckSiteKey and the secret platform:personCheckSecret on the platform stack, from a Cloudflare Turnstile widget"
  | BoundedSender => "a mail sender that keeps bounced addresses off its list: a messaging sender on the platform, which then makes its configuration set; deploy the platform stack again first"
  | BillAlarm => "an alarm on the bill: set platform:operatorAddress on the platform stack, the address its alarms and budget write to"
  }

let missing = (has: has): array<guard> =>
  [
    (has.fingerprintKey, FingerprintKey),
    (has.personCheck, PersonCheck),
    (has.boundedSender, BoundedSender),
    (has.billAlarm, BillAlarm),
  ]->Array.filterMap(((present, guard)) => present ? None : Some(guard))

/** The roles a plugin's structure declares self-service. */
let selfServiceRoles = (structure: Reventless.Plugin.pluginStructure): array<string> =>
  switch structure.admission->Option.map(Reventless.Admission.fromDefs) {
  | Some(Ok(table)) => table->Reventless.Admission.selfService->Array.map(r => (r :> string))
  | Some(Error(_)) | None => []
  }

/** The roles a plugin's structure declares by invitation. */
let invitedRoles = (structure: Reventless.Plugin.pluginStructure): array<string> =>
  switch structure.admission->Option.map(Reventless.Admission.fromDefs) {
  | Some(Ok(table)) =>
    table->Array.filterMap(({role, strategy}) =>
      switch strategy {
      | Invitation(_) => Some((role :> string))
      | SelfService | Provisioned => None
      }
    )
  | Some(Error(_)) | None => []
  }

/** What an invitation needs where no visitor signs up: the mail goes out, so the
    sender is bounded, and the address is kept as a fingerprint. No stranger
    starts a registration, so neither the person check nor the bill alarm a
    visitors' door needs is asked for. */
let invitationGuards = [FingerprintKey, BoundedSender]

/** Why the plugin is not deployed, if it declares a role by invitation and none
    self-service on a deployment that lacks what an invitation needs. A plugin
    with a self-service role is asked the visitors' guards instead, which include
    these. */
let invitationRefusal = (~plugin: string, ~roles: array<string>, has: has): option<string> =>
  switch (roles, missing(has)->Array.filter(g => invitationGuards->Array.includes(g))) {
  | ([], _) | (_, []) => None
  | (roles, guards) =>
    Some(
      `${plugin}: ${roles->Array.join(
          ", ",
        )} can be invited, and this deployment lacks what an invitation needs:\n` ++
      guards
      ->Array.map(g => `  - ${describe(g)}`)
      ->Array.join(
        "\n",
      ) ++ `\nUntil then, declare the role Provisioned, or host this plugin on the local platform.`,
    )
  }

/** Why the plugin is not deployed, if it declares a self-service role on a
    deployment that lacks a guard: every missing one is named. */
let refusal = (~plugin: string, ~roles: array<string>, has: has): option<string> =>
  switch (roles, missing(has)) {
  | ([], _) | (_, []) => None
  | (roles, guards) =>
    Some(
      `${plugin}: ${roles->Array.join(
          ", ",
        )} can be signed up for by visitors, and this deployment lacks what a public address needs for that:\n` ++
      guards
      ->Array.map(g => `  - ${describe(g)}`)
      ->Array.join(
        "\n",
      ) ++ `\nThe door for visitors and its guards are deployed together. Until then, declare the role Provisioned or Invitation, or host this plugin on the local platform.`,
    )
  }
