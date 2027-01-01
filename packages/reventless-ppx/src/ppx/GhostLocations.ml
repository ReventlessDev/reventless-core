open Ppxlib

(** Marks what the passes injected as ghost. A pass gives a node it makes the location of
    the code it stands for, often a whole binding or type, and an editor's hover would
    then answer with that node anywhere inside it. A node counts as injected when the
    file held none of its kind at its location; errors still point there. *)

type kind = Expression | Pattern | Core_type | Module_expr | Name

let key kind (loc : Location.t) =
  (kind, loc.loc_start.pos_fname, loc.loc_start.pos_cnum, loc.loc_end.pos_cnum)

let written (str : structure) =
  let seen = Hashtbl.create 1024 in
  let add kind loc = Hashtbl.replace seen (key kind loc) () in
  let it = object
    inherit Ast_traverse.iter as super
    method! expression e = add Expression e.pexp_loc; super#expression e
    method! pattern p = add Pattern p.ppat_loc; super#pattern p
    method! core_type t = add Core_type t.ptyp_loc; super#core_type t
    method! module_expr m = add Module_expr m.pmod_loc; super#module_expr m
    method! loc : 'a. ('a -> unit) -> 'a loc -> unit = fun f l -> add Name l.loc; super#loc f l
  end in
  it#structure str;
  seen

let ghost (loc : Location.t) = { loc with loc_ghost = true }

let builtin = [ "string"; "int"; "float"; "bool"; "unit"; "bigint"; "array"; "option"; "dict" ]

(* sury-ppx runs next and gives the schema it builds the locations of the type's parts:
   those are ghost here. Of the names only a built-in type's is, which leads nowhere.
   A case keeps its own, which Go to Definition needs, so a hover on it there still
   answers with sury's schema. *)
let for_schema (td : type_declaration) =
  let map = object
    inherit Ast_traverse.map as super
    method! core_type t =
      let ptyp_desc =
        match t.ptyp_desc with
        | Ptyp_constr (({ txt = Lident n; _ } as name), args) when List.mem n builtin ->
          Ptyp_constr ({ name with loc = ghost name.loc }, args)
        | desc -> desc
      in
      super#core_type { t with ptyp_desc; ptyp_loc = ghost t.ptyp_loc }
    method! constructor_declaration c =
      super#constructor_declaration { c with pcd_loc = ghost c.pcd_loc }
    method! label_declaration l =
      super#label_declaration { l with pld_loc = ghost l.pld_loc }
  end in
  { (map#type_declaration td) with ptype_loc = ghost td.ptype_loc }

let mark ~(original : structure) (str : structure) : structure =
  let seen = written original in
  let fix kind (loc : Location.t) =
    if loc.loc_ghost || Hashtbl.mem seen (key kind loc) then loc
    else { loc with loc_ghost = true }
  in
  let map = object
    inherit Ast_traverse.map as super
    method! expression e =
      super#expression { e with pexp_loc = fix Expression e.pexp_loc }
    method! pattern p = super#pattern { p with ppat_loc = fix Pattern p.ppat_loc }
    method! core_type t = super#core_type { t with ptyp_loc = fix Core_type t.ptyp_loc }
    method! module_expr m =
      super#module_expr { m with pmod_loc = fix Module_expr m.pmod_loc }
    method! loc : 'a. ('a -> 'a) -> 'a loc -> 'a loc =
      fun f l -> super#loc f { l with loc = fix Name l.loc }
    method! type_declaration td =
      let td = super#type_declaration td in
      if Util.has_attr "schema" td.ptype_attributes then for_schema td else td
  end in
  map#structure str
