open Ppxlib

(** @sourceAddress / @userAgent / @sentAt / @pageLanguage field attributes — mark
    a command field the platform fills from the request it came in, and inject
    [@s.matches(Reventless.RequestOrigin.<fact>)].

    Surface:
    {[
      @sourceAddress givenFrom: string
      @userAgent givenWith?: string
      @sentAt givenAt?: Reventless.DateTime.t
      @pageLanguage shownIn?: Reventless.Language.t
    ]}

    Runs after {!IssuedInference}, for the reason that pass gives: a field that
    already resolved to a schema keeps it, wrapped in [RequestOrigin.mark]. Each
    fact takes the type of the value the platform fills it with (an address and
    a browser [string], a moment [DateTime.t], a language [Language.t]), optional
    or not: a marker on another type would fill a field with a value of the
    wrong kind. *)

(** The constructor of [RequestOrigin.fact] an attribute names. *)
let fact_of_attr (attr : attribute) =
  if String.equal attr.attr_name.txt "sourceAddress" then Some "SourceAddress"
  else if String.equal attr.attr_name.txt "userAgent" then Some "UserAgent"
  else if String.equal attr.attr_name.txt "sentAt" then Some "SentAt"
  else if String.equal attr.attr_name.txt "pageLanguage" then Some "PageLanguage"
  else None

(** The module whose [t] a field is typed by: [Reventless.DateTime.t] and
    [DateTime.t] are both [DateTime]. *)
let type_module (ct : core_type) =
  match ct.ptyp_desc with
  | Ptyp_constr ({ txt = Ldot (path, "t"); _ }, []) ->
    (match path with
     | Lident m | Ldot (_, m) -> Some m
     | _ -> None)
  | _ -> None

(** Whether a field's type is the one its fact is filled with, and its name for an error. *)
let fits fact (ct : core_type) =
  match fact with
  | "SentAt" -> (type_module ct = Some "DateTime", "Reventless.DateTime.t")
  | "PageLanguage" -> (type_module ct = Some "Language", "Reventless.Language.t")
  | _ -> (OwnerInference.is_string_type ct, "string")

let is_fact_attr (attr : attribute) = Option.is_some (fact_of_attr attr)

let origin_lident name = Ldot (Ldot (Lident "Reventless", "RequestOrigin"), name)

let transform_label_decl (ld : label_declaration) : label_declaration =
  match List.filter is_fact_attr ld.pld_attributes with
  | [] -> ld
  | _ :: _ :: _ ->
    Location.raise_errorf ~loc:ld.pld_loc
      "A field holds one fact of the request: mark it with one of @sourceAddress, @userAgent, \
       @sentAt and @pageLanguage."
  | [ attr ] ->
    let loc = ld.pld_loc in
    let name = attr.attr_name.txt in
    let ty = ld.pld_type in
    let fact = Option.get (fact_of_attr attr) in
    let ok, wanted = fits fact ty in
    if not ok then
      Location.raise_errorf ~loc
        "@%s marks a field the platform fills from the request, so the field must be typed \
         %s (write an optional one as %s?: %s)."
        name wanted ld.pld_name.txt wanted
    else
      let expr =
        match OwnerInference.existing_matches_expr ty.ptyp_attributes with
        | Some inner ->
          Ast_builder.Default.pexp_apply ~loc
            (Ast_builder.Default.pexp_ident ~loc { txt = origin_lident "mark"; loc })
            [ (Nolabel, inner)
            ; ( Nolabel
              , Ast_builder.Default.pexp_construct ~loc
                  { txt = origin_lident fact; loc }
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
