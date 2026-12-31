open Ppxlib

let has_attr name attrs =
  List.exists (fun (attr : attribute) -> String.equal attr.attr_name.txt name) attrs

let find_attr name attrs =
  List.find_opt (fun (attr : attribute) -> String.equal attr.attr_name.txt name) attrs

let get_string_payload (attr : attribute) =
  match attr.attr_payload with
  | PStr [{ pstr_desc = Pstr_eval ({ pexp_desc = Pexp_constant (Pconst_string (s, _, _)); _ }, _); _ }] ->
    Some s
  | _ -> None

let get_ident_payload (attr : attribute) =
  match attr.attr_payload with
  | PStr [{ pstr_desc = Pstr_eval (expr, _); _ }] ->
    (match expr.pexp_desc with
     | Pexp_construct ({ txt = Lident name; _ }, None) -> Some name
     | Pexp_ident { txt = Lident name; _ } -> Some name
     | _ -> None)
  | _ -> None

let has_let_binding name structure =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_value (_, bindings) ->
      List.exists (fun (vb : value_binding) ->
        match vb.pvb_pat.ppat_desc with
        | Ppat_var { txt; _ } -> String.equal txt name
        | Ppat_constraint ({ ppat_desc = Ppat_var { txt; _ }; _ }, _) ->
          String.equal txt name
        | _ -> false
      ) bindings
    | _ -> false
  ) structure

let has_module_binding name structure =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_module mb ->
      (match mb.pmb_name.txt with
       | Some n -> String.equal n name
       | None -> false)
    | _ -> false
  ) structure

let has_modtype_binding name structure =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_modtype mtd -> String.equal mtd.pmtd_name.txt name
    | _ -> false
  ) structure

let has_open name structure =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_open od ->
      (match od.popen_expr.pmod_desc with
       | Pmod_ident { txt = Lident n; _ } -> String.equal n name
       | _ -> false)
    | _ -> false
  ) structure

let has_open_dotted outer inner structure =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_open od ->
      (match od.popen_expr.pmod_desc with
       | Pmod_ident { txt = Ldot (Lident n1, n2); _ } ->
         String.equal n1 outer && String.equal n2 inner
       | _ -> false)
    | _ -> false
  ) structure

