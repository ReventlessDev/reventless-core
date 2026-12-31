// A deployed function in a test, for DeployedHandlersTest: its code archive laid out
// as a deploy writes it, its entry shell started from the handler configuration its
// builder writes, and the AWS calls it makes answered by an in-memory store. Nothing
// else is stood in for.
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, realpathSync, cpSync, copyFileSync, symlinkSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawnSync } from "node:child_process";
import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { marshall, unmarshall } from "@aws-sdk/util-dynamodb";
import { registerHookSource, registerHookFileName, layerResolverSource, layerResolverFileName } from "../src/util/Util_Bundle.res.mjs";

const pkg = "@fixture/deployed-shop";
const files = [
  "DeployedShop",
  "DeployedShopShelf",
  "DeployedShopShelves",
  "DeployedShopShelvesMapping",
  "DeployedShopShelvesAliasMapping",
  "DeployedShopShelvesOlderMapping",
];
const testsDir = dirname(fileURLToPath(import.meta.url));
const fixture = (name) => new URL(`./${name}.res.mjs`, import.meta.url).href;
const versionsModule = `${pkg}/src/PluginEventVersions.res.mjs`;

const tempDir = (prefix) => realpathSync(mkdtempSync(join(tmpdir(), prefix)));

// The archive: the app's package with its components, its versions module and the
// list that names it, at the task root the shells read. `DEPLOYED_WITHOUT_VERSIONS=1`
// leaves the versions out, which every test of DeployedHandlersTest must fail on.
export function layArchive() {
  const root = tempDir("deployed-function-");
  const src = join(root, "node_modules", pkg, "src");
  mkdirSync(src, { recursive: true });
  writeFileSync(join(root, "node_modules", pkg, "package.json"), `{"name":"${pkg}","version":"1.0.0"}`);
  for (const file of files) {
    writeFileSync(join(src, `${file}.res.mjs`), `export * from ${JSON.stringify(fixture(file))};\n`);
  }
  if (process.env["DEPLOYED_WITHOUT_VERSIONS"] !== "1") {
    writeFileSync(join(src, "PluginEventVersions.res.mjs"), `import ${JSON.stringify(fixture("DeployedShopVersions"))};\n`);
    // The aggregates example's plugins, compiled as they are, beside the app. Its catalog
    // has old versions, so the list names its module as a deploy's would.
    for (const example of examplePackages) {
      mkdirSync(join(root, "node_modules", dirname(example.name)), { recursive: true });
      symlinkSync(join(testsDir, "..", "..", "..", "examples", example.dir), join(root, "node_modules", example.name));
    }
    writeFileSync(join(root, "eventVersions.json"), JSON.stringify([versionsModule, catalogVersionsModule]));
  }
  process.env["LAMBDA_TASK_ROOT"] = root;
  return root;
}

const examplePackages = ["catalog", "catalog-spec", "ordering", "ordering-spec"].map((dir) => ({
  name: `@reventlessdev/online-shop-aggregates-${dir}`,
  dir: `online-shop-aggregates/${dir}`,
}));
const catalogVersionsModule = "@reventlessdev/online-shop-aggregates-catalog/src/PluginEventVersions.res.mjs";

// ── The AWS calls ─────────────────────────────────────────────────────────────

// Every client the functions use (DynamoDB, its document client, SQS, SNS) sends
// through one prototype; answering there answers them all.
const clientPrototype = (() => {
  let proto = DynamoDBClient.prototype;
  while (!Object.hasOwn(proto, "send")) proto = Object.getPrototypeOf(proto);
  return proto;
})();

const tables = new Map();
let sent = [];

// A document client's command holds plain values; a DynamoDB client's, attribute values.
const isDocument = (command) => command.clientCommand !== undefined;
const plain = (command, value) => (value === undefined || isDocument(command) ? value : unmarshall(value));
const wire = (command, item) => (isDocument(command) ? item : marshall(item, { removeUndefinedValues: true }));

