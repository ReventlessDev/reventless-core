type queryNames = {
  singleFieldName: string,
  listFieldName: string,
  itemsFieldName?: string,
  returnTypeName: string,
  pluralTypeName: string,
  itemsFilterTypeName?: string,
  connectionFilterTypeName?: string,
  labelField?: string,
  includeIdParam: bool,
  connectionSpec: bool,
  /** The plural `listFieldName` and `pluralTypeName` are built from; absent on a
      record built by hand. */
  plural?: string,
  /** Whether `plural` is a `@plural` declaration rather than the English rule's. */
  pluralDeclared?: bool,
}

let pluralize = (n: string) =>
  if RegExp.test(/[^aeiou]y$/i, n) {
    n->String.slice(~start=0, ~end=String.length(n) - 1) ++ "ies"
  } else if (
    n->String.endsWith("s") ||
    n->String.endsWith("x") ||
    n->String.endsWith("z") ||
    n->String.endsWith("ch") ||
    n->String.endsWith("sh")
  ) {
    n ++ "es"
  } else {
    n ++ "s"
  }

let singularize = (n: string) =>
  if n->String.endsWith("ies") {
    n->String.slice(~start=0, ~end=n->String.length - 3) ++ "y"
  } else if (
    n->String.endsWith("ses") ||
    n->String.endsWith("xes") ||
    n->String.endsWith("zes") ||
    n->String.endsWith("ches") ||
    n->String.endsWith("shes")
  ) {
    n->String.slice(~start=0, ~end=n->String.length - 2)
  } else if n->String.endsWith("s") {
    n->String.slice(~start=0, ~end=n->String.length - 1)
  } else {
    n
  }

let stripViewSuffix = (n: string) =>
  n->String.endsWith("View") ? n->String.slice(~start=0, ~end=n->String.length - 4) : n

let aggregateMutationField = (~plugin: string, ~aggregate: string, ~command: string) =>
  `${plugin}_${aggregate}_${command}`

let sliceMutationField = (~plugin: string, ~slice: string) => `${plugin}_${slice}`

// One case of an inbound translation whose input is a variant. The slice stays in
// the name, unlike a DCB command's: a case is usually named after the command it
// becomes, and `${plugin}_${case}` is that command's own mutation.
let inboundCaseMutationField = (~plugin: string, ~slice: string, ~case: string) =>
  `${plugin}_${slice}_${case}`

// DCB StateChangeSlice per-command mutation field. Unlike aggregates — where multiple
// aggregates coexist under a plugin so the aggregate name must namespace the command —
// a DCB slice's command constructor already names the operation, and callers/plans
// treat the mutation as `${plugin}_${command}`. Doubling in the slice name
// (`${plugin}_${slice}_${command}`) both renames the primary command out from under
// existing callers and overflows AppSync's 50-char subscription-field cap once the
// `on` prefix is added.
let dcbCommandMutationField = (~plugin: string, ~command: string) => `${plugin}_${command}`

// AppSync hard limit: subscription field names may be at most 50 chars. Each mutation
// field `f` produces a mutation-sourced subscription `on${f}` (see
// Plugin_SubscriptionSchema.sourceCFields), so the real cap on a mutation field is 48.
// Fail at build with an actionable message rather than letting AppSync reject the
// schema push at deploy time with an opaque 500.
let appSyncSubscriptionMaxLen = 50

let assertSubscriptionNameFits = (~fieldName: string) => {
  let subscriptionName = `on${fieldName}`
  if subscriptionName->String.length > appSyncSubscriptionMaxLen {
    JsError.throwWithMessage(
      `Generated subscription field \`${subscriptionName}\` is ${subscriptionName
        ->String.length
        ->Int.toString} chars, over AppSync's ${appSyncSubscriptionMaxLen->Int.toString}-char limit. ` ++
      `Shorten the plugin, slice, or command name behind mutation field \`${fieldName}\`.`,
    )
  }
  fieldName
}

