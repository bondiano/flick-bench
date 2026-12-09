(* render-keyed-diff, idiomatic: an immutable list of row records, a hash
   table from id to old index, patience-sorting LIS. *)

let adj =
  [| "quick"; "silent"; "brave"; "tiny"; "bright"; "calm"; "eager"; "fancy";
     "gentle"; "happy"; "jolly"; "kind"; "lively"; "merry"; "nimble"; "odd";
     "proud"; "quiet"; "rapid"; "witty" |]

let colour =
  [| "red"; "amber"; "green"; "teal"; "blue"; "indigo"; "violet"; "white";
     "black"; "grey" |]

let noun =
  [| "table"; "lamp"; "river"; "cloud"; "piano"; "garden"; "rocket"; "pencil";
     "window"; "bridge"; "candle"; "harbor" |]

let p = 1_000_003

type row = { id : int; label : string }

type totals = {
  mutable inserted : int;
  mutable removed : int;
  mutable updated : int;
  mutable moved : int;
}

let state = ref 0
let next_id = ref 1

let below k =
  state := !state * 48_271 mod 2_147_483_647;
  !state mod k

let new_row () =
  let a = below 20 in
  let c = below 10 in
  let n = below 12 in
  let id = !next_id in
  incr next_id;
  { id; label = String.concat " " [ adj.(a); colour.(c); noun.(n) ] }

let rec insert_at i x = function
  | rest when i = 0 -> x :: rest
  | [] -> [ x ]
  | y :: rest -> y :: insert_at (i - 1) x rest

(* Length of the longest strictly increasing subsequence. *)
let lis seq =
  let tails = Dynarray.create () in
  List.iter
    (fun v ->
      let lo = ref 0 and hi = ref (Dynarray.length tails) in
      while !lo < !hi do
        let mid = (!lo + !hi) / 2 in
        if Dynarray.get tails mid < v then lo := mid + 1 else hi := mid
      done;
      if !lo = Dynarray.length tails then Dynarray.add_last tails v
      else Dynarray.set tails !lo v)
    seq;
  Dynarray.length tails

let diff old next totals =
  let old_index = Hashtbl.create 1024 in
  List.iteri (fun i r -> Hashtbl.replace old_index r.id (i, r.label)) old;
  let new_ids = Hashtbl.create 1024 in
  List.iter (fun r -> Hashtbl.replace new_ids r.id ()) next;
  List.iter
    (fun r ->
      if not (Hashtbl.mem new_ids r.id) then
        totals.removed <- totals.removed + 1)
    old;
  let kept =
    List.filter_map
      (fun r ->
        match Hashtbl.find_opt old_index r.id with
        | None ->
            totals.inserted <- totals.inserted + 1;
            None
        | Some (i, label) ->
            if label <> r.label then totals.updated <- totals.updated + 1;
            Some i)
      next
  in
  totals.moved <- totals.moved + List.length kept - lis kept

let apply n k list =
  let len = List.length list in
  match k with
  | 0 -> List.init n (fun _ -> new_row ())
  | 1 ->
      List.mapi
        (fun i r -> if i mod 10 = 0 then { r with label = r.label ^ " !!!" } else r)
        list
  | 2 when len >= 4 ->
      let a = List.nth list 1 and b = List.nth list (len - 2) in
      List.mapi (fun i r -> if i = 1 then b else if i = len - 2 then a else r) list
  | 3 when len > 0 ->
      let i = below len in
      List.filteri (fun j _ -> j <> i) list
  | 4 -> list @ List.init n (fun _ -> new_row ())
  | 5 -> List.stable_sort (fun a b -> String.compare a.label b.label) list
  | 6 ->
      let list = ref (List.filter (fun r -> r.id mod 3 <> 0) list) in
      for _ = 1 to 10 do
        let i = below (List.length !list + 1) in
        list := insert_at i (new_row ()) !list
      done;
      !list
  | 7 when len > 2 * n -> List.filteri (fun i _ -> i >= len - n) list
  | _ -> list

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, rounds = Scanf.sscanf text " %d %d %d" (fun s n r -> (s, n, r)) in
  state := seed;
  let totals = { inserted = 0; removed = 0; updated = 0; moved = 0 } in
  let list = ref [] in
  for _ = 1 to rounds do
    for k = 0 to 7 do
      let next = apply n k !list in
      diff !list next totals;
      list := next
    done
  done;
  let h =
    List.fold_left
      (fun h r ->
        String.fold_left
          (fun h b -> ((h * 31) + Char.code b) mod p)
          (((h * 31) + (r.id mod p)) mod p)
          r.label)
      0 !list
  in
  Printf.printf "%d %d %d %d %d\n" totals.inserted totals.removed totals.updated
    totals.moved h
