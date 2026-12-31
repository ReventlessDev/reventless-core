// A built plugin's event schemas, read off its compiled composition root.
//
// In a companion `.mjs` because `import` of a computed path is syntax, not a value,
// and what comes back is shaped by the plugin. `Plugin.res` exports the schemas
// outside its `Make` functor, so nothing has to be applied to read them.
import { existsSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

/**
 * @returns {Promise<{ok: true, slices: unknown[], aggregates: unknown[], versions: unknown[]} | {ok: false, error: string}>}
 */
export const loadPluginEvents = async (pluginDir) => {
  const entry = join(pluginDir, "src/Plugin.res.mjs");
  if (!existsSync(entry)) {
    return { ok: false, error: `no compiled plugin at ${entry}: build the plugin first` };
  }
  try {
    const plugin = await import(pathToFileURL(entry).href);
    return {
      ok: true,
      slices: plugin.dcbSliceSchemas ?? [],
      aggregates: plugin.aggregateEventSchemas ?? [],
      versions: plugin.eventVersions ?? [],
    };
  } catch (err) {
    return { ok: false, error: `cannot load ${entry}: ${err?.message ?? err}` };
  }
};
