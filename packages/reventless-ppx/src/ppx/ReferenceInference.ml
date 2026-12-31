open Ppxlib

(** @ref field attribute — marks a string (or array<string>) field as a
    cross-entity reference and injects
    [@s.matches(Reventless.Reference.to_(...))] on the field's type expression.

    Surface:
    {[
      @ref("Customer") customerId: string
      @ref("Plugin.Customer") customerId: string
      @ref("Customer") customerIds: array<string>
    ]}

    This pass must run before [DcbTagInference.transform_structure] so the
    injected [@s.matches] attribute is seen by the auto-*Id tagger, which skips
    fields that already carry [@s.matches]. *)

let has_ref_field_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "ref"
  ) attrs

let strip_ref_field_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "ref")
  ) attrs

let has_no_dcb_tag_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "noDcbTag"
  ) attrs

(** Extracts [(entity, plugin_opt)] from [@ref("Entity")] or
    [@ref("Plugin.Entity")].  Returns [None] when the attribute has no
    string payload (bare [@ref] with no argument). *)
let get_ref_target (attrs : attributes) : (string * string option) option =
  let opt = List.find_opt (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "ref"
  ) attrs in
  match opt with
  | None -> None
  | Some attr ->
    (match attr.attr_payload with
     | PStr [{ pstr_desc =
                 Pstr_eval (
                   { pexp_desc = Pexp_constant (Pconst_string (s, _, _)); _ },
                   _); _ }] ->
       (match String.split_on_char '.' s with
        | [entity] -> Some (entity, None)
        | [plugin; entity] -> Some (entity, Some plugin)
        | _ -> None)
     | _ -> None)

let has_s_matches_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "s.matches"
  ) attrs

(** [productIds] / [orderIds] — plural [*Ids] field names whose auto-derived DCB
    tag key is the singularized stem, so they share a key with singular-named
    producers. Mirrors [DcbTagInference.ends_with_ids]. *)
let ends_with_ids name =
  let len = String.length name in
  len >= 4
  && name.[len - 1] = 's'
  && name.[len - 2] = 'd'
  && name.[len - 3] = 'I'

(** Builds [@s.matches(Reventless.Reference.to_(~plugin="P", ~key="k", "Entity"))]
    or [@s.matches(Reventless.Reference.to_("Entity"))], choosing
    [toWithoutDcbTag] when [@noDcbTag] is also present on the field. [key_opt]
    overrides the DCB tag key (used for plural [*Ids] array fields so they share
    a tag key with their singular-named producers); ignored when [no_dcb]. *)
let make_ref_matches_attr ~loc ~entity ~plugin_opt ~no_dcb ~key_opt =
  let fn_name = if no_dcb then "toWithoutDcbTag" else "to_" in
  let to_expr =
    Ast_builder.Default.pexp_ident ~loc
      { txt = Ldot (Ldot (Lident "Reventless", "Reference"), fn_name); loc }
  in
  let entity_arg = (Nolabel, Ast_builder.Default.estring ~loc entity) in
  let plugin_args =
    match plugin_opt with
    | None -> []
    | Some plugin -> [ (Labelled "plugin", Ast_builder.Default.estring ~loc plugin) ]
  in
  let key_args =
    match key_opt with
    | Some key when not no_dcb -> [ (Labelled "key", Ast_builder.Default.estring ~loc key) ]
    | _ -> []
  in
  let args = plugin_args @ key_args @ [entity_arg] in
  let call_expr = Ast_builder.Default.pexp_apply ~loc to_expr args in
  let payload =
    PStr [{ pstr_desc = Pstr_eval (call_expr, []); pstr_loc = loc }]
  in
  { attr_name  = { txt = "s.matches"; loc }
  ; attr_payload = payload
  ; attr_loc   = loc }

let is_string_type (ct : core_type) =
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt = Lident "string"; _ }, []) -> true
  | _ -> false

(** [@s.matches(Reventless.Reference.mark(M.schema, ~plugin="P", "Entity"))] for an
    identity-typed field: the reference composes onto the identity's schema and
    carries the identity on its target. The identity is the key, unless [key_opt]
    (a [@dcbTag("k")] beside the [@ref]) overrides it; ignored when [no_dcb]. *)
let identity_ref_attr ~loc ~entity ~plugin_opt ~no_dcb ~key_opt m =
  let fn = if no_dcb then "markWithoutDcbTag" else "mark" in
  let plugin_args = match plugin_opt with
    | None -> []
    | Some plugin -> [ (Labelled "plugin", Ast_builder.Default.estring ~loc plugin) ]
  in
  let key_args = match key_opt with
    | Some key when not no_dcb -> [ (Labelled "key", Ast_builder.Default.estring ~loc key) ]
    | _ -> []
  in
  Util.s_matches_apply ~loc
    (Ldot (Ldot (Lident "Reventless", "Reference"), fn))
    ((Nolabel, Util.identity_schema_expr ~loc m)
     :: plugin_args @ key_args @ [ (Nolabel, Ast_builder.Default.estring ~loc entity) ])

