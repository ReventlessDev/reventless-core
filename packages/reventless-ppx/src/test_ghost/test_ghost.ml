(* An editor's hover answers with any node at the cursor that is not ghost, so what the
   passes inject must be, and what the file says must not. *)

open Ppxlib

let failures = ref 0

let check label ok =
  Printf.printf "  %s: %s\n" (if ok then "ok" else "FAIL") label;
  if not ok then incr failures

let parse text =
  let lexbuf = Lexing.from_string text in
  Lexing.set_filename lexbuf "/app/src/Customer/Aggregate/Customer_Versions.res";
  Parse.implementation lexbuf

(* The name of every expression, pattern variable, type and case, with whether it is ghost. *)
let names str =
  let found = ref [] in
  let add txt (loc : Location.t) = found := (txt, loc.loc_ghost) :: !found in
  let it = object
    inherit Ast_traverse.iter as super
    method! expression e =
      (match e.pexp_desc with
       | Pexp_ident { txt; loc } ->
         add (String.concat "." (Longident.flatten_exn txt)) loc;
         add (String.concat "." (Longident.flatten_exn txt)) e.pexp_loc
       | _ -> ());
      super#expression e
    method! pattern p =
      (match p.ppat_desc with Ppat_var { txt; _ } -> add txt p.ppat_loc | _ -> ());
      super#pattern p
    method! core_type t =
      (match t.ptyp_desc with
       | Ptyp_constr ({ txt; loc }, _) -> add (String.concat "." (Longident.flatten_exn txt)) loc
       | _ -> ());
      super#core_type t
    method! constructor_declaration c =
      add ("case " ^ c.pcd_name.txt) c.pcd_name.loc;
      super#constructor_declaration c
  end in
  it#structure str;
  !found

let () =
  let original =
    parse
      "[@@@reventless.versions]\n\
       module Registered = struct module V1 = struct\n\
       type event = Registered of { email: string; id: CustomerId.t } [@@schema]\n\
       let upcast = fun (Registered { email = old }) -> Next.Registered { email = old }\n\
       end end"
  in
  let found =
    names
      (ReventlessPpx__GhostLocations.mark ~original
         (ReventlessPpx.transform original))
  in
  let all name ghost =
    let hits = List.filter (fun (n, _) -> n = name) found in
    hits <> [] && List.for_all (fun (_, g) -> g = ghost) hits
  in
  check "a name the file wrote is not ghost" (all "old" false);
  check "the generated way to the current shape is ghost" (all "v" true);
  check "so is the call it makes" (all "Registered.V1.upcast" true);
  check "a built-in type, where sury-ppx puts its schema, is ghost" (all "string" true);
  check "a type of the app is not: its hover and its definition are read there"
    (all "CustomerId.t" false);
  check "a case is not: Go to Definition needs it" (all "case Registered" false);
  if !failures > 0 then exit 1 else print_endline "ALL GHOST CHECKS PASSED"