(** The name pinned by the compiler's own [@as("…")], if any. *)
let pinned_name (attrs : attributes) : string option =
  List.find_map (fun (attr : attribute) ->
    match attr.attr_name.txt, attr.attr_payload with
    | "as", PStr [{ pstr_desc = Pstr_eval ({ pexp_desc = Pexp_constant (Pconst_string (s, _, _)); _ }, _); _ }] ->
      Some s
    | _ -> None
  ) attrs

(** A field's name as it is stored: the pinned one where [@as] pins it. Tags,
    partitions and published names are made from this name, never from the
    name in the code. *)
let stored_field_name (ld : label_declaration) : string =
  Option.value (pinned_name ld.pld_attributes) ~default:ld.pld_name.txt

(** A case's name as it is stored, the same way. *)
let stored_case_name (cd : constructor_declaration) : string =
  Option.value (pinned_name cd.pcd_attributes) ~default:cd.pcd_name.txt

let ends_with_id name =
  let len = String.length name in
  len >= 3
  && name.[len - 1] = 'd'
  && name.[len - 2] = 'I'
  && (len = 2 || name.[len - 3] <> 'I')

(** Returns the singular form of a name ending in [Ids] by stripping the
    trailing [s] (e.g. [productIds] → [productId]). The caller is expected to
    have verified the input ends with [Ids]; this helper is intentionally
    narrow — no general English pluralization is implemented. *)
let drop_trailing_s name =
  let len = String.length name in
  if len > 0 && name.[len - 1] = 's' then String.sub name 0 (len - 1)
  else name

(* ── Store-name derivation for the uploadable family ──────────────────────
   A field typed [UploadableImage.t] / [UploadableFile.t] / [CaptionedImage.t]
   declares the store its value lives in by being named: the store is the field
   name, pluralised.

   This is the ONLY place a store name is derived. Everything downstream —
   the capability manifest, provisioning, the presign endpoints, the wipe
   tooling — reads the derived name off the schema the ppx wrote, so there is
   no second implementation to drift from this one. The rules mirror
   [Api_Naming.pluralize] / [singularize] in reventless-core, which is the
   framework's pluralisation elsewhere; if either side changes, change both. *)

let is_vowel c =
  match Char.lowercase_ascii c with
  | 'a' | 'e' | 'i' | 'o' | 'u' -> true
  | _ -> false

let ends_with_ci s suffix =
  let slen = String.length s and suflen = String.length suffix in
  slen >= suflen
  && String.lowercase_ascii (String.sub s (slen - suflen) suflen) = suffix

let drop_last s n = String.sub s 0 (String.length s - n)

let pluralize n =
  let len = String.length n in
  if len >= 2 && Char.lowercase_ascii n.[len - 1] = 'y' && not (is_vowel n.[len - 2])
  then drop_last n 1 ^ "ies"
  else if
    ends_with_ci n "s" || ends_with_ci n "x" || ends_with_ci n "z"
    || ends_with_ci n "ch" || ends_with_ci n "sh"
  then n ^ "es"
  else n ^ "s"

let singularize n =
  if ends_with_ci n "ies" then drop_last n 3 ^ "y"
  else if
    ends_with_ci n "ses" || ends_with_ci n "xes" || ends_with_ci n "zes"
    || ends_with_ci n "ches" || ends_with_ci n "shes"
  then drop_last n 2
  else if ends_with_ci n "s" then drop_last n 1
  else n

(* Pluralise through the singular stem so an already-plural field name is
   idempotent: [productImage] and [productImages] both derive [productImages].
   The array case needs this — a field holding many images is named plurally. *)
let canonical_plural n = pluralize (singularize n)

(* The form a [@plural("…")] or [@singular("…")] names, where the rule above is
   wrong: one identifier, starting with a capital when it names a view and with
   a lower-case letter when it names a store. *)
let get_name_value ~attr_name ~capital (attr : attribute) : string =
  let fail () =
    Location.raise_errorf ~loc:attr.attr_loc
      "@%s expects one name, e.g. @%s(\"%s\")" attr_name attr_name
      (match attr_name, capital with
       | "singular", _ -> "Status"
       | _, true -> "People"
       | _, false -> "addresses")
  in
  let ident_char = function 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' -> true | _ -> false in
  match get_string_payload attr with
  | None -> fail ()
  | Some s ->
    let first_ok =
      String.length s > 0
      && (match s.[0] with
          | 'A' .. 'Z' -> capital
          | 'a' .. 'z' -> not capital
          | _ -> false)
    in
    if not (first_ok && String.for_all ident_char s) then fail ();
    s

let get_plural_value ~capital attr = get_name_value ~attr_name:"plural" ~capital attr

(* [Ok store], or [Error reason] for a name whose plural this rule cannot state
   with confidence. Erroring is the point: a silently wrong derivation
   provisions a store nobody meant, and the field can always name its store
   explicitly instead. *)
let derive_store_name field =
  if String.length field < 2 then
    Error "a store name cannot be derived from a one-character field name"
  else if ends_with_ci field "ss" then
    Error
      (Printf.sprintf
         "%S ends in \"ss\", where singular and plural cannot be told apart"
         field)
  else Ok (canonical_plural field)

(* The store-declaring semantic types, by module name. [Some name] for a type
   expression that is one of them ([UploadableImage.t], or qualified as
   [Reventless.UploadableImage.t]); [None] for anything else.

   [CaptionedImage] is a record rather than a reference, and belongs here for
   the one reason that matters to this pass: it declares its store the same way,
   through a [forField] taking the derived name. The record's own marker sits on
   the record — not on the [ref] inside it — so a field reader finds the store
   through an array wrapper without looking a level deeper.

   Matched on the SPELLING of the type under an empty type-argument list, which
   is why none of these can be generic: an [Attachment.t<'ref>] would not match
   and would derive no store at all, in silence.

   Lives here rather than in [UploadableInference] so [StorageRefInference] can
   consult it — it must leave these fields alone, including the ones carrying an
   explicit [@storageRef] override, which the later pass consumes. *)
let uploadable_module_of_type (ct : core_type) : string option =
  let module_of = function
    | Ldot (Lident ("UploadableImage" | "UploadableFile" | "CaptionedImage" as m), "t") -> Some m
    (* Qualified through the package namespace. *)
    | Ldot (Ldot (_, ("UploadableImage" | "UploadableFile" | "CaptionedImage" as m)), "t") ->
      Some m
    | _ -> None
  in
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt; _ }, []) -> module_of txt
  | _ -> None

(* Every [type t = string] in reventless-spec's [semantic/]: a semantic whose
   field holds a string at runtime. A check written against the literal [string]
   keyword sees only the brand and refuses the field, which would make declaring
   a field's semantic cost it whatever that check gates. The types that are not
   strings are deliberately absent — [Money.t] is a record, [Duration.t] an int,
   [Percent.t] and [Bytes.t] floats.

   Hand-maintained, because the ppx has only the syntax: it cannot see through
   [type t = string], and guessing from the module name would admit [Money].
   Adding a transparent-string semantic means adding it here —
   [grep -l '^type t = string' reventless/spec/src/semantic/*.res] is the list.
   A value an extension or an app declares is not listed: its field says it
   is text with [@reventless.text], below.

   The flag says whether the module also exposes the [let schema] that sury-ppx
   resolves [X.t] to by convention. The four [false]s build their schema from a
   function instead ([forStore] / [forField] / [forCollection]) because it takes
   arguments, so a field of one of those types always carries an explicit
   [@s.matches] and there is no name a pass could derive. *)
let branded_string_modules = [
  "DateTime", true; "CalendarDate", true; "Email", true; "Phone", true;
  "Url", true; "Color", true; "FileRef", true; "ImageRef", true;
  "ReferenceCode", true; "Name", true; "PersonName", true; "LongText", true;
  "YearMonth", true; "Language", true;
  "MemberRef", false; "StorageRef", false;
  "UploadableFile", false; "UploadableImage", false ]

(* The attribute codegen writes on a field's type when the type is a declared
   value whose base is text: [@s.matches(SiteCode.schema) @reventless.text
   SiteCode.t]. The ppx reads one file, and the [Value.Make] that says the base
   is in another, so the field says it. *)
let declared_text_attr = "reventless.text"

let is_declared_text (ct : core_type) : bool =
  List.exists (fun (a : attribute) -> String.equal a.attr_name.txt declared_text_attr)
    ct.ptyp_attributes

(* The module name a [<Module>.t] type refers to, qualified or not: one of
   core's above, or a declared text value. *)
let branded_string_module (ct : core_type) : string option =
  let declared = is_declared_text ct in
  let module_of = function
    | Ldot (Lident m, "t")
    (* Qualified through the package namespace: [Reventless.DateTime.t]. *)
    | Ldot (Ldot (_, m), "t") when declared || List.mem_assoc m branded_string_modules -> Some m
    | _ -> None
  in
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt; _ }, []) -> module_of txt
  | _ -> None

(* Whether the field holds a string at runtime. The question a pass that never
   touches the field's schema asks — [@displayName] joins the values. *)
let is_branded_string_type (ct : core_type) : bool =
  branded_string_module ct <> None

(* Map a type's Longident to its sury schema binding, by sury-ppx convention:
   [t] -> [schema], [foo] -> [fooSchema], preserving any module prefix. *)
let schema_lident_of_type_lident (lid : Longident.t) : Longident.t option =
  let schema_name n = if String.equal n "t" then "schema" else n ^ "Schema" in
  match lid with
  | Lident n -> Some (Lident (schema_name n))
  | Ldot (p, n) -> Some (Ldot (p, schema_name n))
  | Lapply _ -> None

(* The schema binding a branded field resolves to, for a pass that has to
   *compose* onto it rather than replace it: [Reventless.Email.t] ->
   [Reventless.Email.schema]. The same convention [@offload] derives its inner
   schema by, held once. [None] for the four whose schema is a function call —
   there is no name to derive. *)
let branded_string_schema_lident (ct : core_type) : Longident.t option =
  match branded_string_module ct, ct.ptyp_desc with
  | Some m, Ptyp_constr ({ txt; _ }, [])
    when is_declared_text ct || List.assoc_opt m branded_string_modules = Some true ->
    schema_lident_of_type_lident txt
  | _ -> None

(* The identity module a [<M>Id.t] type names — [OrderId.t], or qualified
   [CatalogSpec.ProductId.t]. Syntactic only: the ppx cannot see that the module
   is an [Id.Make] application, so the shape stands in for it, and it is used only
   to choose which schema a field's marker composes onto. The key itself comes
   from the schema's metadata at runtime, never from this name. *)
let identity_module (ct : core_type) : Longident.t option =
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt = Ldot (m, "t"); _ }, []) ->
    let last = match m with
      | Lident n | Ldot (_, n) -> Some n
      | Lapply _ -> None
    in
    (match last with
     | Some n when ends_with_id n -> Some m
     | _ -> None)
  | _ -> None

(* [M.schema] for an identity-typed field: the schema [Id.Make] marked. *)
let identity_schema_expr ~loc (m : Longident.t) : expression =
  Ast_builder.Default.pexp_ident ~loc { txt = Ldot (m, "schema"); loc }

(* The key an identity has by convention, read off its module name
   ([CustomerId] -> [customerId]). Only for the sidecar, which has no schema to
   ask; the runtime reads the key [Id.Make] was given. *)
let conventional_identity_key (m : Longident.t) : string option =
  match m with
  | Lident n | Ldot (_, n) when String.length n > 0 ->
    Some (String.uncapitalize_ascii n)
  | _ -> None

(* [@s.matches(<fn>(<args>))] — the composing form every marker pass builds. *)
let s_matches_apply ~loc (fn : Longident.t) (args : (arg_label * expression) list) : attribute =
  let call =
    Ast_builder.Default.pexp_apply ~loc
      (Ast_builder.Default.pexp_ident ~loc { txt = fn; loc }) args
  in
  { attr_name = { txt = "s.matches"; loc };
    attr_payload = PStr [{ pstr_desc = Pstr_eval (call, []); pstr_loc = loc }];
    attr_loc = loc }

(* The element type of [array<X>], if the type is one. *)
let array_element (ct : core_type) : core_type option =
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt = Lident "array"; _ }, [ elem ]) -> Some elem
  | _ -> None

let strip_suffix s suffix =
  let slen = String.length s in
  let suflen = String.length suffix in
  if slen > suflen && String.sub s (slen - suflen) suflen = suffix then
    String.sub s 0 (slen - suflen)
  else
    s

(* Slice-layer suffixes: describe the category of a slice.
   Stripped everywhere, including inside slice folders. *)
let slice_layer_suffixes = [
  "View"; "Slice"; "Spec"; "_Versions"
]

(* Framework component suffixes: describe top-level architectural types.
   Only stripped when the file is NOT inside a slice folder.
   Inside a slice folder these can be part of the entity name (e.g. SyncPlugin).

   The underscored variants are tried first so post-Phase-3-rename files
   like [Products_ExtensionPoint.res] strip cleanly to ["Products"] instead
   of leaving a trailing underscore. *)
let top_level_only_suffixes = [
  "_ExtensionPointMapping";
  "_ExtensionPoint";
  "_ReadModel";
  "_Extension";
  "_Aggregate";
  "_Plugin";
  "ExtensionPointMapping";
  "ExtensionPoint";
  "ReadModel";
  "Decision";
  "Projections";
  "Projection";
  "Aggregate";
  "Plugin";
]

(* Slice bases that have been migrated to short DSL kind names. Each base
   maps a folder/filename segment to the implementation-kind name emitted as
   [<Kind>_GWT.Make]. Plan 01 unified Automation/InboundTranslation/
   OutboundTranslation onto short forms; Plan 02 (Phase 3b) added the
   StateChange → Decision and StateView → Projection redirects so all five
   slice families are uniform. Folder/filename segments still match on the
   short, plural, or [Slice]-suffixed forms for backwards compatibility. *)
let slice_base_to_kind = [
  ("Automation",          "Automation");
  ("InboundTranslation",  "InboundTranslation");
  ("OutboundTranslation", "OutboundTranslation");
  ("StateChange",         "Decision");
  ("StateView",           "Projection");
]

let known_slice_bases = List.map fst slice_base_to_kind

let ends_with_slice part =
  let len = String.length part in
  len >= 5 && String.sub part (len - 5) 5 = "Slice"

let ends_with_slices part =
  let len = String.length part in
  len >= 6 && String.sub part (len - 6) 6 = "Slices"

let is_slice_folder_segment part =
  ends_with_slice part || List.mem part known_slice_bases

(* Shared substring check — also used by GwtInference. *)
let contains_substring haystack needle =
  let hlen = String.length haystack in
  let nlen = String.length needle in
  if hlen < nlen then false
  else
    let rec check i =
      if i > hlen - nlen then false
      else if String.sub haystack i nlen = needle then true
      else check (i + 1)
    in
    check 0

(* Map a slice base to its emitted DSL kind name. Looks up the [base] in
   [slice_base_to_kind]; falls back to [base ^ "Slice"] for any future base
   that hasn't been registered yet (preserves the previous default). *)
let kind_for_base base =
  match List.assoc_opt base slice_base_to_kind with
  | Some k -> k
  | None -> base ^ "Slice"

(* Kind name for a given folder segment or filename stem, or None if the
   segment doesn't correspond to any DSL kind.

   Recognizes four spellings of every known slice base:
     "Foo", "Foos", "FooSlice", "FooSlices"
   The [slice_base_to_kind] table maps each base to its emitted kind name.

   Also recognizes the Aggregate-pattern architectural folders [Aggregate]
   and [ReadModel] (and their plurals) — they aren't slice bases but they
   are valid `tests/<Entity>/Aggregate|ReadModel/<Spec>_GWT.res` host
   folders, mapped to [Decision] (with the Aggregate-side functor) and
   [MultiSourceProjection] respectively. The functor-name selection that
   distinguishes [Make] from [MakeFromAggregate] happens later in
   [GwtInference] based on [is_in_aggregate_folder].

   Falls back to substring matching for non-slice kinds (Projection,
   Decision) and for filenames like "AutomationGwtTest" or
   "StateChangeSliceGwtTest" that bundle the kind with a test suffix.
   The StateChange* / StateView* substrings map to Decision / Projection —
   which is also what carries [StateViewStream] (and the older
   [StateViewSliceStream]), since the stream variant shares the DSL. *)
let dsl_kind_of_segment part : string option =
  if part = "Aggregate" || part = "Aggregates" then Some "Decision"
  else if part = "ReadModel" || part = "ReadModels"
          || part = "ReadModelStream" || part = "ReadModelStreams"
  then Some "MultiSourceProjection"
  (* ExtensionPoint mappings and Extension delegates both map to the Delegate
     GWT kind. Handled here (not via [slice_base_to_kind]) so they stay out of
     [known_slice_bases] — adding them there would flip [is_in_slice_folder]
     for [Extension/] / [ExtensionPoint/] folders and break the suffix-stripping
     in [filename_to_name]. ExtensionPoint is checked before Extension because
     the latter is a substring of the former. *)
  else if part = "ExtensionPoint" || part = "ExtensionPoints" then Some "Delegate"
  else if part = "Extension" || part = "Extensions" then Some "Delegate"
  else if part = "Delegate" || part = "Delegates" then Some "Delegate"
  (* Aggregate-style egress: a SideEffect.T module tested via the SideEffect
     GWT DSL. Same handling rationale as ExtensionPoint / Extension — kept out
     of [known_slice_bases] so [is_in_slice_folder] doesn't claim the folder
     and corrupt suffix-stripping. *)
  else if part = "SideEffect" || part = "SideEffects" then Some "SideEffect"
  (* Cross-slice / cross-plugin flow tests. The Flow kind is functor-less —
     GwtInference injects only `open Flow_GWT`. *)
  else if part = "Flow" || part = "Flows" then Some "Flow"
  else
  let try_base base =
    if part = base
       || part = base ^ "s"
       || part = base ^ "Slice"
       || part = base ^ "Slices"
    then Some (kind_for_base base)
    else None
  in
  let rec try_bases = function
    | [] -> None
    | b :: rest ->
      (match try_base b with
       | Some _ as k -> k
       | None -> try_bases rest)
  in
  match try_bases known_slice_bases with
  | Some _ as k -> k
  | None ->
    (* Substring fallback. Order matters: longer/more specific prefixes
       first so "OutboundTranslationSliceGwtTest" doesn't match the
       shorter "Translation" / "Automation" patterns. *)
    if contains_substring part "OutboundTranslation" then Some "OutboundTranslation"
    else if contains_substring part "InboundTranslation" then Some "InboundTranslation"
    else if contains_substring part "Automation" then Some "Automation"
    else if contains_substring part "StateChange" then Some "Decision"
    else if contains_substring part "StateView" then Some "Projection"
    else if contains_substring part "Projection" then Some "Projection"
    else if contains_substring part "Decision" then Some "Decision"
    (* The former kind word: kept recognizable so it is refused, not misread. *)
    else if contains_substring part "Behavior" then Some "Behavior"
    (* ExtensionPoint before Extension — the former contains the latter. Catches
       filename stems like "Products_ExtensionPointMapping" / "Orders_Extension". *)
    else if contains_substring part "ExtensionPoint" then Some "Delegate"
    else if contains_substring part "Extension" then Some "Delegate"
    else if contains_substring part "SideEffect" then Some "SideEffect"
    else if contains_substring part "Flow" then Some "Flow"
    else None

(* Derive the DSL Kind for a @@reventless.gwt file from its path.
   Scans folder segments innermost-first (closest-to-file wins) so a path
   like [tests/StateChange/Migrations/StateView/X_GWT.res] classifies as
   StateView rather than StateChange — the immediate folder is a better
   signal of a test's subject than an outer organizational ancestor.
   Falls back to the filename stem if no folder segment matches. *)
let derive_gwt_kind fname : string option =
  let dir_parts = String.split_on_char '/' (Filename.dirname fname) in
  let stem =
    let base = Filename.basename fname in
    match String.index_opt base '.' with
    | Some i -> String.sub base 0 i
    | None -> base
  in
  let from_folder =
    List.find_map dsl_kind_of_segment (List.rev dir_parts)
  in
  match from_folder with
  | Some _ as k -> k
  | None -> dsl_kind_of_segment stem

(* The body file a slice of these kinds is written in, beside its spec:
   [<Spec>_Automation] / [<Spec>_Translation]. The same suffixes the
   implementation PPX strips to find the spec. *)
let slice_body_suffixes = [
  ("Automation",          "_Automation");
  ("InboundTranslation",  "_Translation");
  ("OutboundTranslation", "_Translation");
]

let slice_body_suffix kind = List.assoc_opt kind slice_body_suffixes

(* GWT test filename suffixes — stripped to derive the external Spec module
   name from files with no local Spec binding. Order matters: longest match
   wins so "GwtTest" is tried before "Gwt". *)
let gwt_test_suffixes = ["_GWT"; "GwtTest"; "Gwt"]

(* Strip one of the GWT-test suffixes from the filename stem.
   Returns the Spec module name (the remainder), or None if the filename
   doesn't end in a recognized GWT suffix. *)
let spec_name_from_gwt_filename fname : string option =
  let stem =
    let base = Filename.basename fname in
    match String.index_opt base '.' with
    | Some i -> String.sub base 0 i
    | None -> base
  in
  let rec try_suffixes = function
    | [] -> None
    | s :: rest ->
      let stripped = strip_suffix stem s in
      if not (String.equal stripped stem) && String.length stripped > 0 then
        Some stripped
      else
        try_suffixes rest
  in
  try_suffixes gwt_test_suffixes

let is_in_slice_folder fname =
  let dir = Filename.dirname fname in
  let parts = String.split_on_char '/' dir in
  List.exists is_slice_folder_segment parts

(* Generic "is the file inside a folder named [segment]?" check used by the
   file-level Mappings/Extension/Task PPX kinds to disambiguate the target
   domain (Aggregate vs ReadModel) and the kind itself (Extension vs Task). *)
let is_in_folder fname segment =
  let dir_parts = String.split_on_char '/' (Filename.dirname fname) in
  List.exists (String.equal segment) dir_parts

(* "Is the file inside a folder whose name starts with [prefix]?" Used for
   read-model folders so a [ReadModelStream/] folder (the live-update variant)
   counts the same as [ReadModel/] — mirrors the [StateView] prefix approach in
   [is_stateview_filename] that lets [StateViewSliceStream/] match too. *)
let is_in_folder_prefix fname prefix =
  let plen = String.length prefix in
  let dir_parts = String.split_on_char '/' (Filename.dirname fname) in
  List.exists
    (fun part -> String.length part >= plen && String.sub part 0 plen = prefix)
    dir_parts

(* Every folder spelling denoting the slice kind [base]: the canonical short form
   the naming conventions use, its plural, and the older [Slice]-suffixed pair.
   Mirrors [ComponentKind.folderToKind] in reventless-spec — change both. *)
let slice_folder_spellings base =
  [base; base ^ "s"; base ^ "Slice"; base ^ "Slices"]

let is_in_slice_folder_named fname base =
  List.exists (is_in_folder fname) (slice_folder_spellings base)

(* StateView folders, including the stream variant that shares the kind's specs. *)
let is_in_stateview_folder fname =
  is_in_slice_folder_named fname "StateView"
  || List.exists (is_in_folder fname)
       ["StateViewStream"; "StateViewStreams";
        "StateViewSliceStream"; "StateViewSliceStreams"]

let is_in_aggregate_folder fname = is_in_folder fname "Aggregate"
let is_in_readmodel_folder fname = is_in_folder_prefix fname "ReadModel"
let is_in_extension_folder fname = is_in_folder fname "Extension"
let is_in_task_folder fname = is_in_folder fname "Task"
let is_in_automationslice_folder fname = is_in_slice_folder_named fname "Automation"

let filename_to_name fname =
  let base = Filename.basename fname in
  let without_ext = match String.index_opt base '.' with
    | Some i -> String.sub base 0 i
    | None -> base
  in
  let suffixes =
    if is_in_slice_folder fname then slice_layer_suffixes
    else slice_layer_suffixes @ top_level_only_suffixes
  in
  let rec try_suffixes name = function
    | [] -> name
    | suffix :: rest ->
      let stripped = strip_suffix name suffix in
      if not (String.equal stripped name) then stripped
      else try_suffixes name rest
  in
  try_suffixes without_ext suffixes

let is_extensionpointmapping_filename fname =
  let base = Filename.basename fname in
  let without_ext = match String.index_opt base '.' with
    | Some i -> String.sub base 0 i
    | None -> base
  in
  let sub = "ExtensionPointMapping" in
  let slen = String.length without_ext in
  let sublen = String.length sub in
  let rec check i =
    if i > slen - sublen then false
    else if String.sub without_ext i sublen = sub then true
    else check (i + 1)
  in
  slen >= sublen && check 0

(* True if the file is a ReadModel spec — either by filename (legacy
   `<Plural>ReadModel.res`) or by parent folder (post-Phase-3-3 layout
   `ReadModel/<Plural>.res`, where the spec drops the ReadModel suffix). *)
let is_readmodel_filename fname =
  let base = Filename.basename fname in
  let without_ext = match String.index_opt base '.' with
    | Some i -> String.sub base 0 i
    | None -> base
  in
  let sub = "ReadModel" in
  let slen = String.length without_ext in
  let sublen = String.length sub in
  let rec check i =
    if i > slen - sublen then false
    else if String.sub without_ext i sublen = sub then true
    else check (i + 1)
  in
  let in_filename = slen >= sublen && check 0 in
  let in_folder = is_in_folder_prefix fname "ReadModel" in
  in_filename || in_folder

let is_stateview_filename fname =
  let dir = Filename.dirname fname in
  let parts = String.split_on_char '/' dir in
  List.exists (fun part ->
    let len = String.length part in
    len >= 9 && String.sub part 0 9 = "StateView"
  ) parts

let has_type_binding name (str : structure) =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (_, type_decls) ->
      List.exists (fun (td : type_declaration) ->
        String.equal td.ptype_name.txt name
      ) type_decls
    | _ -> false
  ) str

let has_schema_state_type (str : structure) =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (_, type_decls) ->
      List.exists (fun (td : type_declaration) ->
        String.equal td.ptype_name.txt "state"
        && has_attr "schema" td.ptype_attributes
      ) type_decls
    | _ -> false
  ) str