let transform_label_decl (ld : label_declaration) : label_declaration =
  if not (has_ref_field_attr ld.pld_attributes) then ld
  else begin
    let loc = ld.pld_loc in
    match get_ref_target ld.pld_attributes with
    | None ->
      Location.raise_errorf ~loc
        "@ref requires an entity argument: \
         @ref(\"EntityName\") or @ref(\"Plugin.Entity\")"
    | Some (entity, plugin_opt) ->
      let no_dcb     = has_no_dcb_tag_attr ld.pld_attributes in
      (* A [@dcbTag("k")] beside [@ref] is read here, because the explicit-tag pass
         runs later and skips a field that already carries [@s.matches]. Consumed
         either way: a bare [@dcbTag] adds nothing to a reference, which tags. *)
      let key_override = DcbTagInference.get_explicit_dcb_tag_key ld.pld_attributes in
      let clean_attrs =
        DcbTagInference.strip_explicit_dcb_tag_field_attr
          (strip_ref_field_attr ld.pld_attributes) in
      let identity_elem = match Util.array_element ld.pld_type with
        | Some elem -> Util.identity_module elem |> Option.map (fun m -> (elem, m))
        | None -> None
      in
      match Util.identity_module ld.pld_type, identity_elem with
      | Some m, _ when not (has_s_matches_attr ld.pld_type.ptyp_attributes) ->
        let attr = identity_ref_attr ~loc ~entity ~plugin_opt ~no_dcb ~key_opt:key_override m in
        { ld with pld_attributes = clean_attrs;
                  pld_type = { ld.pld_type with
                               ptyp_attributes = attr :: ld.pld_type.ptyp_attributes } }
      | None, Some (elem, m) when not (has_s_matches_attr elem.ptyp_attributes) ->
        let attr = identity_ref_attr ~loc ~entity ~plugin_opt ~no_dcb ~key_opt:key_override m in
        (match ld.pld_type.ptyp_desc with
         | Ptyp_constr (arr_lid, [ _ ]) ->
           let new_elem = { elem with ptyp_attributes = attr :: elem.ptyp_attributes } in
           { ld with pld_attributes = clean_attrs;
                     pld_type = { ld.pld_type with ptyp_desc = Ptyp_constr (arr_lid, [ new_elem ]) } }
         | _ -> ld)
      | _ ->
      if is_string_type ld.pld_type
         && not (has_s_matches_attr ld.pld_type.ptyp_attributes) then
        (* Scalar ref: the DCB tag key defaults to the field name, which already
           matches singular-named producers; only an explicit [@dcbTag("k")]
           overrides it. *)
        let attr = make_ref_matches_attr ~loc ~entity ~plugin_opt ~no_dcb ~key_opt:key_override in
        let new_type = { ld.pld_type with
                         ptyp_attributes = attr :: ld.pld_type.ptyp_attributes }
        in
        { ld with pld_attributes = clean_attrs; pld_type = new_type }
      else begin
        match ld.pld_type.ptyp_desc with
        | Ptyp_constr ({ txt = Lident "array"; _ } as arr_lid, [elem])
          when is_string_type elem
               && not (has_s_matches_attr elem.ptyp_attributes) ->
          (* Plural [*Ids] array ref: singularize the tag key (productIds →
             productId) so it shares a key with singular-named producer events,
             matching the un-reffed DcbTagInference path. *)
          let key_opt =
            match key_override with
            | Some _ -> key_override
            | None when ends_with_ids (Util.stored_field_name ld) ->
              Some (Util.drop_trailing_s (Util.stored_field_name ld))
            | None -> None
          in
          let attr = make_ref_matches_attr ~loc ~entity ~plugin_opt ~no_dcb ~key_opt in
          let new_elem =
            { elem with ptyp_attributes = attr :: elem.ptyp_attributes }
          in
          let new_type =
            { ld.pld_type with
              ptyp_desc = Ptyp_constr (arr_lid, [new_elem]) }
          in
          { ld with pld_attributes = clean_attrs; pld_type = new_type }
        | _ ->
          Location.raise_errorf ~loc:ld.pld_loc
            "@ref only supports string, array<string>, an identity (OrderId.t) and \
             an array of one"
      end
  end

let transform_constructor (cd : constructor_declaration)
  : constructor_declaration =
  match cd.pcd_args with
  | Pcstr_record fields ->
    let new_fields = List.map transform_label_decl fields in
    { cd with pcd_args = Pcstr_record new_fields }
  | _ -> cd

let transform_type_decl (td : type_declaration) : type_declaration =
  match td.ptype_kind with
  | Ptype_record fields ->
    let new_fields = List.map transform_label_decl fields in
    { td with ptype_kind = Ptype_record new_fields }
  | Ptype_variant constructors ->
    let new_ctors = List.map transform_constructor constructors in
    { td with ptype_kind = Ptype_variant new_ctors }
  | _ -> td

let transform_structure (str : structure) : structure =
  List.map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (rf, decls) ->
      let new_decls = List.map transform_type_decl decls in
      { item with pstr_desc = Pstr_type (rf, new_decls) }
    | _ -> item
  ) str
