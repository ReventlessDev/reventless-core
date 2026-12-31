open Ppxlib

(** Builds @s.matches(<ident>) on a type expression. *)
let s_matches_attr ~loc ident =
  let payload =
    PStr [{ pstr_desc =
              Pstr_eval (
                { pexp_desc = Pexp_ident { txt = ident; loc };
                  pexp_loc = loc;
                  pexp_loc_stack = [];
                  pexp_attributes = [] },
                []);
            pstr_loc = loc }]
  in
  { attr_name = { txt = "s.matches"; loc };
    attr_payload = payload;
    attr_loc = loc }

let dcb_tag_attr ~loc =
  s_matches_attr ~loc (Ldot (Ldot (Lident "Reventless", "DcbTag"), "string"))

let dcb_partition_attr ~loc =
  s_matches_attr ~loc (Ldot (Ldot (Lident "Reventless", "DcbTag"), "partition"))

let dcb_cross_partition_attr ~loc =
  s_matches_attr ~loc (Ldot (Ldot (Lident "Reventless", "DcbTag"), "crossPartition"))

(** Builds @s.matches(Reventless.DcbTag.stringForKey(~key="<key>")) on a type expression. *)
let dcb_tag_for_key_attr ~loc ~key =
  let dcb_tag_ident =
    { txt = Ldot (Ldot (Lident "Reventless", "DcbTag"), "stringForKey"); loc }
  in
  let key_arg = (Labelled "key", Ast_builder.Default.estring ~loc key) in
  let call_expr =
    { pexp_desc = Pexp_apply (
        { pexp_desc = Pexp_ident dcb_tag_ident;
          pexp_loc = loc; pexp_loc_stack = []; pexp_attributes = [] },
        [key_arg]);
      pexp_loc = loc;
      pexp_loc_stack = [];
      pexp_attributes = [] }
  in
  let payload = PStr [{ pstr_desc = Pstr_eval (call_expr, []); pstr_loc = loc }] in
  { attr_name = { txt = "s.matches"; loc };
    attr_payload = payload;
    attr_loc = loc }

let strip_s_matches_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "s.matches")
  ) attrs

(** [@s.matches(Reventless.DcbTag.<fn>(M.schema))] for an identity-typed field:
    the marker composes onto the identity's schema, so the field keeps its type
    and its tag key follows the identity. [~key] is [@dcbTag("k")]'s override. *)
let identity_tag_attr ~loc ?key fn m =
  let key_args = match key with
    | Some k -> [ (Labelled "key", Ast_builder.Default.estring ~loc k) ]
    | None -> []
  in
  Util.s_matches_apply ~loc
    (Ldot (Ldot (Lident "Reventless", "DcbTag"), fn))
    ((Nolabel, Util.identity_schema_expr ~loc m) :: key_args)

(** The [Reventless.Reference.*(...)] call inside a [@s.matches] that [@ref] left on
    a type, if there is one. A partition marker wraps it rather than replacing it,
    since the reference carries meaning of its own; any other [@s.matches] on the
    field is an auto-applied tag, which the marker replaces. *)
let reference_matches_expr (attrs : attributes) : expression option =
  List.find_map (fun (attr : attribute) ->
    if not (String.equal attr.attr_name.txt "s.matches") then None
    else match attr.attr_payload with
      | PStr [{ pstr_desc = Pstr_eval (
                  ({ pexp_desc = Pexp_apply (
                       { pexp_desc = Pexp_ident
                           { txt = Ldot (Ldot (Lident "Reventless", "Reference"), _); _ }; _ },
                       _); _ } as e), _); _ }] -> Some e
      | _ -> None
  ) attrs

(** [fn]'s marker for a type: [DcbTag.<fn>(<reference>)] when [@ref] put one there,
    else [default]. Either way it replaces every [@s.matches] the type carried. *)
let partition_marker ~loc fn (ct : core_type) default =
  let attr = match reference_matches_expr ct.ptyp_attributes with
    | Some inner ->
      Util.s_matches_apply ~loc
        (Ldot (Ldot (Lident "Reventless", "DcbTag"), fn)) [ (Nolabel, inner) ]
    | None -> default
  in
  { ct with ptyp_attributes = attr :: strip_s_matches_attr ct.ptyp_attributes }

(** The identity module of an [array<<M>Id.t>] field's element. *)
let array_identity (ct : core_type) =
  match Util.array_element ct with
  | Some elem -> Util.identity_module elem |> Option.map (fun m -> (elem, m))
  | None -> None

(** Puts [attr] on an array field's element type, replacing any [@s.matches]. *)
let with_elem_attr (ld : label_declaration) (elem : core_type) attr =
  match ld.pld_type.ptyp_desc with
  | Ptyp_constr (arr_lid, [ _ ]) ->
    let new_elem = { elem with ptyp_attributes = attr :: strip_s_matches_attr elem.ptyp_attributes } in
    { ld with pld_type = { ld.pld_type with ptyp_desc = Ptyp_constr (arr_lid, [ new_elem ]) } }
  | _ -> ld

let ends_with_ids name =
  let len = String.length name in
  len >= 4
  && name.[len - 1] = 's'
  && name.[len - 2] = 'd'
  && name.[len - 3] = 'I'

let has_s_matches_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "s.matches"
  ) attrs

(** @partitionTag — marks field as the DcbTag.partition key. *)
let has_partition_tag_field_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "partitionTag"
  ) attrs

let strip_partition_tag_field_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "partitionTag")
  ) attrs

