(* aoc2024-d16, fast: flat cost arrays over states cell*4+facing and a
   hand-written binary heap of packed keys cost lsl shift lor state. *)

let unseen = max_int

let heap = ref (Array.make 1024 0)
let len = ref 0

let push key =
  if !len = Array.length !heap then begin
    let bigger = Array.make (2 * !len) 0 in
    Array.blit !heap 0 bigger 0 !len;
    heap := bigger
  end;
  let h = !heap in
  let i = ref !len in
  incr len;
  let continue = ref true in
  while !continue && !i > 0 do
    let parent = (!i - 1) / 2 in
    if h.(parent) <= key then continue := false
    else begin
      h.(!i) <- h.(parent);
      i := parent
    end
  done;
  h.(!i) <- key

let pop () =
  let h = !heap in
  let top = h.(0) in
  decr len;
  let n = !len in
  let last = h.(n) in
  let i = ref 0 and continue = ref true in
  while !continue do
    let child = (2 * !i) + 1 in
    if child >= n then continue := false
    else begin
      let child = if child + 1 < n && h.(child + 1) < h.(child) then child + 1 else child in
      if h.(child) >= last then continue := false
      else begin
        h.(!i) <- h.(child);
        i := child
      end
    end
  done;
  h.(!i) <- last;
  top

(* The cheapest cost of every state from [seeds], where a step moves from
   cell c facing d to c + steps.(d). *)
let search grid seeds steps =
  let states = 4 * Bytes.length grid in
  let shift = ref 0 in
  while 1 lsl !shift < states do incr shift done;
  let shift = !shift in
  let mask = (1 lsl shift) - 1 in
  let dist = Array.make states unseen in
  let relax t next =
    if next < dist.(t) then begin
      dist.(t) <- next;
      push ((next lsl shift) lor t)
    end
  in
  List.iter (fun s -> relax s 0) seeds;
  while !len > 0 do
    let key = pop () in
    let cost = key lsr shift and s = key land mask in
    if cost <= dist.(s) then begin
      let c = s lsr 2 and d = s land 3 in
      let ahead = c + steps.(d) in
      if Bytes.get grid ahead <> '#' then relax ((ahead * 4) + d) (cost + 1);
      relax ((c * 4) + ((d + 1) land 3)) (cost + 1000);
      relax ((c * 4) + ((d + 3) land 3)) (cost + 1000)
    end
  done;
  dist

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let width = String.index text '\n' in
  let buf = Buffer.create (String.length text) in
  String.iter (fun c -> if c <> '\n' && c <> '\r' then Buffer.add_char buf c) text;
  let grid = Buffer.to_bytes buf in
  let start = Bytes.index grid 'S' and end_ = Bytes.index grid 'E' in
  let forward = search grid [ start * 4 ] [| 1; width; -1; -width |] in
  let ends = List.init 4 (fun d -> (end_ * 4) + d) in
  let backward = search grid ends [| -1; -width; 1; width |] in
  let best = List.fold_left (fun m s -> min m forward.(s)) unseen ends in
  let tiles = ref 0 in
  for c = 0 to Bytes.length grid - 1 do
    let on_path d =
      let f = forward.((c * 4) + d) and b = backward.((c * 4) + d) in
      f <> unseen && b <> unseen && f + b = best
    in
    if on_path 0 || on_path 1 || on_path 2 || on_path 3 then incr tiles
  done;
  Printf.printf "%d %d\n" best !tiles