// DCB StateChangeSlice mutation fields — one per API-exposed command constructor,
// mirroring the aggregate path (which emits one field per constructor). A slice whose
// command union has a single API-exposed constructor keeps the byte-identical
// `Plugin_Slice` name (no schema churn); a multi-command slice names each mutation
// `${plugin}_${command}` — the constructor already names the operation, and callers/plans
// expect that shape (not aggregate-style `${plugin}_${slice}_${command}`). @noApi
// variants are filtered out. Every emitted name is guarded against the 50-char AppSync
// subscription cap at build time. Returns [(fieldName, constructorName)] in declaration order.
let sliceMutationFields = (~plugin: string, ~slice: string, ~commandSchema: S.t<unknown>): array<(
  string,
  string,
)> => {
  let allNames = Reventless.DcbTag.extractAllVariantNames(commandSchema->Obj.magic)
  let filtered = ApiNoApiHelpers.filterNoApiVariants(allNames, commandSchema)
  switch filtered {
  | [] => []
  | [single] => [
      (assertSubscriptionNameFits(~fieldName=sliceMutationField(~plugin, ~slice)), single),
    ]
  | _ =>
    filtered->Array.map(ctor => (
      assertSubscriptionNameFits(~fieldName=dcbCommandMutationField(~plugin, ~command=ctor)),
      ctor,
    ))
  }
}

// The mutation field name for a single command constructor of a DCB StateChangeSlice,
// consistent with `sliceMutationFields`: single-command slices resolve every variant
// to the slice name, multi-command slices to the per-constructor `${plugin}_${command}`.
let sliceMutationFieldFor = (
  ~plugin: string,
  ~slice: string,
  ~commandSchema: S.t<unknown>,
  ~variant: string,
): string =>
  if sliceMutationFields(~plugin, ~slice, ~commandSchema)->Array.length <= 1 {
    sliceMutationField(~plugin, ~slice)
  } else {
    dcbCommandMutationField(~plugin, ~command=variant)
  }

// Pluralize via the singular stem so already-plural names normalise correctly:
// "Orders" → "Order" → "Orders" (was "Orderses"); "Categories" → "Category" →
// "Categories" (was "Categorieses"). For singular entity names like
// "ProductDemand" the singularize is a no-op and pluralize behaves as usual.
let canonicalPlural = (n: string) => pluralize(singularize(n))

// The plural a view's `@plural("…")` declares, read off its state schema.
let declaredPlural = (stateSchema: S.t<unknown>): option<string> =>
  Reventless.StateAnnotations.getSpec(stateSchema)->Option.flatMap(s => s.plural)

// The singular a view's `@singular("…")` declares, read off its state schema.
let declaredSingular = (stateSchema: S.t<unknown>): option<string> =>
  Reventless.StateAnnotations.getSpec(stateSchema)->Option.flatMap(s => s.singular)

// The declared singulars of a plugin's views, by `<plugin>.<spec name>`: a `@resolves` field
// names its target by spec name only, and has to land on the type that view is exposed as.
// Recorded by the plugin builder before it builds any query entry.
let declaredSingulars: dict<string> = Dict.make()

let registerSingular = (~plugin: string, ~name: string, stateSchema: S.t<unknown>) =>
  declaredSingular(stateSchema)->Option.forEach(singular =>
    declaredSingulars->Dict.set(`${plugin}.${name}`, singular)
  )

let queryFieldNamesForReadModel = (
  ~plugin: string,
  ~name: string,
  ~plural as declared: option<string>=?,
  ~singular as declaredOne: option<string>=?,
  ~connectionSpec: bool=true,
): queryNames => {
  let singular = declaredOne->Option.getOr(singularize(name))
  let plural = declared->Option.getOr(canonicalPlural(name))
  {
    singleFieldName: `${plugin}_${singular}`,
    listFieldName: `${plugin}_${plural}`,
    returnTypeName: `${plugin}_${singular}`,
    pluralTypeName: `${plugin}_${plural}`,
    includeIdParam: true,
    connectionSpec,
    plural,
    pluralDeclared: declared->Option.isSome,
  }
}

// The GraphQL type a queryable is exposed as, from its spec name alone. Both
// `queryFieldNamesFor*` above name it this way, so a `@resolves` target reached
// by spec name lands on the same type whichever kind declares it.
let returnTypeNameFor = (~plugin: string, ~name: string) =>
  `${plugin}_${declaredSingulars
    ->Dict.get(`${plugin}.${name}`)
    ->Option.getOr(singularize(stripViewSuffix(name)))}`