(** @crossPartition — marks a field as a DcbTag.crossPartition (secondary-tag
    read scope). No payload, mirroring @partitionTag. *)
let has_cross_partition_field_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "crossPartition"
  ) attrs

let strip_cross_partition_field_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "crossPartition")
  ) attrs

(** @noDcbTag — suppresses auto-tagging on *Id fields that are not DCB keys.
    @noTag is the deprecated predecessor; using it raises a compile error. *)
let has_no_tag_field_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "noDcbTag"
  ) attrs

let strip_no_tag_field_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "noDcbTag")
  ) attrs

(** Raise a deprecation error if @noTag (old name) is used. *)
let check_deprecated_no_tag (str : structure) : unit =
  List.iter (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (_, decls) ->
      List.iter (fun (td : type_declaration) ->
        (match td.ptype_kind with
         | Ptype_variant ctors ->
           List.iter (fun (c : constructor_declaration) ->
             (match c.pcd_args with
              | Pcstr_record lds ->
                List.iter (fun (ld : label_declaration) ->
                  if List.exists (fun (a : attribute) -> String.equal a.attr_name.txt "noTag") ld.pld_attributes then
                    Location.raise_errorf ~loc:ld.pld_loc
                      "@noTag was renamed to @noDcbTag. Please update this annotation."
                ) lds
              | _ -> ())
           ) ctors
         | _ -> ())
      ) decls
    | _ -> ()
  ) str

(** @dcbTag — explicit opt-in DCB tag for fields that don't follow *Id naming.
    Optional string payload [@dcbTag("explicitKey")] overrides the tag key. *)
let has_explicit_dcb_tag_field_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "dcbTag"
  ) attrs

(** Returns [Some "explicitKey"] when [@dcbTag("explicitKey")] is present, [None] otherwise. *)
let get_explicit_dcb_tag_key (attrs : attributes) : string option =
  match List.find_opt (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "dcbTag"
  ) attrs with
  | Some attr -> Util.get_string_payload attr
  | None -> None

let strip_explicit_dcb_tag_field_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "dcbTag")
  ) attrs

let is_string_type (ct : core_type) =
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt = Lident "string"; _ }, []) -> true
  | _ -> false

(** Auto-tag pass: only runs in dcbTags-enabled files.
    Skips fields handled by the explicit annotation passes. *)
