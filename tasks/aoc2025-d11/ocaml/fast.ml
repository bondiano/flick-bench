(* aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
   rows, Kahn's queue and path counts in flat arrays. *)

let p = 1000003
let codes = 26 * 26 * 26

let () =
  let b = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let len = String.length b in
  let letter i = Char.code b.[i] - 97 in
  let code i = (((letter i * 26) + letter (i + 1)) * 26) + letter (i + 2) in
  (* first pass: out-degrees and in-degrees; a line is `abc: def ghi\n` *)
  let start = Array.make (codes + 1) 0 in
  let indeg = Array.make codes 0 in
  let sources = Array.make ((len / 8) + 1) 0 in
  let lines = ref 0 in
  let i = ref 0 in
  while !i < len do
    let from = code !i in
    sources.(!lines) <- from;
    incr lines;
    i := !i + 4;
    while b.[!i] = ' ' do
      start.(from + 1) <- start.(from + 1) + 1;
      let t = code (!i + 1) in
      indeg.(t) <- indeg.(t) + 1;
      i := !i + 4
    done;
    incr i
  done;
  for c = 0 to codes - 1 do
    start.(c + 1) <- start.(c + 1) + start.(c)
  done;
  (* second pass: targets, each line's in its own row *)
  let targets = Array.make start.(codes) 0 in
  let fill = Array.sub start 0 codes in
  i := 0;
  while !i < len do
    let from = code !i in
    i := !i + 4;
    while b.[!i] = ' ' do
      targets.(fill.(from)) <- code (!i + 1);
      fill.(from) <- fill.(from) + 1;
      i := !i + 4
    done;
    incr i
  done;
  (* Kahn: every device with a line or as a target; out has no line but is a target *)
  let order = Array.make (!lines + 1) 0 in
  let tail = ref 0 in
  for k = 0 to !lines - 1 do
    if indeg.(sources.(k)) = 0 then begin
      order.(!tail) <- sources.(k);
      incr tail
    end
  done;
  let head = ref 0 in
  while !head < !tail do
    let u = order.(!head) in
    for j = start.(u) to start.(u + 1) - 1 do
      let v = targets.(j) in
      indeg.(v) <- indeg.(v) - 1;
      if indeg.(v) = 0 then begin
        order.(!tail) <- v;
        incr tail
      end
    done;
    incr head
  done;
  let name s = (((Char.code s.[0] - 97) * 26) + Char.code s.[1] - 97) * 26 + Char.code s.[2] - 97 in
  let dac = name "dac" and fft = name "fft" in
  let paths = Array.make codes 0 in
  let states = Array.make (codes * 4) 0 in
  paths.(name "you") <- 1;
  states.(name "svr" * 4) <- 1;
  for k = 0 to !tail - 1 do
    let u = order.(k) in
    let here = paths.(u) in
    for j = start.(u) to start.(u + 1) - 1 do
      let v = targets.(j) in
      paths.(v) <- (paths.(v) + here) mod p;
      let bit = if v = dac then 1 else if v = fft then 2 else 0 in
      for seen = 0 to 3 do
        let slot = (v * 4) + (seen lor bit) in
        states.(slot) <- (states.(slot) + states.((u * 4) + seen)) mod p
      done
    done
  done;
  let out = name "out" in
  Printf.printf "%d %d\n" paths.(out) states.((out * 4) + 3)
