(* aoc2024-d20, fast: distances in a flat array with a margin of wall cells
   around the grid, scanned with precomputed diamond offsets. *)

let min_saving = 100

(* The largest shortcut radius: no diamond leaves the array. *)
let margin = 20
let wall = -1
let unseen = max_int

(* The number of shortcuts of at most [radius] steps that save at least
   [min_saving] steps; walls hold -1, so they never save enough. *)
let shortcuts dist track len radius width =
  let k = (2 * radius * radius) + (2 * radius) + 1 in
  let delta = Array.make k 0 and length = Array.make k 0 in
  let j = ref 0 in
  for dy = -radius to radius do
    let rest = radius - abs dy in
    for dx = -rest to rest do
      delta.(!j) <- (dy * width) + dx;
      length.(!j) <- abs dx + abs dy;
      incr j
    done
  done;
  let count = ref 0 in
  for t = 0 to len - 1 do
    let a = track.(t) in
    let least = dist.(a) + min_saving in
    for i = 0 to k - 1 do
      if dist.(a + delta.(i)) - length.(i) >= least then incr count
    done
  done;
  !count

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let n = String.index text '\n' in
  let rows = String.length text / (n + 1) in
  let width = n + (2 * margin) in
  let dist = Array.make (width * (rows + (2 * margin))) wall in
  let start = ref 0 and end_ = ref 0 in
  for y = 0 to rows - 1 do
    for x = 0 to n - 1 do
      let c = text.[(y * (n + 1)) + x] in
      if c <> '#' then begin
        let i = ((y + margin) * width) + x + margin in
        dist.(i) <- unseen;
        if c = 'S' then start := i else if c = 'E' then end_ := i
      end
    done
  done;
  let steps = [| 1; width; -1; -width |] in
  let track = Array.make (rows * n) 0 in
  let len = ref 1 and cur = ref !start in
  dist.(!cur) <- 0;
  track.(0) <- !cur;
  while !cur <> !end_ do
    let c = !cur in
    let s = ref 0 in
    while dist.(c + steps.(!s)) <> unseen do
      incr s
    done;
    let next = c + steps.(!s) in
    dist.(next) <- dist.(c) + 1;
    cur := next;
    track.(!len) <- next;
    incr len
  done;
  Printf.printf "%d %d\n"
    (shortcuts dist track !len 2 width)
    (shortcuts dist track !len 20 width)