let transform_label_decl ~loc (ld : label_declaration) =
  if has_partition_tag_field_attr ld.pld_attributes
     || has_cross_partition_field_attr ld.pld_attributes
     || has_no_tag_field_attr ld.pld_attributes
     || has_explicit_dcb_tag_field_attr ld.pld_attributes then ld
  (* A typed id is tagged whatever it is called: the type is the declaration. *)
  else if Util.identity_module ld.pld_type <> None then
    if has_s_matches_attr ld.pld_type.ptyp_attributes then ld
    else
      let m = Option.get (Util.identity_module ld.pld_type) in
      { ld with pld_type = { ld.pld_type with
                             ptyp_attributes =
                               identity_tag_attr ~loc "mark" m :: ld.pld_type.ptyp_attributes } }
  else if array_identity ld.pld_type <> None then
    let (elem, m) = Option.get (array_identity ld.pld_type) in
    if has_s_matches_attr elem.ptyp_attributes then ld
    else with_elem_attr ld elem (identity_tag_attr ~loc "mark" m)
  else if Util.ends_with_id (Util.stored_field_name ld)
     && is_string_type ld.pld_type
     && not (has_s_matches_attr ld.pld_type.ptyp_attributes) then
    let attr = dcb_tag_attr ~loc in
    let new_type = { ld.pld_type with
                     ptyp_attributes = attr :: ld.pld_type.ptyp_attributes } in
    { ld with pld_type = new_type }
  else if Util.ends_with_id (Util.stored_field_name ld)
       || ends_with_ids (Util.stored_field_name ld) then
    (* *Id: array<string> → annotate inner element with bare DcbTag.string
       *Ids: array<string> → annotate inner element with DcbTag.stringForKey(~key="<name minus s>"),
       so plural-named fields share a tag key with their singular-named producers *)
    (match ld.pld_type.ptyp_desc with
     | Ptyp_constr ({ txt = Lident "array"; _ } as arr_lid, [elem])
       when (match elem.ptyp_desc with
             | Ptyp_constr ({ txt = Lident "string"; _ }, []) -> true
             | _ -> false)
            && not (has_s_matches_attr elem.ptyp_attributes) ->
       let attr =
         if ends_with_ids (Util.stored_field_name ld) then
           dcb_tag_for_key_attr ~loc ~key:(Util.drop_trailing_s (Util.stored_field_name ld))
         else
           dcb_tag_attr ~loc
       in
       let new_elem = { elem with ptyp_attributes = attr :: elem.ptyp_attributes } in
       let new_type = { ld.pld_type with ptyp_desc = Ptyp_constr (arr_lid, [new_elem]) } in
       { ld with pld_type = new_type }
     | _ -> ld)
  else
    ld

let transform_constructor ~loc (cd : constructor_declaration) =
  match cd.pcd_args with
  | Pcstr_record fields ->
    let new_fields = List.map (transform_label_decl ~loc) fields in
    { cd with pcd_args = Pcstr_record new_fields }
  | _ -> cd

let transform_type_decl ~loc (td : type_declaration) =
  if not (Util.has_attr "schema" td.ptype_attributes) then td
  else
    match td.ptype_kind with
    | Ptype_variant constructors ->
      let new_ctors = List.map (transform_constructor ~loc) constructors in
      { td with ptype_kind = Ptype_variant new_ctors }
    | _ -> td

let transform_structure ~loc (str : structure) : structure =
  List.map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (rf, decls) ->
      let new_decls = List.map (transform_type_decl ~loc) decls in
      { item with pstr_desc = Pstr_type (rf, new_decls) }
    | _ -> item
  ) str

(* ── Shared walker for unconditional explicit-annotation passes ── *)

let map_schema_fields (f : label_declaration -> label_declaration)
    (str : structure) : structure =
  List.map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (rf, decls) ->
      let new_decls = List.map (fun (td : type_declaration) ->
        if not (Util.has_attr "schema" td.ptype_attributes) then td
        else
          match td.ptype_kind with
          | Ptype_variant constructors ->
            let new_ctors = List.map (fun (cd : constructor_declaration) ->
              match cd.pcd_args with
              | Pcstr_record fields ->
                { cd with pcd_args = Pcstr_record (List.map f fields) }
              | _ -> cd
            ) constructors in
            { td with ptype_kind = Ptype_variant new_ctors }
          | _ -> td
      ) decls in
      { item with pstr_desc = Pstr_type (rf, new_decls) }
    | _ -> item
  ) str

