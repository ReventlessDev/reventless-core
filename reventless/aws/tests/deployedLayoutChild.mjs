// The view's function in a process of its own, as `deployedFunction.viewAsDeployed`
// starts it: the handler comes from the archive's `index.mjs`, which reaches the
// framework through the archive's resolve hook. Writes what the function wrote to OUT.
import { writeFileSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { invoke, written } from "./deployedFunction.mjs";

const { handler } = await import(pathToFileURL(join(process.env["LAMBDA_TASK_ROOT"], "index.mjs")).href);
const answer = await invoke(handler, JSON.parse(process.env["DELIVERY"]));
writeFileSync(process.env["OUT"], JSON.stringify({ answer, rows: written("ShopItems") }));
