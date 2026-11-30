#!/usr/bin/env node
// Fails when a package's `i18n/en.json` is not the English its code is written in, or when one
// of its other catalogues does not fit that English.
//
// A server message is a key and its English, in code beside the code that sends it, so a
// deployment with no catalogue still sends something readable. A value type's words are the
// same: its declaration gives the English, one value and many, under `valueType.<name>`. A
// translator works from the package's `i18n/en.json`, which a deployment lists among its
// catalogue sources; this keeps the file the same as the code. Run after a build: it reads the
// compiled modules.
//
// Beside `en.json` a package may ship `<lang>.json`, written by a translator, and
// `<lang>.review.json`, the keys of it no person has reviewed yet, sorted. Each `<lang>.json`
// holds only keys the English has, every text parses and names the English's placeholders, and
// each review list names only keys its catalogue holds.
//
// Usage: node scripts/check-server-catalogues.mjs [--update]

import { readFileSync, writeFileSync, mkdirSync, readdirSync } from "node:fs"
import { dirname, join } from "node:path"
import { fileURLToPath, pathToFileURL } from "node:url"
import { createHash } from "node:crypto"

const root = join(dirname(fileURLToPath(import.meta.url)), "..")

const load = (path) => import(pathToFileURL(join(root, path)).href)
const catalogueModule = "reventless/spec/src/i18n/Catalogue.res.mjs"

// Each package with words: what its English is, from the compiled code, and the file it ships.
const packages = [
  {
    file: "reventless/registration/i18n/en.json",
    english: async () =>
      Object.fromEntries(
        (
          await load(
            "reventless/registration/src/Registration/OutboundTranslation/SendRegistrationChallenge_Translation.res.mjs",
          )
        ).Messages.all.map((m) => [m.key, m.source]),
      ),
  },
  {
    // Core's own value types.
    file: "reventless/spec/i18n/en.json",
    english: async () =>
      (await load(catalogueModule)).valueTypeCatalogue(
        (await load("reventless/spec/src/semantic/Value.res.mjs")).Core.all,
      ),
  },
  {
    file: "values/energy/i18n/en.json",
    english: async () =>
      (await load(catalogueModule)).valueTypeCatalogue(
        (await load("values/energy/src/EnergyValues.res.mjs")).all,
      ),
  },
]

const update = process.argv.includes("--update")

const sorted = (entries) => entries.sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0))

// Written as a merged catalogue is: keys sorted, two-space indent, a final newline.
const catalogueText = (catalogue) =>
  JSON.stringify(Object.fromEntries(sorted(Object.entries(catalogue))), null, 2) + "\n"

const readOr = (path, fallback) => {
  try {
    return readFileSync(path, "utf8")
  } catch {
    return fallback
  }
}

const status = await load("reventless/spec/src/i18n/CatalogueStatus.res.mjs")
const sha256 = (text) => createHash("sha256").update(text).digest("hex")

let stale = 0
let wrong = 0
for (const pkg of packages) {
  const expected = catalogueText(await pkg.english())
  const path = join(root, pkg.file)
  const actual = readOr(path, null)
  if (actual === expected) {
    console.log(`ok     ${pkg.file}`)
  } else if (update) {
    mkdirSync(dirname(path), { recursive: true })
    writeFileSync(path, expected)
    console.log(`wrote  ${pkg.file}`)
  } else {
    console.log(`stale  ${pkg.file}`)
    stale++
  }

  // The other languages, against the English the code gives.
  const dir = dirname(path)
  const english = JSON.parse(expected)
  const files = readdirSync(dir)
    .filter((f) => f.endsWith(".json"))
    .map((f) => [f, f === "en.json" ? expected : readFileSync(join(dir, f), "utf8")])
  const layer = status.layerOf(dir, files)
  if (layer.TAG === "Error") {
    console.log(`wrong  ${layer._0}`)
    wrong++
    continue
  }
  const problems = status.problems([layer._0], {}, sha256)
  for (const p of problems) {
    console.log(`wrong  ${pkg.file.replace(/en\.json$/, `${p.language}.json`)} ${p.key}: ${p.reason}`)
    wrong++
  }
  for (const [file, text] of files) {
    const language = status.languageOfFile(file)
    if (language !== undefined && language !== "en") {
      for (const key of Object.keys(JSON.parse(text)).filter((k) => !(k in english))) {
        console.log(`wrong  ${dir.slice(root.length + 1)}/${file} ${key}: no English has it`)
        wrong++
      }
    }
    const review = file.match(/^(.+)\.review\.json$/)
    if (review) {
      const catalogue = JSON.parse(readOr(join(dir, `${review[1]}.json`), "{}"))
      const keys = JSON.parse(text)
      if (!Array.isArray(keys) || JSON.stringify(keys) !== JSON.stringify([...keys].sort())) {
        console.log(`wrong  ${dir.slice(root.length + 1)}/${file}: not a sorted list of keys`)
        wrong++
      } else {
        for (const key of keys.filter((k) => !(k in catalogue))) {
          console.log(`wrong  ${dir.slice(root.length + 1)}/${file} ${key}: ${review[1]}.json does not hold it`)
          wrong++
        }
      }
    }
  }
}

if (stale > 0) {
  console.log("\nThe English in a package's code changed. Run")
  console.log("  pnpm run check:server-catalogues:update")
  console.log("and commit the catalogue with the change that moved it.")
}
if (wrong > 0) {
  console.log("\nA translation does not fit the English it is of; fix the file named.")
}
if (stale > 0 || wrong > 0) process.exit(1)
