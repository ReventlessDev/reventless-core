// A deployed function's start with and without a versions module:
// `node scripts/measure-versions-start.mjs [runs]`. Each run is a fresh node process: it
// imports the seam every entry shell awaits (RuntimeExtensionsReady) from an archive root
// that holds the aggregates example's catalog package, with or without the
// `eventVersions.json` naming its PluginEventVersions module. Prints the median of the
// seam's time and of the whole process, per case. Build the workspace first.
import { mkdtempSync, mkdirSync, cpSync, rmSync, writeFileSync, realpathSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";

const core = dirname(dirname(fileURLToPath(import.meta.url)));
const seam = `${core}/reventless/aws/src/adapter/Runtime/RuntimeExtensionsReady.mjs`;
const runs = Number(process.argv[2] ?? 15);

// Copied, as a deploy copies them, under the AWS package so the framework resolves as
// the layer's would: the loader counts only real folders as the archive's packages.
function archive(withVersions) {
  const root = realpathSync(mkdtempSync(join(core, "reventless", "aws", ".measure-start-")));
  mkdirSync(join(root, "node_modules", "@reventlessdev"), { recursive: true });
  for (const dir of ["catalog", "catalog-spec"]) {
    const from = `${core}/examples/online-shop-aggregates/${dir}`;
    cpSync(from, join(root, "node_modules", "@reventlessdev", `online-shop-aggregates-${dir}`), {
      recursive: true,
      filter: (path) =>
        !/\/(node_modules|lib|tests)(\/|$)/.test(path.slice(from.length)) &&
        (withVersions || !path.includes("PluginEventVersions")),
    });
  }
  if (withVersions)
    writeFileSync(
      join(root, "eventVersions.json"),
      JSON.stringify(["@reventlessdev/online-shop-aggregates-catalog/src/PluginEventVersions.res.mjs"]),
    );
  return root;
}

const loader = `${core}/reventless/aws/src/adapter/Runtime/EventVersionsLoader.res.mjs`;
const child = `
const t0 = performance.now();
const m = await import(${JSON.stringify(seam)});
await m.runtimeExtensionsReady;
const t1 = performance.now();
const { modules } = await import(${JSON.stringify(loader)});
process.stdout.write(JSON.stringify({ ms: t1 - t0, loaded: modules().length }));
`;

const median = (xs) => xs.toSorted((a, b) => a - b)[Math.floor(xs.length / 2)];

for (const withVersions of [false, true]) {
  const root = archive(withVersions);
  const seamMs = [];
  const processMs = [];
  for (let i = 0; i < runs; i++) {
    const t0 = performance.now();
    const out = spawnSync(process.execPath, ["--input-type=module", "-e", child], {
      cwd: `${core}/reventless/aws`,
      encoding: "utf8",
      env: { ...process.env, NODE_OPTIONS: "", LAMBDA_TASK_ROOT: root },
    });
    processMs.push(performance.now() - t0);
    if (out.status !== 0) throw new Error(out.stderr);
    const { ms, loaded } = JSON.parse(out.stdout);
    if (loaded !== (withVersions ? 1 : 0)) throw new Error(`loaded ${loaded} versions module(s)`);
    seamMs.push(ms);
  }
  rmSync(root, { recursive: true, force: true });
  console.log(
    `${withVersions ? "with   " : "without"} versions module: seam ${median(seamMs).toFixed(1)} ms, process ${median(processMs).toFixed(1)} ms (median of ${runs})`,
  );
}
