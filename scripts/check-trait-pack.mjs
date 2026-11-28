#!/usr/bin/env node
// Prove each trait package's boundary is real: pack it, install the tarball —
// not the workspace link — beside a copy of its specimen host, and build the
// host against it. Workspace resolution hides exactly the defects this catches:
// a `files` allowlist that omits what the consumer compiles, a tarball that
// needs `lib/`, a `.cmi` skew. A scaffold-shaped trait has no linked code to
// fail at link time, so this is the only check that says the package installs.
//
// A library of slices (registration) has no graft: its check is that the
// generator composes the host from the installed package and the host's
// scenarios pass against it.
//
// Usage: node scripts/check-trait-pack.mjs [dir...]   (exit 1 on failure)

import { execFileSync } from "node:child_process"
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, symlinkSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join, resolve } from "node:path"
import { fileURLToPath } from "node:url"

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..")

// trait dir → the host that binds it, and — for a trait that ships a scaffold —
// the graft to emit into a scratch copy of that host.
//
// `graft` turns the check from "the package installs" into the stronger claim
// the emitter exists to support: that what it writes COMPILES and SATISFIES THE
// TRAIT'S OWN RULES, with no host policy written at all. A graft with no extra
// refusal is a complete graft, so a policy-free emit is a legitimate one — which
// is what makes it checkable without modeling anyone's policy.
//
// Deliberately not a diff against the committed specimen host: reproducing that
// would mean the emitter knowing about `Product`'s shelf and `Category`'s
// boolean, and modeling host policy is exactly what makes scaffolders rot.
//
// `graft.remove` is the aggregate-host variant of the same claim. An aggregate
// graft cannot land on a fresh entity — its conformance binding names the host's
// own `Spec` and `Decision`, and those carry the lifecycle policy a trait must
// not write. So instead of emitting beside the specimen, the check DELETES the
// files the trait owns and emits them back. Nothing is diffed; the files have to
// build and conform, which is the property that matters. The aggregate and its
// decision — the half the trait only prints patches for — stay untouched, so
// what is proven is exactly the emitted half.
const specimens = {
  "traits/address-geocoding": {
    host: "examples/online-shop-hybrid/ordering",
    graft: {
      args: [
        "--entity", "Customer", "--entityId", "customerId", "--created", "Registered",
        "--createdFields", "@pii email: string", "--createdValues", 'email: Value("alice@x.y")',
        "--externalSystem", "AwsLocation",
      ],
      into: "src/Customer",
      tests: "tests/Customer",
      // Written by the trait, so removed before the emit: `graft-trait` refuses
      // to overwrite, and a skipped write would leave the check proving nothing.
      remove: [
        "src/Customer/OutboundTranslation/GeocodeCustomerAddress.res",
        "src/Customer/OutboundTranslation/GeocodeCustomerAddress_Translation.res",
        "tests/Customer/AddressGeocodingConformance_GWT.res",
      ],
      conformance: "tests/Customer/AddressGeocodingConformance_GWT.res.mjs",
      // The bound component, as its Spec names it — what the certificate is
      // about. The aggregate, not the slice: this trait's binding is over the
      // host's aggregate, and the outbound slice is bound separately as `Slice`.
      certifies: "Customer",
    },
  },
  // Two grafts, because this trait's cardinality changes the *shape* of what it
  // emits rather than a rule inside it: the bounded one declares no primary
  // command, a remove that names no reference and a different conformance suite.
  // One specimen would leave whichever cardinality it did not pick emitting code
  // nothing ever compiled.
  "traits/attachments": {
    host: "examples/online-shop-hybrid/catalog",
    grafts: [
      {
        // A fresh entity, so the emit collides with nothing the host already owns
        // and the conformance suite runs against emitted code alone.
        // Typed by an identity the host declares, where `Badge` below stays a
        // string, so both branches of the id emission compile.
        args: [
          "--entity", "Gadget", "--entityId", "gadgetId", "--entityIdType", "GadgetId",
          "--noun", "Image", "--file", "gadgetImage", "--created", "GadgetAdded",
          "--view", "Gadgets",
        ],
        declare: {
          "src/Gadget/GadgetId.res": 'include Reventless.Id.Make({\n  let key = "gadgetId"\n})\n',
        },
        into: "src/Gadget",
        tests: "tests/Gadget",
        // The suite the emitted binding registers, run against what was emitted.
        conformance: "tests/Gadget/GadgetImagesConformance_GWT.res.mjs",
        certifies: "GadgetImages",
      },
      {
        // Also the only specimen that supplies `transition`, which is a second
        // branch of the emitter and not a second setting: with states given, the
        // graft emits a `lifecycleState` binding and a `commandTransition`
        // switch, and with none it emits both commented out. Both real hosts
        // take the first branch, and it went uncovered long enough to ship a
        // line that does not compile. It points at `Products` because the
        // specimen host has that view and a fresh entity has no lifecycle of its
        // own — what is under test is that the emitted text compiles.
        args: [
          "--entity", "Badge", "--entityId", "badgeId", "--noun", "Image",
          "--file", "badgeImage", "--created", "BadgeAdded", "--view", "Products",
          "--cardinality", "Single",
          "--transition", "Products.Listed", "--lifecycleType", "shelfStatus",
        ],
        into: "src/Badge",
        tests: "tests/Badge",
        conformance: "tests/Badge/BadgeImagesConformance_GWT.res.mjs",
        certifies: "BadgeImages",
      },
    ],
  },
  // The SelfContained shape: the graft is a set of new components rather than
  // arms on something the host already had, so a fresh chapter of a host that
  // has never heard of notifications is the honest emit target. Nothing here
  // exists in the catalog plugin, which is the point — what compiles and conforms
  // afterwards was written by the trait alone.
  //
  // The two relays are printed rather than written, so they are not in this
  // check's blast radius: what a host's events MEAN is the part a trait cannot be
  // told in names, and a check that emitted them would be checking a guess.
  "traits/notification": {
    host: "examples/online-shop-hybrid/catalog",
    graft: {
      args: [
        "--chapter", "Subscriber", "--noun", "Subscriber",
        "--categories", "StockAlert,PriceDrop,Marketing",
        "--transactional", "StockAlert",
        "--contactSource", "Product", "--contactEvents", "ProductAdded",
        "--contactField", "email",
        "--occurrence", "ProductAdded", "--occurrenceId", "productId",
        "--occurrenceRecipient", "subscriberId", "--occurrenceCategory", "StockAlert",
      ],
      into: "src/Subscriber",
      tests: "tests/Subscriber",
      conformance: "tests/Subscriber/NotificationConformance_GWT.res.mjs",
      certifies: "SubscriberPreferences",
    },
  },
  // A library of slices, not a graft: a plugin lists it under `slicesFrom` and
  // nothing is emitted. What the tarball must prove is that the generator finds
  // the slices in the INSTALLED package and composes the plugin it composed from
  // the workspace, and that the host's scenarios pass against it.
  "reventless/registration": {
    host: "examples/online-shop-hybrid/registration",
    slices: { tests: "tests" },
  },
}

