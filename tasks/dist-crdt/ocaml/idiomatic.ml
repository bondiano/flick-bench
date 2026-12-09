(* dist-crdt, idiomatic: a replica is a counter array and two maps from
   element to a set of tags (the persistent Map and Set modules); a merge
   unions them. *)

module IntMap = Map.Make (Int)
module IntSet = Set.Make (Int)

let p = 1000003
let state = ref 0

let below k =
  state := !state * 48271 mod 2147483647;
  !state mod k

type replica = {
  counter : int array;
  mutable adds : IntSet.t IntMap.t;
  mutable removed : IntSet.t IntMap.t;
  mutable seq : int;
}

let union into from =
  IntMap.union (fun _ a b -> Some (IntSet.union a b)) into from

let merge r q =
  Array.iteri (fun i c -> r.counter.(i) <- max r.counter.(i) c) q.counter;
  r.adds <- union r.adds q.adds;
  r.removed <- union r.removed q.removed

let tags e sets = Option.value ~default:IntSet.empty (IntMap.find_opt e sets)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, ops, elements =
    Scanf.sscanf text " %d %d %d %d" (fun s n o e -> (s, n, o, e))
  in
  state := seed;
  let replicas =
    Array.init n (fun _ ->
        { counter = Array.make n 0; adds = IntMap.empty; removed = IntMap.empty; seq = 0 })
  in
  for _ = 1 to ops do
    let r = below n in
    let rep = replicas.(r) in
    match below 10 with
    | k when k <= 3 -> rep.counter.(r) <- rep.counter.(r) + 1 + below 5
    | k when k <= 6 ->
      let e = below elements in
      rep.seq <- rep.seq + 1;
      rep.adds <- IntMap.add e (IntSet.add ((r lsl 20) lor rep.seq) (tags e rep.adds)) rep.adds
    | k when k <= 8 ->
      let e = below elements in
      (match IntMap.find_opt e rep.adds with
       | Some added ->
         rep.removed <- IntMap.add e (IntSet.union (tags e rep.removed) added) rep.removed
       | None -> ())
    | _ ->
      let q = below n in
      if q <> r then merge rep replicas.(q)
  done;
  let first = replicas.(0) in
  for q = 1 to n - 1 do
    merge first replicas.(q)
  done;
  let v = Array.fold_left ( + ) 0 first.counter mod p in
  let c = ref 0 and d = ref 0 in
  for e = 0 to elements - 1 do
    let live = IntSet.cardinal (IntSet.diff (tags e first.adds) (tags e first.removed)) in
    if live > 0 then begin
      incr c;
      d := (!d + ((e + 1) * live)) mod p
    end
  done;
  Printf.printf "%d %d %d\n" v !c !d
