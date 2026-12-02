open Ppxlib

(** @sourceAddress / @userAgent field attributes — mark a command field the
    platform fills from the request it came in, and inject
    [@s.matches(Reventless.RequestOrigin.<fact>)].

    Surface:
    {[
      @sourceAddress givenFrom: string
      @userAgent givenWith?: string
    ]}

    Runs after {!IssuedInference}, for the reason that pass gives: a field that
    already resolved to a schema keeps it, wrapped in [RequestOrigin.mark]. Only
    a [string] field may carry one ([f?: string] included): the platform fills
    it with text, and a marker on another type would fill a field with a value
    of the wrong kind. *)

(** The constructor of [RequestOrigin.fact] an attribute names. *)
let fact_of_attr (attr : attribute) =
  if String.equal attr.attr_name.txt "sourceAddress" then Some "SourceAddress"
  else if String.equal attr.attr_name.txt "userAgent" then Some "UserAgent"
  else None

let is_fact_attr (attr : attribute) = Option.is_some (fact_of_attr attr)

let origin_lident name = Ldot (Ldot (Lident "Reventless", "RequestOrigin"), name)

let transform_label_decl (ld : label_declaration) : label_declaration =
  match List.filter is_fact_attr ld.pld_attributes with
  | [] -> ld
  | _ :: _ :: _ ->
    Location.raise_errorf ~loc:ld.pld_loc
      "A field holds one fact of the request: mark it @sourceAddress or @userAgent, not both."
  | [ attr ] ->
    let loc = ld.pld_loc in
    let name = attr.attr_name.txt in
    let ty = ld.pld_type in
    if not (OwnerInference.is_string_type ty) then
      Location.raise_errorf ~loc
        "@%s marks a field the platform fills from the request, so the field must be typed \
         string (write an optional one as %s?: string)."
        name ld.pld_name.txt
    else
      let expr =
        match OwnerInference.existing_matches_expr ty.ptyp_attributes with
        | Some inner ->
          Ast_builder.Default.pexp_apply ~loc
            (Ast_builder.Default.pexp_ident ~loc { txt = origin_lident "mark"; loc })
            [ (Nolabel, inner)
            ; ( Nolabel
              , Ast_builder.Default.pexp_construct ~loc
                  { txt = origin_lident (Option.get (fact_of_attr attr)); loc }
                  None ) ]
        | None -> Ast_builder.Default.pexp_ident ~loc { txt = origin_lident name; loc }
      in
      { ld with
        pld_attributes = List.filter (fun a -> not (is_fact_attr a)) ld.pld_attributes
      ; pld_type = { ty with
                     ptyp_attributes =
                       OwnerInference.make_matches_attr ~loc expr
                       :: OwnerInference.strip_s_matches_attr ty.ptyp_attributes } }

let transform_type_decl (td : type_declaration) : type_declaration =
  match td.ptype_kind with
  | Ptype_record fields ->
    { td with ptype_kind = Ptype_record (List.map transform_label_decl fields) }
  | Ptype_variant constructors ->
    { td with
      ptype_kind =
        Ptype_variant
          (List.map (fun (cd : constructor_declaration) ->
             match cd.pcd_args with
             | Pcstr_record fields ->
               { cd with pcd_args = Pcstr_record (List.map transform_label_decl fields) }
             | _ -> cd)
             constructors) }
  | _ -> td

let transform_structure (str : structure) : structure =
  List.map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (rf, decls) ->
      { item with pstr_desc = Pstr_type (rf, List.map transform_type_decl decls) }
    | _ -> item
  ) str