/**
The cross-table fields `@resolves` / `@resolvesMany` add to a queryable's object
type, named for the SDL. `plugin` owns the declaring view.

A target in another plugin is refused rather than emitted: under merged-API
composition each plugin's document must be valid standalone, so a field
returning a type the plugin does not define fails the merge — and on AWS the
target table's `dynamodb:*` grant is attached to the *declaring* plugin's API
role, so even a schema that merged would be refused at read time.
*/
let resolvedFieldsOfConfig = (~plugin: string, config: Reventless.ReadModel.config): array<
  ReventlessInfra.Api.resolvedFieldEntry,
> => {
  let assertSamePlugin = (~pluginName: option<string>, ~tableName: string, ~fieldName: string) =>
    switch pluginName {
    | Some(p) if p != plugin =>
      JsError.throwWithMessage(
        `Field \`${fieldName}\` resolves to "${tableName}" in plugin "${p}", but cross-plugin ` ++
        `resolvers are not supported: a plugin's GraphQL document must be valid standalone, and ` ++
        `"${p}"'s table is not readable by "${plugin}"'s API role. Query the other view directly, ` ++ `or project the fields you need into this one.`,
      )
    | _ => ()
    }
  let single = config.idResolvers->Array.map(({source, target}) => {
    let (fieldName, multi) = switch source.resolvedField {
    | Single(f) => (f, false)
    | Multi(f) => (f, true)
    }
    assertSamePlugin(~pluginName=target.pluginName, ~tableName=target.tableName, ~fieldName)
    {
      ReventlessInfra.Api.fieldName,
      typeName: returnTypeNameFor(~plugin, ~name=target.tableName),
      multi,
    }
  })
  let many = config.idsResolvers->Array.map(({source, target}) => {
    assertSamePlugin(
      ~pluginName=target.pluginName,
      ~tableName=target.tableName,
      ~fieldName=source.resolvedField,
    )
    {
      ReventlessInfra.Api.fieldName: source.resolvedField,
      typeName: returnTypeNameFor(~plugin, ~name=target.tableName),
      multi: true,
    }
  })
  Array.concat(single, many)
}

let queryFieldNamesForStateView = (
  ~plugin: string,
  ~viewName: string,
  ~plural as declared: option<string>=?,
  ~singular as declaredOne: option<string>=?,
  ~connectionSpec: bool=true,
): queryNames => {
  let entity = stripViewSuffix(viewName)
  let singular = declaredOne->Option.getOr(singularize(entity))
  let plural = declared->Option.getOr(canonicalPlural(entity))
  {
    singleFieldName: `${plugin}_${singular}`,
    listFieldName: `${plugin}_${plural}`,
    returnTypeName: `${plugin}_${singular}`,
    pluralTypeName: `${plugin}_${plural}`,
    includeIdParam: true,
    connectionSpec,
    plural,
    pluralDeclared: declared->Option.isSome,
  }
}

// Slice query DBs (AutomationSlice todo, InboundTranslationSlice audit,
// OutboundTranslationSlice todo) all use a string `id` partition key — keep
// `includeIdParam: true` so the SDL single-id query (`Plugin_Foo(id: ID!)`),
// the resolver path (`GetItem` instead of `Scan`), and the `*ByIds` batch
// resolver all line up. StateViewSlice uses `queryFieldNamesForStateView`
// instead and keeps its own (id-free) shape.
let queryFieldNamesForSliceQueryDb = (
  ~plugin: string,
  ~queryDbName: string,
  ~connectionSpec: bool=true,
): queryNames => {
  let plural = canonicalPlural(queryDbName)
  {
    singleFieldName: `${plugin}_${queryDbName}`,
    listFieldName: `${plugin}_${plural}`,
    returnTypeName: `${plugin}_${queryDbName}`,
    pluralTypeName: `${plugin}_${plural}`,
    includeIdParam: true,
    connectionSpec,
    plural,
    pluralDeclared: false,
  }
}

let adminField = (~name: string) => `Platform_${name}`