function answer(command) {
  const name = command.constructor.name.replace(/Command$/, "");
  const input = command.input ?? {};
  const items = tables.get(input.TableName) ?? [];
  sent.push({ name, command, input });
  switch (name) {
    // Each table holds only what the test stored, so a read returns all of it.
    case "Query":
    case "Scan":
      return { Items: items.map((i) => wire(command, i)), Count: items.length };
    case "BatchWrite":
    case "BatchWriteItem":
      return { UnprocessedItems: {} };
    case "SendMessageBatch":
      return { Successful: (input.Entries ?? []).map((e) => ({ Id: e.Id, MessageId: e.Id })), Failed: [] };
    case "SendMessage":
    case "Publish":
      return { MessageId: "message-1" };
    default:
      return {};
  }
}

clientPrototype.send = async function (command) {
  return answer(command);
};

// What a table holds before the function runs, as plain items; the calls are cleared.
export function store(table, items) {
  tables.clear();
  tables.set(table, items);
  sent = [];
}

// The items the function wrote to a table, one by one or in a transaction.
export const written = (table) =>
  sent.flatMap(({ name, command, input }) => {
    if ((name === "Put" || name === "PutItem") && input.TableName === table) return [plain(command, input.Item)];
    if (name === "TransactWrite" || name === "TransactWriteItems")
      return (input.TransactItems ?? [])
        .filter((t) => t.Put?.TableName === table)
        .map((t) => plain(command, t.Put.Item));
    return [];
  });

// The messages the function sent to a queue, and those it published to a topic.
export const sentMessages = () =>
  sent.flatMap(({ name, input }) =>
    name === "SendMessage"
      ? [JSON.parse(input.MessageBody)]
      : name === "SendMessageBatch"
        ? (input.Entries ?? []).map((e) => JSON.parse(e.MessageBody))
        : [],
  );
export const published = () => sent.filter(({ name }) => name === "Publish").map(({ input }) => JSON.parse(input.Message));

// ── What the logs hold and how it is delivered ───────────────────────────────

// `ItemAdded` in the slices' log and `Stocked` in the shelf's log, as each was stored at
// version 1 (no stamp), or stamped with a version this code does not have. A warm
// function caches what it read of an entity, so each case names its own.
export function storedItemAdded(version, itemId) {
  return {
    id: `itemId:${itemId}`,
    position: "1700000000000-000000-stored",
    event: "ItemAdded",
    data: { itemId, name: "Lamp" },
    recordedAt: "2026-01-01T00:00:00.000Z",
    tags: [{ key: "itemId", value: itemId }],
    tag_itemId: itemId,
    service: "ShopDcbEventLog",
    time: "2026-01-01T00:00:00.000Z",
    msgId: "m-stored",
    correlationId: "c-stored",
    ...(version === undefined ? {} : { schemaVersion: version }),
  };
}

export function storedStocked(version, shelfId) {
  return {
    id: shelfId,
    position: "000000000",
    event: "Stocked",
    data: { count: "3" },
    recordedAt: "2026-01-01T00:00:00.000Z",
    service: "Shelf",
    time: "2026-01-01T00:00:00.000Z",
    msgId: "m-stored",
    correlationId: "c-stored",
    ...(version === undefined ? {} : { schemaVersion: version }),
  };
}

// The catalog example's product, as its aggregate's log stores it.
export function storedProductAdded(productId) {
  return {
    id: productId,
    position: "000000000",
    event: "Added",
    data: { name: "Lamp", description: "A lamp", price: 12.5, imageUrl: "/productImages/lamp.png" },
    recordedAt: "2026-01-01T00:00:00.000Z",
    service: "Product",
    time: "2026-01-01T00:00:00.000Z",
    msgId: "m-stored",
    correlationId: "c-stored",
  };
}