(** @partitionTag → @s.matches(Reventless.DcbTag.partition). Runs unconditionally.
    Replaces an auto-applied @s.matches (e.g. DcbTag.string), so @partitionTag works
    on *Id fields in slice folders, but wraps a @ref's reference instead. *)
let transform_partition_tags ~loc (str : structure) : structure =
  map_schema_fields (fun ld ->
    match Util.identity_module ld.pld_type with
    | Some m when has_partition_tag_field_attr ld.pld_attributes ->
      { ld with
        pld_type = partition_marker ~loc "markPartition" ld.pld_type
                     (identity_tag_attr ~loc "markPartition" m);
        pld_attributes = strip_partition_tag_field_attr ld.pld_attributes }
    | _ ->
    (* A semantic string ([ReferenceCode.t], [Email.t]): the marker goes onto the
       schema its type names, so the field keeps its meaning. Left alone, the
       attribute was dropped and the partition was inferred from other fields. *)
    if has_partition_tag_field_attr ld.pld_attributes
       && Util.branded_string_schema_lident ld.pld_type <> None then
      let lid = Option.get (Util.branded_string_schema_lident ld.pld_type) in
      { ld with
        pld_type = partition_marker ~loc "markPartition" ld.pld_type
                     (Util.s_matches_apply ~loc
                        (Ldot (Ldot (Lident "Reventless", "DcbTag"), "markPartition"))
                        [ (Nolabel, Ast_builder.Default.pexp_ident ~loc { txt = lid; loc }) ]);
        pld_attributes = strip_partition_tag_field_attr ld.pld_attributes }
    else if has_partition_tag_field_attr ld.pld_attributes
       && is_string_type ld.pld_type then
      { ld with
        pld_type = partition_marker ~loc "markPartition" ld.pld_type (dcb_partition_attr ~loc);
        pld_attributes = strip_partition_tag_field_attr ld.pld_attributes }
    else ld
  ) str

(** @crossPartition → @s.matches(Reventless.DcbTag.crossPartition) on string
    fields, or on the inner element type of [array<string>] fields. No payload
    (mirrors @partitionTag), and it replaces or wraps an existing @s.matches the
    same way. Runs unconditionally, after transform_partition_tags. *)
let transform_cross_partition_tags ~loc (str : structure) : structure =
  map_schema_fields (fun ld ->
    if not (has_cross_partition_field_attr ld.pld_attributes) then ld
    else if Util.identity_module ld.pld_type <> None then
      let m = Option.get (Util.identity_module ld.pld_type) in
      { ld with
        pld_type = partition_marker ~loc "markCrossPartition" ld.pld_type
                     (identity_tag_attr ~loc "markCrossPartition" m);
        pld_attributes = strip_cross_partition_field_attr ld.pld_attributes }
    else if array_identity ld.pld_type <> None then
      let (elem, m) = Option.get (array_identity ld.pld_type) in
      let new_elem = partition_marker ~loc "markCrossPartition" elem
                       (identity_tag_attr ~loc "markCrossPartition" m) in
      (match ld.pld_type.ptyp_desc with
       | Ptyp_constr (arr_lid, [ _ ]) ->
         { ld with
           pld_type = { ld.pld_type with ptyp_desc = Ptyp_constr (arr_lid, [ new_elem ]) };
           pld_attributes = strip_cross_partition_field_attr ld.pld_attributes }
       | _ -> ld)
    (* A semantic string ([ReferenceCode.t], [Email.t]): the marker goes onto the
       schema its type names, so the field keeps its meaning. Left alone, the
       attribute was dropped and the read stayed within one partition. *)
    else if Util.branded_string_schema_lident ld.pld_type <> None then
      let lid = Option.get (Util.branded_string_schema_lident ld.pld_type) in
      { ld with
        pld_type = partition_marker ~loc "markCrossPartition" ld.pld_type
                     (Util.s_matches_apply ~loc
                        (Ldot (Ldot (Lident "Reventless", "DcbTag"), "markCrossPartition"))
                        [ (Nolabel, Ast_builder.Default.pexp_ident ~loc { txt = lid; loc }) ]);
        pld_attributes = strip_cross_partition_field_attr ld.pld_attributes }
    else if is_string_type ld.pld_type then
      { ld with
        pld_type = partition_marker ~loc "markCrossPartition" ld.pld_type
                     (dcb_cross_partition_attr ~loc);
        pld_attributes = strip_cross_partition_field_attr ld.pld_attributes }
    else
      match ld.pld_type.ptyp_desc with
      | Ptyp_constr ({ txt = Lident "array"; _ } as arr_lid, [elem])
        when (match elem.ptyp_desc with
              | Ptyp_constr ({ txt = Lident "string"; _ }, []) -> true
              | _ -> false) ->
        let new_elem = partition_marker ~loc "markCrossPartition" elem
                         (dcb_cross_partition_attr ~loc) in
        let new_type = { ld.pld_type with ptyp_desc = Ptyp_constr (arr_lid, [new_elem]) } in
        { ld with
          pld_type = new_type;
          pld_attributes = strip_cross_partition_field_attr ld.pld_attributes }
      | _ -> ld
  ) str

(** Builds the attribute injected by [@dcbTag] / [@dcbTag("explicitKey")]:
    [DcbTag.declared] when no payload, [DcbTag.declaredForKey(~key=...)] otherwise.
    Marked as declared so a command keeps the tag in its decision query even where
    the slice would otherwise treat the key as payload. *)
let dcb_explicit_tag_attr ~loc ~key_override =
  match key_override with
  | Some key ->
    Util.s_matches_apply ~loc
      (Ldot (Ldot (Lident "Reventless", "DcbTag"), "declaredForKey"))
      [ (Labelled "key", Ast_builder.Default.estring ~loc key) ]
  | None -> s_matches_attr ~loc (Ldot (Ldot (Lident "Reventless", "DcbTag"), "declared"))

(** @dcbTag → @s.matches(Reventless.DcbTag.declared) on string fields, or on the inner
    element type of [array<string>] fields. With a string payload [@dcbTag("key")] the
    emitted attribute uses [DcbTag.declaredForKey(~key="key")]. Runs unconditionally. *)
let transform_explicit_dcb_tags ~loc (str : structure) : structure =
  map_schema_fields (fun ld ->
    if not (has_explicit_dcb_tag_field_attr ld.pld_attributes) then ld
    else
      let key_override = get_explicit_dcb_tag_key ld.pld_attributes in
      let attr = dcb_explicit_tag_attr ~loc ~key_override in
      let identity_fn = match key_override with Some _ -> "markDeclaredForKey" | None -> "markDeclared" in
      let clean = strip_explicit_dcb_tag_field_attr ld.pld_attributes in
      match Util.identity_module ld.pld_type, array_identity ld.pld_type with
      | Some m, _ when not (has_s_matches_attr ld.pld_type.ptyp_attributes) ->
        { ld with
          pld_type = { ld.pld_type with
                       ptyp_attributes = identity_tag_attr ~loc ?key:key_override identity_fn m
                                         :: ld.pld_type.ptyp_attributes };
          pld_attributes = clean }
      | None, Some (elem, m) when not (has_s_matches_attr elem.ptyp_attributes) ->
        { (with_elem_attr ld elem (identity_tag_attr ~loc ?key:key_override identity_fn m)) with
          pld_attributes = clean }
      (* A semantic string ([ReferenceCode.t], [Email.t]): the tag goes onto the
         schema its type names, so the field keeps its meaning. Left alone, the
         attribute stayed on the field and nothing was tagged. *)
      | None, None
        when Util.branded_string_schema_lident ld.pld_type <> None
             && not (has_s_matches_attr ld.pld_type.ptyp_attributes) ->
        let lid = Option.get (Util.branded_string_schema_lident ld.pld_type) in
        let key_args = match key_override with
          | Some k -> [ (Labelled "key", Ast_builder.Default.estring ~loc k) ]
          | None -> []
        in
        { ld with
          pld_type = { ld.pld_type with
                       ptyp_attributes =
                         Util.s_matches_apply ~loc
                           (Ldot (Ldot (Lident "Reventless", "DcbTag"), identity_fn))
                           ((Nolabel, Ast_builder.Default.pexp_ident ~loc { txt = lid; loc })
                            :: key_args)
                         :: ld.pld_type.ptyp_attributes };
          pld_attributes = clean }
      | _ ->
      if is_string_type ld.pld_type
         && not (has_s_matches_attr ld.pld_type.ptyp_attributes) then
        { ld with
          pld_type = { ld.pld_type with
                       ptyp_attributes = attr :: ld.pld_type.ptyp_attributes };
          pld_attributes = strip_explicit_dcb_tag_field_attr ld.pld_attributes }
      else
        match ld.pld_type.ptyp_desc with
        | Ptyp_constr ({ txt = Lident "array"; _ } as arr_lid, [elem])
          when (match elem.ptyp_desc with
                | Ptyp_constr ({ txt = Lident "string"; _ }, []) -> true
                | _ -> false)
               && not (has_s_matches_attr elem.ptyp_attributes) ->
          let new_elem = { elem with ptyp_attributes = attr :: elem.ptyp_attributes } in
          let new_type = { ld.pld_type with ptyp_desc = Ptyp_constr (arr_lid, [new_elem]) } in
          { ld with
            pld_type = new_type;
            pld_attributes = strip_explicit_dcb_tag_field_attr ld.pld_attributes }
        | _ -> ld
  ) str

(** @noDcbTag — strips the field attribute, leaving the type untouched. Runs unconditionally. *)
let strip_no_tag_attrs (str : structure) : structure =
  map_schema_fields (fun ld ->
    if has_no_tag_field_attr ld.pld_attributes then
      { ld with pld_attributes = strip_no_tag_field_attr ld.pld_attributes }
    else ld
  ) str

(* ── @compositePartitionTag pass ── *)

(** Returns true if the field has a @compositePartitionTag attribute. *)
let has_composite_partition_tag_field_attr (attrs : attributes) =
  List.exists (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "compositePartitionTag"
  ) attrs

(** Extracts the separator string from @compositePartitionTag("sep"); defaults to "/". *)
let get_composite_sep (attrs : attributes) =
  let opt = List.find_opt (fun (attr : attribute) ->
    String.equal attr.attr_name.txt "compositePartitionTag"
  ) attrs in
  match opt with
  | None -> "/"
  | Some attr ->
    (match attr.attr_payload with
     | PStr [{ pstr_desc = Pstr_eval ({pexp_desc = Pexp_constant (Pconst_string (s, _, _)); _}, _); _ }] -> s
     | _ -> "/")

let strip_composite_partition_tag_field_attr (attrs : attributes) =
  List.filter (fun (attr : attribute) ->
    not (String.equal attr.attr_name.txt "compositePartitionTag")
  ) attrs

(** Builds @s.matches(Reventless.DcbTag.compositePartitionMember(~position=N, ~sep="S")). *)
let dcb_composite_member_attr ~loc ~position ~sep =
  let dcb_tag_ident = { txt = Ldot (Ldot (Lident "Reventless", "DcbTag"), "compositePartitionMember"); loc } in
  let pos_arg =
    ( Labelled "position",
      Ast_builder.Default.eint ~loc position )
  in
  let sep_arg =
    ( Labelled "sep",
      Ast_builder.Default.estring ~loc sep )
  in
  let call_expr = {
    pexp_desc = Pexp_apply (
      { pexp_desc = Pexp_ident dcb_tag_ident;
        pexp_loc = loc; pexp_loc_stack = []; pexp_attributes = [] },
      [pos_arg; sep_arg]
    );
    pexp_loc = loc;
    pexp_loc_stack = [];
    pexp_attributes = [];
  } in
  let payload = PStr [{ pstr_desc = Pstr_eval (call_expr, []); pstr_loc = loc }] in
  { attr_name = { txt = "s.matches"; loc };
    attr_payload = payload;
    attr_loc = loc }

(** @compositePartitionTag pass.
    Must run after transform_partition_tags to avoid double-transformation.
    Uses a variant-aware walker so position assignment can see all annotated
    fields within a constructor before transforming any of them. *)
let transform_composite_partition_tags ~loc (str : structure) : structure =
  List.map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (rf, decls) ->
      let new_decls = List.map (fun (td : type_declaration) ->
        if not (Util.has_attr "schema" td.ptype_attributes) then td
        else
          match td.ptype_kind with
          | Ptype_variant constructors ->
            let new_ctors = List.map (fun (cd : constructor_declaration) ->
              match cd.pcd_args with
              | Pcstr_record fields ->
                (* Collect indices of fields annotated with @compositePartitionTag *)
                List.iter (fun (ld : label_declaration) ->
                  if has_composite_partition_tag_field_attr ld.pld_attributes
                     && Util.identity_module ld.pld_type <> None then
                    Location.raise_errorf ~loc:ld.pld_loc
                      "@compositePartitionTag members are plain strings: a member is \
                       one segment of a joined key, not an entity's id. Declare '%s' \
                       as string."
                      ld.pld_name.txt
                ) fields;
                let composite_indices =
                  List.mapi (fun i ld ->
                    if has_composite_partition_tag_field_attr ld.pld_attributes
                       && is_string_type ld.pld_type
                    then Some i
                    else None
                  ) fields
                  |> List.filter_map (fun x -> x)
                in
                if composite_indices = [] then cd
                else begin
                  (* Assign position 0..K-1 in declaration order *)
                  let position_map = List.mapi (fun k idx -> (idx, k)) composite_indices in
                  let new_fields = List.mapi (fun i ld ->
                    match List.assoc_opt i position_map with
                    | None -> ld
                    | Some position ->
                      let sep = get_composite_sep ld.pld_attributes in
                      let composite_attr = dcb_composite_member_attr ~loc ~position ~sep in
                      { ld with
                        pld_type = { ld.pld_type with
                                     ptyp_attributes =
                                       composite_attr :: strip_s_matches_attr ld.pld_type.ptyp_attributes };
                        pld_attributes = strip_composite_partition_tag_field_attr ld.pld_attributes }
                  ) fields in
                  { cd with pcd_args = Pcstr_record new_fields }
                end
              | _ -> cd
            ) constructors in
            { td with ptype_kind = Ptype_variant new_ctors }
          | _ -> td
      ) decls in
      { item with pstr_desc = Pstr_type (rf, new_decls) }
    | _ -> item
  ) str
