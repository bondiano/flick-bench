(* aoc2025-d09, fast: sorted coordinate arrays searched by bisection, the
   vertical edges sorted by column once, one flat array of prefix sums. *)

(* The sorted distinct values [c] and [c + 1] of the coordinates [c]. *)
let compress coords =
  let all = Array.make (2 * Array.length coords) 0 in
  Array.iteri
    (fun i c ->
      all.(2 * i) <- c;
      all.((2 * i) + 1) <- c + 1)
    coords;
  Array.sort Int.compare all;
  let m = ref 0 in
  Array.iter
    (fun c ->
      if !m = 0 || all.(!m - 1) <> c then begin
        all.(!m) <- c;
        incr m
      end)
    all;
  Array.sub all 0 !m

(* The position of [v] in the sorted array [values], which holds it. *)
let index values v =
  let lo = ref 0 and hi = ref (Array.length values) in
  while !hi - !lo > 1 do
    let mid = (!lo + !hi) / 2 in
    if values.(mid) <= v then lo := mid else hi := mid
  done;
  !lo

let () =
  let data = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let cap = (String.length data / 4) + 1 in
  let px = Array.make cap 0 and py = Array.make cap 0 in
  let n = ref 0 and x = ref 0 and v = ref 0 in
  String.iter
    (fun ch ->
      match ch with
      | '0' .. '9' -> v := (!v * 10) + Char.code ch - 48
      | ',' ->
          x := !v;
          v := 0
      | '\n' ->
          px.(!n) <- !x;
          py.(!n) <- !v;
          incr n;
          v := 0
      | _ -> ())
    data;
  let n = !n in
  let px = Array.sub px 0 n and py = Array.sub py 0 n in
  let xs = compress px and ys = compress py in
  (* vertical edges: compressed column, lowest and highest row *)
  let edges =
    Array.init n (fun i -> i)
    |> Array.to_list
    |> List.filter (fun i -> px.(i) = px.((i + 1) mod n))
    |> List.map (fun i ->
           let a = py.(i) and b = py.((i + 1) mod n) in
           (index xs px.(i), min a b, max a b))
    |> Array.of_list
  in
  Array.sort (fun (a, _, _) (b, _, _) -> Int.compare a b) edges;
  let w = Array.length xs in
  let stride = w + 1 in
  let sums = Array.make ((Array.length ys + 1) * stride) 0 in
  let row = Bytes.make w '\000' in
  (* Sets [row] over the closed runs that the edges crossing the line between
     rows [t] and [t + 1] cut from it. *)
  let mark t =
    let start = ref (-1) in
    Array.iter
      (fun (col, lo, hi) ->
        if lo <= t && t < hi then
          if !start < 0 then start := col
          else begin
            Bytes.fill row !start (col - !start + 1) '\001';
            start := -1
          end)
      edges
  in
  (* sums.(j * stride + i): the inside cells in rows ..j - 1 and columns
     ..i - 1. A tile of row [y] is inside when it is in the closure of an
     inside run of the line just above the row or of the line just below it. *)
  Array.iteri
    (fun j y ->
      Bytes.fill row 0 w '\000';
      mark y;
      mark (y - 1);
      let prev = j * stride in
      let base = prev + stride in
      let acc = ref 0 in
      for i = 0 to w - 1 do
        acc := !acc + Char.code (Bytes.unsafe_get row i);
        sums.(base + i + 1) <- sums.(prev + i + 1) + !acc
      done)
    ys;
  let cols = Array.map (index xs) px and rows = Array.map (index ys) py in
  let part1 = ref 0 and part2 = ref 0 in
  for a = 0 to n - 1 do
    let ax = px.(a) and ay = py.(a) and ac = cols.(a) and ar = rows.(a) in
    for b = a + 1 to n - 1 do
      let area = (abs (ax - px.(b)) + 1) * (abs (ay - py.(b)) + 1) in
      if area > !part1 then part1 := area;
      let bc = cols.(b) and br = rows.(b) in
      let c0 = min ac bc and c1 = max ac bc + 1 in
      let r0 = min ar br and r1 = max ar br + 1 in
      let lo = r0 * stride and hi = r1 * stride in
      let count = sums.(hi + c1) - sums.(lo + c1) - sums.(hi + c0) + sums.(lo + c0) in
      if count = (c1 - c0) * (r1 - r0) && area > !part2 then part2 := area
    done
  done;
  Printf.printf "%d %d\n" !part1 !part2