export const emptyDelivery = { Records: [] };
export const productStream ="arn:aws:dynamodb:eu-west-1:1:table/ProductLog/stream/1";
export const dcbStream ="arn:aws:dynamodb:eu-west-1:1:table/ShopDcb/stream/1";
export const shelfStream = "arn:aws:dynamodb:eu-west-1:1:table/ShelfLog/stream/1";
const shelfQueueArn = "arn:aws:sqs:eu-west-1:1:Shelf.fifo";

// A stored item as the log's stream delivers it.
export const streamDelivery = (arn, item) => ({
  Records: [
    {
      eventSource: "aws:dynamodb",
      eventName: "INSERT",
      eventSourceARN: arn,
      dynamodb: { Keys: marshall({ id: item.id, position: item.position }), NewImage: marshall(item) },
    },
  ],
});

// A command to the shelf as its queue delivers it.
export const queueDelivery = (shelfId, command) => ({
  Records: [
    {
      eventSource: "aws:sqs",
      eventSourceARN: shelfQueueArn,
      messageId: "sqs-1",
      receiptHandle: "receipt-1",
      body: JSON.stringify({
        id: shelfId,
        meta: { service: "Shelf", time: "2026-12-31T00:00:00.000Z", msgId: "m-1", correlationId: "m-1" },
        command,
      }),
      attributes: { ApproximateReceiveCount: "1", SentTimestamp: "1798675200000" },
      messageAttributes: {},
    },
  ],
});

// A command as the API's resolver invokes the function with it.
export const apiDelivery = (command, args) => ({ command, arguments: args, meta: { user: "u-1", ip: null } });

// ── The functions ────────────────────────────────────────────────────────────

const url = `${pkg}/src/DeployedShop.res.mjs`;
const queue = (name) => `https://sqs.eu-west-1.amazonaws.com/1/${name}`;

