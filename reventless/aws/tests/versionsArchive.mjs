// A code archive laid out as a deployed function finds it, for EventVersionsLoaderTest:
// a package under node_modules whose generated versions module imports the fixture.
import { mkdtempSync, mkdirSync, writeFileSync, realpathSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const fixture = new URL("./VersionsFixture.res.mjs", import.meta.url).href;

export function makeArchive(withModule) {
  const root = realpathSync(mkdtempSync(join(tmpdir(), "versions-archive-")));
  const pkg = join(root, "node_modules", "@fixture", "shop");
  mkdirSync(join(pkg, "src"), { recursive: true });
  writeFileSync(join(pkg, "package.json"), '{"name":"@fixture/shop","version":"1.0.0"}');
  writeFileSync(join(pkg, "src", "Shop.res.mjs"), "export const name = \"Shop\";\n");
  if (withModule) {
    writeFileSync(join(pkg, "src", "PluginEventVersions.res.mjs"), `import ${JSON.stringify(fixture)};\n`);
  }
  return root;
}

export function writeList(root, text) {
  writeFileSync(join(root, "eventVersions.json"), text);
}

export const importFrom = (root) => (specifier) =>
  import(pathToFileURL(join(root, "node_modules", specifier)).href);

// The entry shells' sources, for the check that each awaits the cold-start seam.
export const shellSource = (name) =>
  readFileSync(new URL(`../src/adapter/Runtime/${name}`, import.meta.url), "utf8");
