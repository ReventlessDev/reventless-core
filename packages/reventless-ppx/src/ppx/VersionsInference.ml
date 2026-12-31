open Ppxlib

(** [@@reventless.versions] — a [<Stem>_Versions.res] file beside a slice or an
    aggregate holds the old versions of its events:

    {[
      module ProductAdded = {
        module V2 = { @schema type event = ProductAdded({...}); let upcast = ... }
        module V1 = { @schema type event = ProductAdded({...}); let upcast = ... }
      }
    ]}

    One outer module per event type, named by its stored name; in it one module per
    old version, the newest first. Each version gains [module Next] (the version
    above, or the spec [<Stem>] after the highest) and [let version]; the field
    passes run inside it, as in a spec. At the end of the file [let versions] lists
    each event type's versions for [Reventless.EventVersions], each with the one
    typed function that leads straight to the current shape. An outer module may say
    [let current = N] where versions were given up, and the file [let corrected = N]
    when an upcast was corrected.

    Refused, naming the module: a missing number, a lower version above a higher
    one, a version without an [event] type or an [upcast], an [event] type with
    other than one case or whose case is stored under another name. *)

let attr_name = "reventless.versions"

let has_attr (str : structure) =
  List.exists (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_attribute a -> String.equal a.attr_name.txt attr_name
    | _ -> false) str

let strip_attr (str : structure) =
  List.filter (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_attribute a -> not (String.equal a.attr_name.txt attr_name)
    | _ -> true) str

let suffix = "_Versions"

(** The spec a versions file belongs to: its file name less [_Versions]. *)
let stem_of ~loc fname =
  let base = Filename.remove_extension (Filename.basename fname) in
  match Util.strip_suffix base suffix with
  | stem when stem <> base && stem <> "" -> stem
  | _ ->
    Location.raise_errorf ~loc
      "[reventless-ppx] @@reventless.versions belongs in <Spec>_Versions.res, beside the spec \
       whose events it holds the old versions of; this file is %s" base

let version_number name =
  if String.length name > 1 && name.[0] = 'V' then
    int_of_string_opt (String.sub name 1 (String.length name - 1))
  else None

let lid ~loc parts =
  match parts with
  | [] -> invalid_arg "lid"
  | first :: rest ->
    { txt = List.fold_left (fun acc p -> Ldot (acc, p)) (Lident first) rest; loc }

let ident ~loc parts = Ast_builder.Default.pexp_ident ~loc (lid ~loc parts)

let module_alias ~loc name target =
  Ast_builder.Default.pstr_module ~loc
    (Ast_builder.Default.module_binding ~loc ~name:{ txt = Some name; loc }
       ~expr:(Ast_builder.Default.pmod_ident ~loc (lid ~loc target)))

let let_ ~loc name expr =
  Ast_builder.Default.pstr_value ~loc Nonrecursive
    [ Ast_builder.Default.value_binding ~loc
        ~pat:(Ast_builder.Default.ppat_var ~loc { txt = name; loc }) ~expr ]

let binding_loc name (str : structure) =
  List.find_map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_value (_, vbs) ->
      List.find_map (fun (vb : value_binding) ->
        match vb.pvb_pat.ppat_desc with
        | Ppat_var { txt; _ } when txt = name -> Some vb.pvb_loc
        | _ -> None) vbs
    | _ -> None) str

let int_binding name (str : structure) =
  List.find_map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_value (_, vbs) ->
      List.find_map (fun (vb : value_binding) ->
        match vb.pvb_pat.ppat_desc, vb.pvb_expr.pexp_desc with
        | Ppat_var { txt; _ }, Pexp_constant (Pconst_integer (n, _)) when txt = name ->
          int_of_string_opt n
        | _ -> None) vbs
    | _ -> None) str

(** The cases of the version's [@schema type event], with their stored names. *)
let event_cases (str : structure) =
  List.find_map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_type (_, decls) ->
      List.find_map (fun (td : type_declaration) ->
        if String.equal td.ptype_name.txt "event" && Util.has_attr "schema" td.ptype_attributes
        then
          match td.ptype_kind with
          | Ptype_variant ctors -> Some (List.map Util.stored_case_name ctors)
          | _ -> Some []
        else None) decls
    | _ -> None) str

type version = { number : int; name : string; body : structure; loc : Location.t; upcast_loc : Location.t }

(* A ReScript function of one parameter: [Function$(fun ...)] with its arity. *)
let fun1 ~loc pat body =
  let fn = Ast_builder.Default.pexp_fun ~loc Nolabel None pat body in
  let arity =
    Ast_builder.Default.attribute ~loc ~name:{ txt = "res.arity"; loc }
      ~payload:(PStr [ Ast_builder.Default.pstr_eval ~loc (Ast_builder.Default.eint ~loc 1) [] ])
  in
  { (Ast_builder.Default.pexp_construct ~loc { txt = Lident "Function$"; loc } (Some fn)) with
    pexp_attributes = [ arity ] }

