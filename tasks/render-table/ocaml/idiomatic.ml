(* render-table, idiomatic: a list of row records; per query List.filter, a
   full sort of the selected rows with a comparator, the first k, and a
   group-by into a hash table from category to its sum. *)

let p = 1_000_003

type row = { id : int; category : int; price : int; qty : int; day : int }

let state = ref 0

let below k =
  state := !state * 48_271 mod 2_147_483_647;
  !state mod k

let new_row id =
  let category = below 16 in
  let price = 1 + below 100_000 in
  let qty = below 100 in
  let day = below 365 in
  { id; category; price; qty; day }

let order key a b =
  let primary =
    match key with
    | 0 -> compare b.price a.price
    | 1 -> compare b.qty a.qty
    | _ -> compare a.day b.day
  in
  if primary <> 0 then primary else compare a.id b.id

(* The digest and the aggregate of one query. *)
let answer rows mask lo hi k key =
  let selected =
    List.filter
      (fun r -> (mask lsr r.category) land 1 = 1 && r.day >= lo && r.day <= hi)
      rows
  in
  let page = List.filteri (fun j _ -> j < k) (List.sort (order key) selected) in
  let digest =
    List.fold_left ( + ) 0 (List.mapi (fun j r -> (j + 1) * (r.id + 1)) page)
  in
  let sums = Hashtbl.create 16 in
  List.iter
    (fun r ->
      let s = Option.value (Hashtbl.find_opt sums r.category) ~default:0 in
      Hashtbl.replace sums r.category (s + (r.price * r.qty)))
    selected;
  let agg = Hashtbl.fold (fun c s a -> a + ((c + 1) * (s mod p))) sums 0 in
  (digest mod p, agg mod p)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, queries = Scanf.sscanf text " %d %d %d" (fun s n q -> (s, n, q)) in
  state := seed;
  let rows = List.init n new_row in
  let a = ref 0 and b = ref 0 in
  for _ = 1 to queries do
    let mask = 1 + below 65_535 in
    let lo = below 365 in
    let hi = lo + below (365 - lo) in
    let k = 1 + below 50 in
    let key = below 3 in
    let digest, agg = answer rows mask lo hi k key in
    a := (!a + digest) mod p;
    b := (!b + agg) mod p
  done;
  Printf.printf "%d %d\n" !a !b
