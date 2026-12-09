(* aoc2025-d07, fast: two flat arrays of path counts, swapped between rows.
   A count is kept in 1..p (p standing for 0), so 0 marks a column without a
   beam. *)

let p = 1000003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let width = String.index text '\n' in
  let height = String.length text / (width + 1) in
  let cur = ref (Array.make width 0) and next = ref (Array.make width 0) in
  !cur.(String.index text 'S') <- 1;
  let hit = ref 0 in
  for y = 1 to height - 1 do
    let base = y * (width + 1) and c = !cur and nx = !next in
    (* Adds [n] (in 1..p) to [nx.(i)], keeping it in 1..p. *)
    let add i n =
      let s = nx.(i) + n in
      nx.(i) <- (if s > p then s - p else s)
    in
    for x = 0 to width - 1 do
      let n = c.(x) in
      if n <> 0 then begin
        c.(x) <- 0;
        if text.[base + x] = '^' then begin
          incr hit;
          add (x - 1) n;
          add (x + 1) n
        end
        else add x n
      end
    done;
    cur := nx;
    next := c
  done;
  let total = Array.fold_left (fun t n -> (t + n) mod p) 0 !cur in
  Printf.printf "%d %d\n" !hit total