let apply ~loc fn args = Ast_builder.Default.pexp_apply ~loc fn args

(* The result of [upcast] typed as [Next.event], so a case the spec's event shares with
   its [consumedEvent] resolves to the event. *)
let rec typed_result ~loc ?(in_fun = false) (e : expression) : expression =
  match e.pexp_desc with
  | Pexp_construct ({ txt = Lident "Function$"; _ } as c, Some inner) ->
    { e with pexp_desc = Pexp_construct (c, Some (typed_result ~loc ~in_fun inner)) }
  | Pexp_fun (l, d, p, body) ->
    { e with pexp_desc = Pexp_fun (l, d, p, typed_result ~loc ~in_fun:true body) }
  (* An upcast named rather than written here keeps the type it was given. *)
  | _ when not in_fun -> e
  | _ ->
    Ast_builder.Default.pexp_constraint ~loc:e.pexp_loc e
      (Ast_builder.Default.ptyp_constr ~loc (lid ~loc [ "Next"; "event" ]) [])

let type_upcast ~loc (str : structure) : structure =
  List.map (fun (item : structure_item) ->
    match item.pstr_desc with
    | Pstr_value (rf, vbs) ->
      { item with
        pstr_desc =
          Pstr_value (rf, List.map (fun (vb : value_binding) ->
            match vb.pvb_pat.ppat_desc with
            | Ppat_var { txt = "upcast"; _ } -> { vb with pvb_expr = typed_result ~loc vb.pvb_expr }
            | _ -> vb) vbs) }
    | _ -> item) str

let event_module ~field_passes ~stem ~loc (event : string) (body : structure) =
  let versions =
    List.filter_map (fun (item : structure_item) ->
      match item.pstr_desc with
      | Pstr_module { pmb_name = { txt = Some name; _ }; pmb_expr = { pmod_desc = Pmod_structure b; _ }; pmb_loc; _ } ->
        (match version_number name with
         | Some number ->
           let upcast_loc =
             match binding_loc "upcast" b with
             | Some l -> l
             | None ->
               Location.raise_errorf ~loc:pmb_loc
                 "[reventless-ppx] %s.%s has no upcast: write how it becomes the next version, \
                  let upcast = (%s(...)) => Next.%s(...)" event name event event
           in
           (match event_cases b with
            | None ->
              Location.raise_errorf ~loc:pmb_loc
                "[reventless-ppx] %s.%s has no @schema type event: write the shape this version stored"
                event name
            | Some [ stored ] when String.equal stored event -> ()
            | Some [ stored ] ->
              Location.raise_errorf ~loc:pmb_loc
                "[reventless-ppx] %s.%s stores its event as %s, but the module is named for %s: \
                 a versions module is named by the event's stored name" event name stored event
            | Some _ ->
              Location.raise_errorf ~loc:pmb_loc
                "[reventless-ppx] %s.%s's event has other than one case: a version holds the one \
                 case it stored" event name);
           Some { number; name; body = b; loc = pmb_loc; upcast_loc }
         | None ->
           Location.raise_errorf ~loc:pmb_loc
             "[reventless-ppx] %s.%s is not a version: a versions module holds V1, V2, …, the newest first"
             event name)
      | Pstr_module { pmb_name = { txt = Some name; _ }; pmb_loc; _ } ->
        Location.raise_errorf ~loc:pmb_loc
          "[reventless-ppx] %s.%s is not a version: a versions module holds V1, V2, …" event name
      | _ -> None) body
  in
  if versions = [] then
    Location.raise_errorf ~loc "[reventless-ppx] %s holds no version: write V1, the shape it stored" event;
  (* The newest first, as a module sees only what stands above it. *)
  List.iteri (fun i v ->
    match List.nth_opt versions (i + 1) with
    | Some lower when lower.number >= v.number ->
      Location.raise_errorf ~loc:lower.loc
        "[reventless-ppx] %s.%s stands below %s: the newest version comes first" event lower.name v.name
    | _ -> ()) versions;
  let numbers = List.map (fun v -> v.number) versions in
  let highest = List.fold_left max 0 numbers and lowest = List.fold_left min max_int numbers in
  for n = lowest to highest do
    if not (List.mem n numbers) then
      Location.raise_errorf ~loc "[reventless-ppx] %s has no V%d between V%d and V%d" event n lowest highest
  done;
  if Util.has_let_binding "current" body && int_binding "current" body = None then
    Location.raise_errorf ~loc "[reventless-ppx] %s's current must be a whole number, written as one" event;
  let current =
    match int_binding "current" body with
    | Some c when c > highest -> c
    | Some c ->
      Location.raise_errorf ~loc "[reventless-ppx] %s says current = %d, but holds V%d" event c highest
    | None -> highest + 1
  in
  let next_of v =
    match List.find_opt (fun w -> w.number = v.number + 1) versions with
    | Some w -> [ w.name ]
    | None -> [ stem ]
  in
  let body =
    List.map (fun (item : structure_item) ->
      match item.pstr_desc with
      | Pstr_module ({ pmb_name = { txt = Some name; _ }; pmb_expr = { pmod_desc = Pmod_structure b; _ } as me; _ } as mb) ->
        (match List.find_opt (fun v -> v.name = name) versions with
         | Some v ->
           let iloc = me.pmod_loc in
           let b =
             module_alias ~loc:iloc "Next" (next_of v)
             :: let_ ~loc:iloc "version" (Ast_builder.Default.eint ~loc:iloc v.number)
             :: field_passes (type_upcast ~loc:iloc b)
           in
           { item with pstr_desc = Pstr_module { mb with pmb_expr = { me with pmod_desc = Pmod_structure b } } }
         | None -> item)
      | _ -> item) body
  in
  (body, versions, current)

