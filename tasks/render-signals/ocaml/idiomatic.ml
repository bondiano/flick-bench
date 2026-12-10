(* render-signals, idiomatic: an array of derived-signal records with
   dependency lists, dependent lists per signal, a Hashtbl of each batch's
   writes and a Set of ids as the priority queue (it also records what is
   queued). *)

module IntSet = Set.Make (Int)

let p = 1000003

type derived = { deps : int list; op : int }

let eval values d =
  let vals = List.map (fun j -> values.(j)) d.deps in
  match d.op with
  | 0 -> List.fold_left ( + ) 0 vals mod 1000
  | 1 -> List.fold_left max 0 vals
  | _ -> ((3 * List.hd vals) + List.nth vals (List.length vals - 1)) mod 1000

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let nums =
    String.split_on_char ' ' (String.trim text)
    |> List.filter (( <> ) "")
    |> List.map int_of_string
  in
  let seed, n, batches, batch =
    match nums with
    | [ a; b; c; d ] -> (a, b, c, d)
    | _ -> failwith "the input is `seed signals batches batch`"
  in
  let state = ref seed in
  let below k =
    state := !state * 48271 mod 2147483647;
    !state mod k
  in
  let sources = n / 8 in
  let values = Array.make n 0 in
  for i = 0 to sources - 1 do
    values.(i) <- below 1000
  done;
  let derived =
    Array.init (n - sources) (fun j ->
        let k = 1 + below 3 in
        let deps = List.init k (fun _ -> below (sources + j)) in
        { deps; op = below 3 })
  in
  let dependents = Array.make n [] in
  Array.iteri
    (fun j d ->
      values.(sources + j) <- eval values d;
      List.iter (fun dep -> dependents.(dep) <- (sources + j) :: dependents.(dep)) d.deps)
    derived;
  let recomputed = ref 0 and h = ref 0 in
  for _ = 1 to batches do
    let writes = Hashtbl.create batch in
    for _ = 1 to batch do
      let s = below sources in
      Hashtbl.replace writes s (below 1000)
    done;
    let changed queue i =
      h := (!h + ((i + 1) * (values.(i) + 1))) mod p;
      List.fold_left (fun q d -> IntSet.add d q) queue dependents.(i)
    in
    let queue =
      Hashtbl.fold
        (fun s v queue ->
          if values.(s) <> v then (
            values.(s) <- v;
            changed queue s)
          else queue)
        writes IntSet.empty
    in
    let rec drain queue =
      match IntSet.min_elt_opt queue with
      | None -> ()
      | Some i ->
          let queue = IntSet.remove i queue in
          incr recomputed;
          let v = eval values derived.(i - sources) in
          if v <> values.(i) then (
            values.(i) <- v;
            drain (changed queue i))
          else drain queue
    in
    drain queue
  done;
  let f = ref 0 in
  Array.iteri (fun i v -> f := (!f + ((i + 1) * v)) mod p) values;
  Printf.printf "%d %d %d\n" !recomputed !h !f
