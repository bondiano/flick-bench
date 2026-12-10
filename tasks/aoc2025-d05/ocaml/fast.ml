(* aoc2025-d05, fast: starts and ends in two int arrays, each sorted in
   place; a sweep writes the merged ranges over their fronts; ids are parsed
   from the bytes and binary-searched without allocation. *)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let rec find_blank i =
    if text.[i] = '\n' && text.[i + 1] = '\n' then i else find_blank (i + 1)
  in
  let split = find_blank 0 in
  let count = ref 0 in
  for i = 0 to split do
    if text.[i] = '\n' then incr count
  done;
  let count = !count in
  let starts = Array.make count 0 and ends = Array.make count 0 in
  let n = ref 0 and k = ref 0 in
  for i = 0 to split do
    match text.[i] with
    | '-' ->
        starts.(!k) <- !n;
        n := 0
    | '\n' ->
        ends.(!k) <- !n;
        incr k;
        n := 0
    | c -> n := (!n * 10) + Char.code c - 48
  done;
  Array.sort Int.compare starts;
  Array.sort Int.compare ends;
  (* The k-th smallest start never exceeds the k-th smallest end, so a merged
     range ends at end k - 1 exactly when start k lies past it. *)
  let m = ref 0 in
  for k = 1 to count - 1 do
    if starts.(k) > ends.(k - 1) then begin
      ends.(!m) <- ends.(k - 1);
      incr m;
      starts.(!m) <- starts.(k)
    end
  done;
  ends.(!m) <- ends.(count - 1);
  let m = !m + 1 in
  let fresh = ref 0 and id = ref 0 in
  for i = split + 2 to String.length text - 1 do
    match text.[i] with
    | '\n' ->
        (* lo becomes the number of merged ranges starting at or before id. *)
        let lo = ref 0 and hi = ref m in
        while !lo < !hi do
          let mid = (!lo + !hi) lsr 1 in
          if starts.(mid) <= !id then lo := mid + 1 else hi := mid
        done;
        if !lo > 0 && !id <= ends.(!lo - 1) then incr fresh;
        id := 0
    | c -> id := (!id * 10) + Char.code c - 48
  done;
  let total = ref 0 in
  for i = 0 to m - 1 do
    total := !total + ends.(i) - starts.(i) + 1
  done;
  Printf.printf "%d %d\n" !fresh !total
