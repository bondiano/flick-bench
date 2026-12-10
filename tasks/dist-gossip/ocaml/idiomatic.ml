(* dist-gossip, idiomatic: each node's knowledge is an immutable [Set] of rumor
   ids; the deliveries of a round collect in a hash table from node to set and
   are merged once the round's sends are done. *)

module IntSet = Set.Make (Int)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, nodes, fanout, rumors =
    Scanf.sscanf text " %d %d %d %d" (fun s n f r -> (s, n, f, r))
  in
  let state = ref seed in
  let below k =
    state := !state * 48_271 mod 2_147_483_647;
    !state mod k
  in
  let known = Array.make nodes IntSet.empty in
  let messages = ref 0 in
  let rec round t =
    if t < rumors then begin
      let i = t * 7919 mod nodes in
      known.(i) <- IntSet.add t known.(i)
    end;
    let incoming = Hashtbl.create 1024 in
    Array.iter
      (fun m ->
        if not (IntSet.is_empty m) then
          for _ = 1 to fanout do
            let j = below nodes in
            let lost = below 16 = 0 in
            incr messages;
            if not lost then
              let got =
                Option.value (Hashtbl.find_opt incoming j) ~default:IntSet.empty
              in
              Hashtbl.replace incoming j (IntSet.union got m)
          done)
      known;
    Hashtbl.iter (fun j got -> known.(j) <- IntSet.union known.(j) got) incoming;
    if
      t >= rumors - 1
      && Array.for_all (fun m -> IntSet.cardinal m = rumors) known
    then t + 1
    else round (t + 1)
  in
  let rounds = round 0 in
  Printf.printf "%d %d\n" rounds !messages
