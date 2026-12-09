(* aoc2025-d08, fast: every pair packed into one int key
   (distance lsl 22 lor i lsl 11 lor j, below 2^57) in a flat array sorted in
   place; flat parent and size arrays. *)

let bits = 11
let mask = (1 lsl bits) - 1

let find parent i =
  let root = ref i in
  while parent.(!root) <> !root do
    root := parent.(!root)
  done;
  let i = ref i in
  while parent.(!i) <> !root do
    let next = parent.(!i) in
    parent.(!i) <- !root;
    i := next
  done;
  !root

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let coords = Array.make (String.length text / 2) 0 in
  let len = ref 0 and v = ref 0 in
  String.iter
    (fun c ->
      if c >= '0' && c <= '9' then v := (!v * 10) + Char.code c - 48
      else begin
        coords.(!len) <- !v;
        incr len;
        v := 0
      end)
    text;
  let n = !len / 3 in
  if n > 1 lsl bits then failwith "at most 2048 boxes";
  let keys = Array.make (n * (n - 1) / 2) 0 in
  let m = ref 0 in
  for i = 0 to n - 1 do
    let x = coords.(3 * i) and y = coords.((3 * i) + 1) and z = coords.((3 * i) + 2) in
    for j = i + 1 to n - 1 do
      let dx = x - coords.(3 * j)
      and dy = y - coords.((3 * j) + 1)
      and dz = z - coords.((3 * j) + 2) in
      keys.(!m) <-
        ((dx * dx) + (dy * dy) + (dz * dz)) lsl (2 * bits) lor (i lsl bits) lor j;
      incr m
    done
  done;
  Array.sort Int.compare keys;
  let parent = Array.init n Fun.id and size = Array.make n 1 in
  let circuits = ref n and part1 = ref 0 and part2 = ref 0 and k = ref 0 in
  while !circuits > 1 do
    if !k = n then begin
      let t1 = ref 0 and t2 = ref 0 and t3 = ref 0 in
      for r = 0 to n - 1 do
        if parent.(r) = r then begin
          let s = size.(r) in
          if s > !t1 then begin
            t3 := !t2;
            t2 := !t1;
            t1 := s
          end
          else if s > !t2 then begin
            t3 := !t2;
            t2 := s
          end
          else if s > !t3 then t3 := s
        end
      done;
      part1 := !t1 * !t2 * !t3
    end;
    let key = keys.(!k) in
    let i = (key lsr bits) land mask and j = key land mask in
    let a = find parent i and b = find parent j in
    if a <> b then begin
      let big, small = if size.(a) >= size.(b) then (a, b) else (b, a) in
      parent.(small) <- big;
      size.(big) <- size.(big) + size.(small);
      decr circuits;
      if !circuits = 1 then part2 := coords.(3 * i) * coords.(3 * j)
    end;
    incr k
  done;
  Printf.printf "%d %d\n" !part1 !part2