(** The list entry for one event type: [EventVersions.ofVersions(...)] over each
    version's direct way to the current shape. *)
let entry ~loc ~stem ~in_aggregate ~corrected (event, versions, current) =
  let source =
    if in_aggregate then
      Ast_builder.Default.pexp_construct ~loc (lid ~loc [ "Reventless"; "EventVersions"; "Aggregate" ])
        (Some (ident ~loc [ stem; "name" ]))
    else Ast_builder.Default.pexp_construct ~loc (lid ~loc [ "Reventless"; "EventVersions"; "Slices" ]) None
  in
  let ascending = List.sort (fun a b -> compare a.number b.number) versions in
  let direct v =
    let loc = v.upcast_loc in
    let chain =
      List.filter (fun w -> w.number >= v.number) ascending
      |> List.fold_left (fun acc w ->
           apply ~loc (ident ~loc [ event; w.name; "upcast" ]) [ (Nolabel, acc) ])
           (ident ~loc [ "v" ])
    in
    apply ~loc (ident ~loc [ "Reventless"; "EventVersions"; "direct" ])
      [ (Labelled "eventType", Ast_builder.Default.estring ~loc event);
        (Labelled "version", Ast_builder.Default.eint ~loc v.number);
        (Labelled "from", ident ~loc [ event; v.name; "eventSchema" ]);
        (Labelled "to_", ident ~loc [ stem; "eventSchema" ]);
        (Nolabel, fun1 ~loc (Ast_builder.Default.ppat_var ~loc { txt = "v"; loc }) chain) ]
  in
  apply ~loc (ident ~loc [ "Reventless"; "EventVersions"; "ofVersions" ])
    ([ (Labelled "source", source);
       (Labelled "eventType", Ast_builder.Default.estring ~loc event);
       (Labelled "current", Ast_builder.Default.eint ~loc current) ]
     @ (if corrected then [ (Labelled "corrected", ident ~loc [ "corrected" ]) ] else [])
     @ [ (Nolabel, Ast_builder.Default.pexp_array ~loc (List.map direct ascending)) ])

let transform ~field_passes ~loc (str : structure) : structure =
  let fname = loc.loc_start.pos_fname in
  let stem = stem_of ~loc fname in
  let in_aggregate = Util.is_in_aggregate_folder fname in
  let str = strip_attr str in
  let corrected = Util.has_let_binding "corrected" str in
  let events = ref [] in
  let str =
    List.map (fun (item : structure_item) ->
      match item.pstr_desc with
      | Pstr_module ({ pmb_name = { txt = Some event; _ }; pmb_expr = { pmod_desc = Pmod_structure b; _ } as me; pmb_loc; _ } as mb) ->
        let body, versions, current = event_module ~field_passes ~stem ~loc:pmb_loc event b in
        events := !events @ [ (event, versions, current) ];
        { item with pstr_desc = Pstr_module { mb with pmb_expr = { me with pmod_desc = Pmod_structure body } } }
      | _ -> item) str
  in
  let list =
    Ast_builder.Default.pexp_array ~loc
      (List.map (entry ~loc ~stem ~in_aggregate ~corrected) !events)
  in
  let typed =
    Ast_builder.Default.pexp_constraint ~loc list
      (Ast_builder.Default.ptyp_constr ~loc (lid ~loc [ "array" ])
         [ Ast_builder.Default.ptyp_constr ~loc (lid ~loc [ "Reventless"; "EventVersions"; "t" ]) [] ])
  in
  str @ [ let_ ~loc "versions" typed ]