// `node scripts/check-trait-pack.mjs [dir...]` checks only the named entries.
const only = process.argv.slice(2)
for (const dir of only) {
  if (!(dir in specimens)) {
    console.error(`check-trait-pack: no specimen for ${dir}`)
    process.exit(2)
  }
}

const run = (cmd, args, cwd) => execFileSync(cmd, args, { cwd, stdio: "inherit" })

// The scratch tree mirrors what a consumer sees: one `node_modules` holding
// every dependency the host and the trait resolve, with the trait itself
// extracted from its tarball rather than linked.
const linkNodeModules = (from, into) => {
  for (const entry of readdirSync(from)) {
    if (entry === ".pnpm" || entry === ".modules.yaml") continue
    const src = join(from, entry)
    const dst = join(into, entry)
    if (entry.startsWith("@")) {
      mkdirSync(dst, { recursive: true })
      for (const scoped of readdirSync(src)) {
        if (!existsSync(join(dst, scoped))) symlinkSync(join(src, scoped), join(dst, scoped))
      }
    } else if (!existsSync(dst)) {
      symlinkSync(src, dst)
    }
  }
}

let failed = false
for (const [traitDir, spec] of Object.entries(specimens)) {
  if (only.length > 0 && !only.includes(traitDir)) continue
  const hostDir = spec.host
  const traitPkg = JSON.parse(readFileSync(join(root, traitDir, "package.json"), "utf8"))
  const scratch = mkdtempSync(join(tmpdir(), "trait-pack-"))
  console.log(`\n[check-trait-pack] ${traitPkg.name} → ${hostDir}  (${scratch})`)
  try {
    run("pnpm", ["pack", "--pack-destination", scratch], join(root, traitDir))
    const tarball = readdirSync(scratch).find((f) => f.endsWith(".tgz"))

    const modules = join(scratch, "node_modules")
    mkdirSync(modules, { recursive: true })
    linkNodeModules(join(root, "node_modules"), modules)
    linkNodeModules(join(root, hostDir, "node_modules"), modules)
    // The trait's own dependencies resolve from the extracted dir upward, so a
    // link the trait needs but the host does not must be present too.
    if (existsSync(join(root, traitDir, "node_modules"))) linkNodeModules(join(root, traitDir, "node_modules"), modules)

    // The host's workspace link to the trait is replaced by the tarball's contents.
    const installed = join(modules, ...traitPkg.name.split("/"))
    rmSync(installed, { recursive: true, force: true })
    mkdirSync(installed, { recursive: true })
    run("tar", ["-xzf", join(scratch, tarball), "--strip-components=1", "-C", installed])

    const host = join(scratch, "host")
    cpSync(join(root, hostDir), host, {
      recursive: true,
      filter: (p) => !p.includes("/node_modules") && !p.includes("/lib/"),
    })
    // The host needs `node_modules` at its OWN root, not merely above it: pnpm
    // builds a script's PATH from `<cwd>/node_modules/.bin` alone and does not
    // walk up, so a `generate-plugin` one directory higher is invisible to
    // `pnpm run generate`. Node and rescript resolve either way; pnpm does not.
    symlinkSync(modules, join(host, "node_modules"))
    // Declare the dependency, the way `pnpm add` would. A host that already
    // binds the trait has both lines; a host meeting it for the first time has
    // neither, and adding them here is what makes that case checkable at all —
    // otherwise a trait can only ever be proven against a host already wired for
    // it, which is the reverse of what install is supposed to demonstrate.
    for (const [file, add] of [
      ["rescript.json", (j) => { if (!j.dependencies.includes(traitPkg.name)) j.dependencies.push(traitPkg.name) }],
      ["package.json", (j) => { j.dependencies[traitPkg.name] ??= "workspace:*" }],
    ]) {
      const path = join(host, file)
      const json = JSON.parse(readFileSync(path, "utf8"))
      add(json)
      writeFileSync(path, JSON.stringify(json, null, 2) + "\n")
    }
    // No `lib/` is shipped: the consumer compiles the trait from its sources.
    if (existsSync(join(installed, "lib"))) throw new Error("tarball ships lib/")
    run("pnpm", ["exec", "rescript", "build"], host)
    console.log(`[check-trait-pack] ok: ${traitPkg.name} builds from its tarball`)

    if (spec.slices) {
      // A file only a deployment reads (a mail catalogue under `i18n/`) fails no
      // build and no scenario when the `files` list drops it, so every file the
      // package keeps in git must have reached the tarball.
      const tracked = execFileSync("git", ["ls-files"], { cwd: join(root, traitDir), encoding: "utf8" })
        .split("\n")
        .filter((p) => p !== "" && p !== "CHANGELOG.md")
      const missing = tracked.filter((p) => !existsSync(join(installed, p)))
      if (missing.length > 0) throw new Error(`the tarball lacks tracked files: ${missing.join(", ")}`)

      // The generator reads the package's `src/` from `node_modules`, so a slice
      // the tarball dropped is a slice missing from the composition root.
      const pluginRes = join(host, "src", "Plugin.res")
      const before = readFileSync(pluginRes, "utf8")
      run("pnpm", ["run", "generate"], host)
      if (readFileSync(pluginRes, "utf8") !== before) {
        throw new Error("Plugin.res generated from the tarball differs from the committed one")
      }
      run("pnpm", ["exec", "rescript", "build"], host)
      console.log(`[check-trait-pack] ok: ${traitPkg.name}'s slices compose from its tarball`)
      run("node", ["--experimental-vm-modules", join(root, "node_modules", "jest", "bin", "jest.js"),
        "--rootDir", host, "--roots", join(host, spec.slices.tests),
        "--testMatch", "**/*_GWT.res.mjs", "--testPathIgnorePatterns", "/lib/",
        "--testEnvironment", "node"], host)
      console.log(`[check-trait-pack] ok: ${traitPkg.name}'s host scenarios pass from its tarball`)
      continue
    }

    // The listing metadata, derived from the installed trait rather than written
    // beside it. Run against the TARBALL, which is the check that matters: a
    // manifest that derives in the workspace and not from the published package
    // means the `files` allowlist dropped something a consumer needs.
    const manifestBin = join(modules, "@reventlessdev", "reventless-spec", "run-trait-manifest.mjs")
    const manifestPath = join(scratch, "trait.json")
    run("node", [manifestBin, traitPkg.name, "--out", manifestPath], host)
    const manifest = JSON.parse(readFileSync(manifestPath, "utf8"))
    if (manifest.trait !== traitPkg.name || manifest.version !== traitPkg.version) {
      throw new Error(`manifest identity does not match the package: ${JSON.stringify(manifest)}`)
    }
    // Every trait here ships an emitter, so an empty config surface means the
    // schema was not read — the failure this would otherwise publish silently.
    if (!manifest.scaffolded || manifest.config.length === 0) {
      throw new Error(`manifest reports no config surface: ${JSON.stringify(manifest)}`)
    }
    console.log(`[check-trait-pack] ok: ${traitPkg.name}'s manifest derives from the package`)

    // One trait may have several specimens — see the attachments entry for why.
    // Each runs the full emit → build → conform → certify chain in the same
    // scratch host, so a second graft also proves the first one's components did
    // not make the host unable to accept another.
    for (const graft of spec.grafts ?? (spec.graft ? [spec.graft] : [])) {
      // pack → install → EMIT → generate-plugin → build → conform.
      for (const owned of graft.remove ?? []) {
        rmSync(join(host, owned), { force: true })
        rmSync(join(host, owned.replace(/\.res$/, ".res.mjs")), { force: true })
      }
      // What the host already has before the graft lands, such as an identity.
      for (const [path, contents] of Object.entries(graft.declare ?? {})) {
        mkdirSync(dirname(join(host, path)), { recursive: true })
        writeFileSync(join(host, path), contents)
      }
      const graftBin = join(modules, "@reventlessdev", "reventless-spec", "run-graft-trait.mjs")
      run("node", [graftBin, traitPkg.name,
        "--into", graft.into, "--tests", graft.tests, ...graft.args], host)

      // The graft declares components, so the composition root must see them.
      run("pnpm", ["exec", "rescript", "build"], host)
      const generate = JSON.parse(readFileSync(join(host, "package.json"), "utf8")).scripts?.generate
      if (generate) run("pnpm", ["run", "generate"], host)
      run("pnpm", ["exec", "rescript", "build"], host)
      console.log(`[check-trait-pack] ok: ${traitPkg.name}'s emitted graft compiles`)

      // The graft records itself. This is the one signal a graft leaves that
      // survives into a deployed plugin — the dependency, the spread, the rules
      // alias and the conformance binding are all source-side — so a scaffold
      // that stopped emitting it would cost the deployed map every trait it can
      // see, silently and with everything else still green.
      //
      // Asserted on the emitted source rather than on a built structure: what is
      // under test is that the SCAFFOLD writes it. That the structure then
      // collects it is `PluginStructureTest`'s job, against a fixture that needs
      // no pack.
      const emittedDir = join(host, graft.into)
      const emitted = readdirSync(emittedDir, { recursive: true })
        .filter((p) => String(p).endsWith(".res"))
        .map((p) => readFileSync(join(emittedDir, String(p)), "utf8"))
      if (!emitted.some((src) => /let traits = \[[^\]]*\.declaration\]/.test(src))) {
        throw new Error(
          `${traitPkg.name}: the emitted graft declares no \`traits\`. A graft that does not ` +
          `record itself is invisible to a deployed plugin — see Reventless.Trait.`,
        )
      }
      console.log(`[check-trait-pack] ok: ${traitPkg.name}'s graft records itself`)

      // …and satisfies the trait's own rules. The binding was emitted whole, so
      // nothing between the trait's assertions and the emitted code was written
      // by a human.
      const suite = join(host, graft.conformance)
      if (!existsSync(suite)) throw new Error(`emitted conformance suite missing: ${graft.conformance}`)
      // `lib/bs/` holds a compiled copy of the same suite; without ignoring it
      // jest runs each assertion twice and the count stops meaning anything.
      const report = join(scratch, `conformance-report-${graft.certifies}.json`)
      run("node", ["--experimental-vm-modules", join(root, "node_modules", "jest", "bin", "jest.js"),
        "--rootDir", host, "--testMatch", `**/${graft.conformance.split("/").pop()}`,
        "--testPathIgnorePatterns", "/lib/", "--testEnvironment", "node",
        "--json", "--outputFile", report], host)
      console.log(`[check-trait-pack] ok: ${traitPkg.name}'s emitted graft passes its conformance suite`)

      // …and says so in a form something other than a person can read. The
      // certificate is what a listing carries and what a gate downstream checks,
      // so producing one here proves the whole path — not just that the suite is
      // green, but that its result survives into an artifact. `certify-trait`
      // exits non-zero if the suite is missing from the report, which is the
      // failure a green console cannot distinguish from success.
      const certifyBin = join(modules, "@reventlessdev", "reventless-spec", "run-certify-trait.mjs")
      const certificate = join(scratch, `conformance-${graft.certifies}.json`)
      run("node", [certifyBin, traitPkg.name, "--host", graft.certifies,
        "--report", report, "--out", certificate], host)
      const parsed = JSON.parse(readFileSync(certificate, "utf8"))
      if (!(parsed.failed === 0 && parsed.assertions.length > 0)) {
        throw new Error(`certificate is not verified: ${JSON.stringify(parsed)}`)
      }
    }
  } catch (err) {
    failed = true
    console.error(`[check-trait-pack] FAILED: ${traitPkg.name} — ${err.message}`)
  } finally {
    rmSync(scratch, { recursive: true, force: true })
  }
}
process.exit(failed ? 1 : 0)
