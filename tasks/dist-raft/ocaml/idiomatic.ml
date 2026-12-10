(* dist-raft, idiomatic: an array of mutable node records, each log an
   immutable list with the newest entry first; a follower shares its
   leader's list once the common prefix is found by walking both. *)

let p = 1_000_003

type entry = { eterm : int; value : int }

type node = {
  id : int;
  mutable term : int;
  mutable log : entry list;
  mutable len : int;
  mutable commit : int;
  mutable lead : bool;
  mutable side : int;
}

let state = ref 0

let below k =
  state := !state * 48271 mod 2147483647;
  !state mod k

let last_term nd = match nd.log with e :: _ -> e.eterm | [] -> 0

let rec drop k l =
  if k = 0 then l else match l with _ :: rest -> drop (k - 1) rest | [] -> []

(* The length of the common prefix of two logs of length [k] each. *)
let rec common k a b =
  match (a, b) with
  | x :: a', y :: b' -> if x.eterm = y.eterm then k else common (k - 1) a' b'
  | _ -> 0

(* Elects a leader on side [s] unless it has one with its highest term. *)
let elect nodes s =
  let on_side = List.filter (fun nd -> nd.side = s) (Array.to_list nodes) in
  let high = List.fold_left (fun m nd -> max m nd.term) 0 on_side in
  if not (List.exists (fun nd -> nd.lead && nd.term = high) on_side) then begin
    let term = 1 + Array.fold_left (fun m nd -> max m nd.term) 0 nodes in
    let key nd = (last_term nd, nd.len, -nd.id) in
    let candidate =
      List.fold_left
        (fun best nd -> if compare (key nd) (key best) > 0 then nd else best)
        (List.hd on_side) on_side
    in
    List.iter
      (fun nd ->
        nd.term <- term;
        nd.lead <- false)
      on_side;
    candidate.lead <- true
  end

(* The leader overwrites the logs of the nodes on its side: the number of
   entries truncated. *)
let replicate nodes leader =
  let truncated = ref 0 in
  (try
     Array.iter
       (fun f ->
         if f != leader && f.side = leader.side then begin
           if f.term > leader.term then begin
             leader.lead <- false;
             raise Exit
           end;
           f.term <- leader.term;
           f.lead <- false;
           let m = min leader.len f.len in
           let p = common m (drop (leader.len - m) leader.log) (drop (f.len - m) f.log) in
           truncated := !truncated + f.len - p;
           f.log <- leader.log;
           f.len <- leader.len
         end)
       nodes
   with Exit -> ());
  !truncated

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let nums =
    String.split_on_char ' ' (String.trim text)
    |> List.filter (( <> ) "")
    |> List.map int_of_string
  in
  match nums with
  | [ seed; n; ticks; rate ] ->
      state := seed;
      let nodes =
        Array.init n (fun id ->
            { id; term = 0; log = []; len = 0; commit = 0; lead = id = 0; side = 0 })
      in
      let truncated = ref 0 in
      for _ = 1 to ticks do
        if below rate = 0 then Array.iter (fun nd -> nd.side <- below 2) nodes;
        let ones = Array.fold_left (fun c nd -> c + nd.side) 0 nodes in
        let majority = if ones > n / 2 then 1 else 0 in
        elect nodes majority;
        Array.iter
          (fun nd ->
            if nd.lead then begin
              nd.log <- { eterm = nd.term; value = below 1_000_000 } :: nd.log;
              nd.len <- nd.len + 1
            end)
          nodes;
        Array.iter
          (fun nd -> if nd.lead then truncated := !truncated + replicate nodes nd)
          nodes;
        match
          Array.find_opt
            (fun nd ->
              nd.lead && nd.side = majority && nd.len > 0 && last_term nd = nd.term)
            nodes
        with
        | Some leader ->
            Array.iter (fun nd -> if nd.side = majority then nd.commit <- leader.len) nodes
        | None -> ()
      done;
      let c = Array.fold_left (fun m nd -> max m nd.commit) 0 nodes in
      let d =
        match Array.find_opt (fun nd -> nd.commit = c) nodes with
        | Some nd ->
            (* entry k sits at position c - 1 - k of the newest-first list *)
            let _, d =
              List.fold_left
                (fun (k, d) e -> (k - 1, (d + (k * e.value)) mod p))
                (c, 0)
                (drop (nd.len - c) nd.log)
            in
            d
        | None -> 0
      in
      Printf.printf "%d %d %d\n" c d !truncated
  | _ -> failwith "the input is `seed nodes ticks rate`"
