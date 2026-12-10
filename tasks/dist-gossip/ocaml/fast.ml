(* dist-gossip, fast: flat int arrays of bit masks allocated once, the minstd
   step by Mersenne reduction, a mask for [below 16], and a running count of
   complete nodes kept by injection and delivery. *)

let m31 = 2_147_483_647

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, nodes, fanout, rumors =
    Scanf.sscanf text " %d %d %d %d" (fun s n f r -> (s, n, f, r))
  in
  let full = (1 lsl rumors) - 1 in
  let known = Array.make nodes 0 and incoming = Array.make nodes 0 in
  let s = ref seed and complete = ref 0 and messages = ref 0 in
  let step () =
    let x = !s * 48_271 in
    let r = (x land m31) + (x lsr 31) in
    s := if r >= m31 then r - m31 else r
  in
  let t = ref 0 and running = ref true in
  while !running do
    if !t < rumors then begin
      let i = !t * 7919 mod nodes in
      let was = known.(i) in
      known.(i) <- was lor (1 lsl !t);
      if was <> full && known.(i) = full then incr complete
    end;
    for i = 0 to nodes - 1 do
      let m = known.(i) in
      if m <> 0 then begin
        for _ = 1 to fanout do
          step ();
          let j = !s mod nodes in
          step ();
          if !s land 15 <> 0 then incoming.(j) <- incoming.(j) lor m
        done;
        messages := !messages + fanout
      end
    done;
    for i = 0 to nodes - 1 do
      let inc = incoming.(i) in
      if inc <> 0 then begin
        let was = known.(i) in
        known.(i) <- was lor inc;
        incoming.(i) <- 0;
        if was <> full && known.(i) = full then incr complete
      end
    done;
    incr t;
    if !t >= rumors && !complete = nodes then running := false
  done;
  Printf.printf "%d %d\n" !t !messages