// Each shell's handler configuration, in the shape its runtime builder writes it, and
// what else its archive carries.
const functions = {
  // AggregateRuntime_Builder_Single
  "AggregateEntryPoint.mjs": {
    config: {
      handlers: [
        {
          specModule: `${url}#Shelf`,
          decisionModule: `${url}#ShelfDecision`,
          eventLogTable: "ShelfLog",
          queueUrl: queue("Shelf.fifo"),
          queueArn: shelfQueueArn,
          plugin: "Shop",
        },
      ],
    },
  },
  // StateChangeSliceRuntime_Builder_Single: the slices ride in the archive.
  "DcbCommandTopicEntryPoint.mjs": {
    config: { dcbEventLogTableName: "ShopDcb", queueUrl: queue("ShopDcb.fifo"), pluginName: "Shop" },
    assets: { "sliceModules.json": [{ spec: `${url}#AddItem`, decision: `${url}#AddItemDecision` }] },
  },
  // StateViewSliceRuntime_Builder_Single, compact form.
  "StateViewSliceEntryPoint.mjs": {
    config: {
      v: 2,
      base: `${pkg}/src/`,
      sourceUrn: dcbStream,
      handlers: [{ s: "DeployedShop.res.mjs#Items", p: "DeployedShop.res.mjs#ItemsProjection", q: "ShopItems" }],
    },
  },
  // EventCollectorRuntime_Builder_Single
  "ReadModelEntryPoint.mjs": {
    config: {
      handlers: [
        {
          specModule: `${url}#Shelves`,
          mappingsModule: `${url}#ShelvesProjections`,
          queryDbTableName: "ShopShelves",
          sourceUrn: shelfStream,
          comp: "EventCollector(Shelves)",
          plugin: "Shop",
        },
      ],
    },
  },
  // AutomationSliceRuntime_Builder_Single: one function serves the automations and the
  // outbound translations.
  "AutomationSliceEntryPoint.mjs": {
    config: {
      handlers: [
        ["Restock", "RestockAutomation", "automation"],
        ["Announce", "AnnounceTranslation", "outbound"],
      ].map(([slice, body, callbackType]) => ({
        specModule: `${url}#${slice}`,
        bodyModule: `${url}#${body}`,
        callbackType,
        queryDbTableName: `${slice}Todo`,
        dcbQueueUrl: queue("ShopDcb.fifo"),
        sourceUrn: dcbStream,
        context: { environment: "test", platformName: "Shop", pluginName: "Shop", sliceName: slice },
      })),
    },
  },
  // AggregateRuntime_Builder_Micro's event mapper.
  "EventMapperEntryPoint.mjs": {
    config: { targetSpecModule: `${url}#Shelf`, mappingsModule: `${url}#ShelfMappings`, queueUrl: queue("Shelf.fifo") },
  },
  // SideEffectHandlerRuntime_Builder_Single
  "SideEffectEntryPoint.mjs": {
    config: {
      handlers: [
        {
          sideEffectModules: [`${url}#ShelfCounter`],
          sourceUrn: shelfStream,
          comp: "SideEffectHandler(ShelfCounter)",
          plugin: "Shop",
        },
      ],
    },
  },
  // PluginRuntime_Builder.forPluginEventCollector; its extension point's delegate is
  // inline here, aliased in the variants below.
  "EventCollectorEntryPoint.mjs": eventCollector("DeployedShopShelvesMapping"),
  "EventCollectorEntryPoint.mjs?aliased": eventCollector("DeployedShopShelvesAliasMapping"),
  "EventCollectorEntryPoint.mjs?older": eventCollector("DeployedShopShelvesOlderMapping"),
  // The aggregates example's extension points, whose mappings alias their delegates.
  "EventCollectorEntryPoint.mjs?catalog": eventCollector(null, {
    specModule: "@reventlessdev/online-shop-aggregates-catalog-spec/src/Products_ExtensionPoint.res.mjs",
    mappingsModule:
      "@reventlessdev/online-shop-aggregates-catalog/src/ExtensionPoint/Products_ExtensionPointMapping.res.mjs",
    eventTopicArn: "arn:aws:sns:eu-west-1:1:CatalogProducts",
    aggregateNames: ["Product"],
  }),
  "EventCollectorEntryPoint.mjs?ordering": eventCollector(null, {
    specModule: "@reventlessdev/online-shop-aggregates-ordering-spec/src/Orders_ExtensionPoint.res.mjs",
    mappingsModule:
      "@reventlessdev/online-shop-aggregates-ordering/src/ExtensionPoint/Orders_ExtensionPointMapping.res.mjs",
    eventTopicArn: "arn:aws:sns:eu-west-1:1:OrderingOrders",
    aggregateNames: ["Order"],
  }),
};

function eventCollector(mapping, extensionPoint) {
  return {
    config: {
      queueUrl: queue("ShopPluginEventColl"),
      pluginExtensionPointCmdTopicUrl: queue("PlatformPluginExtPoint.fifo"),
      eventTopicArn: "NOT_AVAILABLE",
      pluginReadModelTableName: "NOT_AVAILABLE",
      appSyncApiId: "NOT_AVAILABLE",
      schedulerRoleArn: "",
      schedulerQueueArn: "",
      schedulerQueueName: "",
      extensionPoints: [
        extensionPoint ?? {
          specModule: `${pkg}/src/DeployedShopShelves.res.mjs`,
          mappingsModule: `${pkg}/src/${mapping}.res.mjs`,
          eventTopicArn: "arn:aws:sns:eu-west-1:1:ShopShelves",
          aggregateNames: ["Shelf"],
        },
      ],
      connectExtension: null,
      extensions: [],
    },
    assets: { "queueUrls.json": { publishToAggregates: {} } },
    pluginDefinition: true,
  };
}

const started = new Map();

