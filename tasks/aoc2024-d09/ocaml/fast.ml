(* aoc2024-d09, fast: two pointers over a flat block array for part 1; for
   part 2, nine hand-written binary min-heaps of gap starts in one int array,
   heap k (gaps of length exactly k) in cells
   [(k - 1) * cap .. (k - 1) * cap + size.(k)). *)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let n =
    match String.index_opt text '\n' with
    | Some i -> i
    | None -> String.length text
  in
  let digits = Array.init n (fun i -> Char.code text.[i] - 48) in
  let starts = Array.make n 0 in
  let total = ref 0 in
  for i = 0 to n - 1 do
    starts.(i) <- !total;
    total := !total + digits.(i)
  done;
  let total = !total in
  (* Part 1: blocks.(p) is the file at p or -1; positions >= right are
     consumed. *)
  let blocks = Array.make total (-1) in
  for i = 0 to n - 1 do
    if i mod 2 = 0 then Array.fill blocks starts.(i) digits.(i) (i / 2)
  done;
  let part1 = ref 0 and left = ref 0 and right = ref total in
  while !left < !right do
    let id = blocks.(!left) in
    if id >= 0 then part1 := !part1 + (!left * id)
    else begin
      decr right;
      while !right > !left && blocks.(!right) < 0 do
        decr right
      done;
      if !right > !left then part1 := !part1 + (!left * blocks.(!right))
    end;
    incr left
  done;
  (* Part 2. *)
  let cap = (n / 2) + 1 in
  let heap = Array.make (9 * cap) 0 and size = Array.make 10 0 in
  let push k v =
    let base = (k - 1) * cap in
    let j = ref size.(k) in
    size.(k) <- !j + 1;
    while !j > 0 && heap.(base + ((!j - 1) / 2)) > v do
      let p = (!j - 1) / 2 in
      heap.(base + !j) <- heap.(base + p);
      j := p
    done;
    heap.(base + !j) <- v
  in
  (* Removes the smallest start of heap k, which is not empty. *)
  let pop k =
    let base = (k - 1) * cap in
    let m = size.(k) - 1 in
    size.(k) <- m;
    let v = heap.(base + m) in
    let j = ref 0 and moving = ref true in
    while !moving do
      let c = (2 * !j) + 1 in
      if c >= m then moving := false
      else begin
        let c =
          if c + 1 < m && heap.(base + c + 1) < heap.(base + c) then c + 1
          else c
        in
        if heap.(base + c) < v then begin
          heap.(base + !j) <- heap.(base + c);
          j := c
        end
        else moving := false
      end
    done;
    heap.(base + !j) <- v
  in
  for i = 0 to n - 1 do
    if i mod 2 = 1 && digits.(i) > 0 then push digits.(i) starts.(i)
  done;
  let part2 = ref 0 in
  let i = ref ((n - 1) / 2 * 2) in
  while !i >= 0 do
    let len = digits.(!i) in
    let best = ref starts.(!i) and best_k = ref 0 in
    for k = len to 9 do
      if size.(k) > 0 && heap.((k - 1) * cap) < !best then begin
        best := heap.((k - 1) * cap);
        best_k := k
      end
    done;
    if !best_k > 0 then begin
      pop !best_k;
      if !best_k > len then push (!best_k - len) (!best + len)
    end;
    part2 := !part2 + (!i / 2 * ((len * !best) + (len * (len - 1) / 2)));
    i := !i - 2
  done;
  Printf.printf "%d %d\n" !part1 !part2
