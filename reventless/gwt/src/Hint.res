// Maps each `Outcome.mismatch` variant to a fix-locus hint.
//
// Single source of truth for the `(kind, locus, branch, message)` mapping
// referenced by the human formatter, the JSON envelope, and the AI loop.
// See `docs/analysis/given-when-then-specifications.md` §3.2 (locus table)
// and §3.3 (JSON `hint` field).
//
// `locus` is a dotted pointer like "CategoryDecision.decide" filled in by
// the DSL at `then*` call time when the slice module name is in scope, else a
// generic pointer. A `StateMismatch` names its fold, so a view's points at
// `project` rather than `evolve`. A mismatch a flow found carries its step, and
// the locus names the part that step ran.

type t = {
  locus: string,
  branch: option<string>,
  message: string,
  step?: Outcome.step,
}

// The constructor name of an encoded variant, if any: a payload-less variant is
// a bare string; a variant with a payload is an object carrying "TAG".
let variantTag = (j: JSON.t): option<string> =>
  switch j {
  | String(s) => Some(s)
  | Object(dict) =>
    switch dict->Dict.get("TAG") {
    | Some(String(s)) => Some(s)
    | _ => None
    }
  | _ => None
  }

// Generic fallback mapping, parameterised by the slice module name when the
// caller can supply one. Branch specificity lives in the DSLs (they can pass
// a richer hint through `withLocus` below).
let rec forMismatch = (~slice="<slice>", m: Outcome.mismatch): t =>
  switch Outcome.stepOf(m) {
  | Some(step) => {
      ...forMismatchAt(~slice=step.part->Option.mapOr(slice, p => p.name), m),
      step,
    }
  | None => forMismatchAt(~slice, m)
  }
and forMismatchAt = (~slice, m: Outcome.mismatch): t =>
  switch m {
  | EventsMismatch(_) => {
      locus: `${slice}.decide`,
      branch: None,
      message: "decide() returned different events than expected. Check the event payload and count.",
    }
  | ErrorMismatch({actual: None}) => {
      locus: `${slice}.decide`,
      branch: None,
      message: "decide() returned Ok([...]) but the test expected Error.",
    }
  | ErrorMismatch({expected, actual: Some(actual)}) => {
      // Same constructor, different payload is the common case (e.g. a wrong
      // field value) — don't mislabel it as a different variant.
      let message = switch (variantTag(expected), variantTag(actual)) {
      | (Some(e), Some(a)) if e == a =>
        `decide() returned Error(${e}) as expected, but with a different payload.`
      | _ => "decide() returned a different Error variant than expected."
      }
      {
        locus: `${slice}.decide`,
        branch: None,
        message,
      }
    }
  | StateMismatch({fold: Project}) => {
      locus: `${slice}.project`,
      branch: None,
      message: "project() filed a different row than expected. Check the arm for the event and the key it sets.",
    }
  | StateMismatch(_) => {
      locus: `${slice}.evolve`,
      branch: None,
      message: "evolve() produced a different state than expected. Check the fold and missing event branches.",
    }
  | NoEventExpected(_) => {
      locus: `${slice}.decide`,
      branch: None,
      message: "decide() emitted events but the test expected none — possible idempotency miss.",
    }
  | TodoMismatch(_) => {
      locus: `${slice}.collect / ${slice}.resolve`,
      branch: None,
      message: "The automation slice's TODO projection diverged from the expected set.",
    }
  | AppendConditionMismatch(_) => {
      locus: `${slice}.commandSchema`,
      branch: None,
      message: "DCB optimistic-concurrency condition drift — likely a missing `@s.matches(DcbTag.string)` annotation on a command field, or the expected condition documented in the test disagrees with what the runtime would build.",
    }
  | TranslateError(_) => {
      locus: `${slice}.translate`,
      branch: None,
      message: "The translation slice returned a different result than expected.",
    }
  | QueryRowsMismatch(_) => {
      locus: `${slice}.config`,
      branch: None,
      message: "The read-model query returned wrong rows — likely a missing index, sub-id, or resolver.",
    }
  | PublishedActionsMismatch(_) => {
      locus: `${slice}.mapOutgoingEvent / ${slice}.mapIncomingEvent`,
      branch: None,
      message: "The ExtensionPoint mapping / Extension delegate published a different set of events or commands than expected. Check the variant match arms and the one-to-many fan-out.",
    }
  | ScopeDegraded({dropped}) => {
      locus: `${slice} (DCB boundary)`,
      branch: None,
      message: `A slice in this boundary has no derivable partition key, so the derived DCB scope was discarded for all of them and the cross-partition reads of [${dropped->Array.join(
          ", ",
        )}] were lost. A slice referencing another entity by one of these keys now decides against an empty history and rejects valid commands. Fix the named slice — usually a consumed arm declaring the id the slice is already partitioned by.`,
    }
  | PartitionUnresolved(_) => {
      locus: `${slice} (DCB boundary)`,
      branch: None,
      message: "A slice in this boundary has no derivable partition key, or a @partitionTag names a key inference contradicts. Deploy and boot refuse the boundary. Follow the named reason: usually a consumed arm declaring the slice's own id, or an annotation to add or move.",
    }
  | EventShapesDisagree(_) => {
      locus: `${slice} (event shapes)`,
      branch: None,
      message: "What this plugin reads of an event does not fit what is produced or stored of it. Start refuses a reader that needs what no producer writes; the shape check refuses a stored shape the code no longer reads. Follow the named finding: make a field optional, add an upcast, pin a stored name, or refresh event-shapes.json with check-event-shapes --update.",
    }
  | Throw({error}) => {
      locus: `${slice}`,
      branch: None,
      message: `The slice threw an exception: ${error}`,
    }
  }

let stepJson = ({number, total, verb, ?part}: Outcome.step): JSON.t => {
  let obj = Dict.make()
  obj->Dict.set("number", JSON.Encode.int(number))
  obj->Dict.set("total", JSON.Encode.int(total))
  obj->Dict.set("verb", JSON.Encode.string(verb))
  part->Option.forEach(({kind, name}) =>
    obj->Dict.set(
      "part",
      JSON.Encode.object(
        Dict.fromArray([
          ("kind", JSON.Encode.string((kind :> string))),
          ("name", JSON.Encode.string(name)),
        ]),
      ),
    )
  )
  JSON.Encode.object(obj)
}

// Convert to the JSON shape documented in §3.3, with the flow's step when a
// flow found the mismatch.
let toJson = (h: t): JSON.t => {
  let obj = Dict.make()
  obj->Dict.set("locus", JSON.Encode.string(h.locus))
  obj->Dict.set("branch", h.branch->Option.mapOr(JSON.Encode.null, JSON.Encode.string))
  obj->Dict.set("message", JSON.Encode.string(h.message))
  h.step->Option.forEach(step => obj->Dict.set("step", stepJson(step)))
  JSON.Encode.object(obj)
}

let format = (h: t) => {
  let hint = switch h.branch {
  | None => `hint: ${h.message}\n      Look at ${h.locus}.`
  | Some(b) => `hint: ${h.message}\n      Look at ${h.locus}'s branch ${b}.`
  }
  switch h.step {
  | Some(step) => `At ${Outcome.describeStep(step)}.\n${hint}`
  | None => hint
  }
}
