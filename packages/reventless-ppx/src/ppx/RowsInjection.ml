(* An automation may keep an item open until a time ([openUntil]) and work through a
   view's rows ([module Rows], [rowsWhere], [processRows]). One written without them
   gets [let openUntil = _ => None] and [let worksThrough = None]; one that works
   through rows gets [worksThrough] built from them, and a [process] that sends
   nothing, since an automation gives [process] or [processRows], never both. *)

open Ppxlib

let lid ~loc parts =
  let rec go = function
    | [] -> assert false
    | [ x ] -> Lident x
    | x :: rest -> Ldot (go rest, x)
  in
  { txt = go (List.rev parts); loc }

let binding_loc name (str : structure) =
  List.find_map
    (fun (item : structure_item) ->
      match item.pstr_desc with
      | Pstr_value (_, vbs) ->
        List.find_map
          (fun vb ->
            match vb.pvb_pat.ppat_desc with
            | Ppat_var { txt; _ } when txt = name -> Some vb.pvb_loc
            | _ -> None)
          vbs
      | _ -> None)
    str

(* A ReScript function of [n] parameters: [Function$(fun ...)] with its arity. *)
let uncurried ~loc n fn =
  let arity =
    Ast_builder.Default.attribute ~loc ~name:{ txt = "res.arity"; loc }
      ~payload:(PStr [ Ast_builder.Default.pstr_eval ~loc (Ast_builder.Default.eint ~loc n) [] ])
  in
  { (Ast_builder.Default.pexp_construct ~loc { txt = Lident "Function$"; loc } (Some fn)) with
    pexp_attributes = [ arity ] }

let let_ ~loc name expr =
  let pat = Ast_builder.Default.ppat_var ~loc { txt = name; loc } in
  Ast_builder.Default.pstr_value ~loc Nonrecursive [ Ast_builder.Default.value_binding ~loc ~pat ~expr ]

let none ~loc = Ast_builder.Default.pexp_construct ~loc { txt = Lident "None"; loc } None

(* let openUntil = _ => None *)
let gen_open_until ~loc =
  let fn = Ast_builder.Default.pexp_fun ~loc Nolabel None (Ast_builder.Default.ppat_any ~loc) (none ~loc) in
  let_ ~loc "openUntil" (uncurried ~loc 1 fn)

(* let process = (_, _, ~now as _) => None *)
let gen_process_stub ~loc =
  let any = Ast_builder.Default.ppat_any ~loc in
  let fn =
    Ast_builder.Default.pexp_fun ~loc Nolabel None any
      (Ast_builder.Default.pexp_fun ~loc Nolabel None any
         (Ast_builder.Default.pexp_fun ~loc (Labelled "now") None any (none ~loc)))
  in
  let_ ~loc "process" (uncurried ~loc 3 fn)

(* module(Reventless.AutomationSlice.WorksThrough with type item = Spec.todoItem
   and type command = Spec.command) *)
let package_type ~loc =
  let t parts = Ast_builder.Default.ptyp_constr ~loc (lid ~loc parts) [] in
  Ast_builder.Default.ptyp_package ~loc
    ( lid ~loc [ "Reventless"; "AutomationSlice"; "WorksThrough" ],
      [ (lid ~loc [ "item" ], t [ "Spec"; "todoItem" ]); (lid ~loc [ "command" ], t [ "Spec"; "command" ]) ] )

let gen_works_through_none ~loc = let_ ~loc "worksThrough" (none ~loc)

let gen_works_through ~loc =
  let ty name parts =
    Ast_builder.Default.pstr_type ~loc Recursive
      [ Ast_builder.Default.type_declaration ~loc ~name:{ txt = name; loc } ~params:[] ~cstrs:[]
          ~kind:Ptype_abstract ~private_:Public
          ~manifest:(Some (Ast_builder.Default.ptyp_constr ~loc (lid ~loc parts) [])) ]
  in
  let ident parts = Ast_builder.Default.pexp_ident ~loc (lid ~loc parts) in
  let body =
    Ast_builder.Default.pmod_structure ~loc
      [ ty "item" [ "Spec"; "todoItem" ];
        ty "command" [ "Spec"; "command" ];
        ty "row" [ "Rows"; "state" ];
        let_ ~loc "view" (ident [ "Rows"; "name" ]);
        let_ ~loc "rowSchema" (ident [ "Rows"; "stateSchema" ]);
        let_ ~loc "rowsWhere" (ident [ "rowsWhere" ]);
        let_ ~loc "processRows" (ident [ "processRows" ]) ]
  in
  let packed = Ast_builder.Default.pexp_constraint ~loc (Ast_builder.Default.pexp_pack ~loc body) (package_type ~loc) in
  let some = Ast_builder.Default.pexp_construct ~loc { txt = Lident "Some"; loc } (Some packed) in
  let_ ~loc "worksThrough" some

let inject ~loc (str : structure) : structure =
  let has = fun name -> Util.has_let_binding name str in
  let at name = Option.value (binding_loc name str) ~default:loc in
  let open_until = if has "openUntil" then [] else [ gen_open_until ~loc ] in
  let works =
    if has "worksThrough" then []
    else if has "processRows" then begin
      let loc = at "processRows" in
      if has "process" then
        Location.raise_errorf ~loc
          "an automation gives `process` or `processRows`, not both: `processRows` sends a command \
           per row of the view it works through, `process` one per item";
      if not (Util.has_module_binding "Rows" str) then
        Location.raise_errorf ~loc
          "`processRows` works through a view's rows: name the view with `module Rows = <View>`";
      if not (has "rowsWhere") then
        Location.raise_errorf ~loc
          "`processRows` works through the view's rows that match an item: say which with \
           `let rowsWhere = [(\"<indexed field>\", item => <value>)]`";
      [ gen_process_stub ~loc; gen_works_through ~loc ]
    end
    else if Util.has_module_binding "Rows" str then
      Location.raise_errorf ~loc
        "`module Rows` names a view to work through, but there is no `processRows` to hand its \
         rows to"
    else [ gen_works_through_none ~loc ]
  in
  str @ open_until @ works