// Starts an entry shell as Lambda does, once: its configuration in the environment and
// its assets in the archive. The shell builds its handlers as it loads.
export async function start(shell, pluginDefinitionJson) {
  if (!started.has(shell)) {
    const fn = functions[shell];
    const root = process.env["LAMBDA_TASK_ROOT"];
    for (const [name, content] of Object.entries(fn.assets ?? {})) writeFileSync(join(root, name), JSON.stringify(content));
    if (fn.pluginDefinition) writeFileSync(join(root, "pluginDefinition.json"), pluginDefinitionJson);
    process.env["HANDLER_CONFIG"] = JSON.stringify(fn.config);
    // A variant's `?query` loads the shell once more, under its own configuration.
    const { handler } = await import(`../src/adapter/Runtime/${shell}`);
    // Its handlers are built from the configuration now in the environment.
    await invoke(handler, { Records: [] });
    started.set(shell, handler);
  }
  return started.get(shell);
}

// Runs a handler as Lambda runs it: its answer, or the failure that makes the delivery
// be tried again.
export async function invoke(handler, event) {
  try {
    return { TAG: "Ok", _0: (await handler(event, { awsRequestId: "request-1" })) ?? null };
  } catch (e) {
    return { TAG: "Error", _0: e?.message || e?.RE_EXN_ID || String(e) };
  }
}

// ── As deployed: the archive beside the layer ────────────────────────────────

// The view's function as Lambda starts it: the archive at the task root holds the
// app's package (copied, so its imports resolve as they do there) and the resolve hook
// every archive ships; the framework comes from the layer, the hook's fallback. With
// `secondFramework`, the archive holds a copy of reventless-spec as well. Runs in a
// process of its own, so the hook and the layout are the only ones it sees.
export function viewAsDeployed(secondFramework) {
  const root = tempDir("deployed-layout-");
  const src = join(root, "node_modules", pkg, "src");
  mkdirSync(src, { recursive: true });
  writeFileSync(join(root, "node_modules", pkg, "package.json"), `{"name":"${pkg}","version":"1.0.0"}`);
  copyFileSync(join(testsDir, "DeployedShop.res.mjs"), join(src, "DeployedShop.res.mjs"));
  copyFileSync(join(testsDir, "DeployedShopVersions.res.mjs"), join(src, "PluginEventVersions.res.mjs"));
  writeFileSync(join(root, "eventVersions.json"), JSON.stringify([versionsModule]));
  writeFileSync(join(root, registerHookFileName), registerHookSource);
  writeFileSync(join(root, layerResolverFileName), layerResolverSource);
  writeFileSync(
    join(root, "index.mjs"),
    'export { handler } from "@reventlessdev/reventless-aws/src/adapter/Runtime/StateViewSliceEntryPoint.mjs";\n',
  );
  if (secondFramework) {
    const spec = realpathSync(join(testsDir, "..", "node_modules", "@reventlessdev", "reventless-spec"));
    cpSync(spec, join(root, "node_modules", "@reventlessdev", "reventless-spec"), {
      recursive: true,
      filter: (path) => !/\/(node_modules|lib|tests)(\/|$)/.test(path.slice(spec.length)),
    });
  }
  const out = join(root, "out.json");
  const child = spawnSync(
    process.execPath,
    ["--import", `file://${join(root, registerHookFileName)}`, join(testsDir, "deployedLayoutChild.mjs")],
    {
      cwd: root,
      encoding: "utf8",
      env: {
        ...process.env,
        NODE_OPTIONS: "",
        LAMBDA_TASK_ROOT: root,
        // The layer: reventless-aws and what it depends on.
        ESM_FALLBACK_DIRS: join(testsDir, "..", "node_modules"),
        HANDLER_CONFIG: JSON.stringify(functions["StateViewSliceEntryPoint.mjs"].config),
        DELIVERY: JSON.stringify(streamDelivery(dcbStream, storedItemAdded(undefined, "i-1"))),
        OUT: out,
      },
    },
  );
  try {
    return JSON.parse(readFileSync(out, "utf8"));
  } catch {
    throw new Error(`the deployed view did not answer: ${child.stderr || child.stdout}`);
  }
}
