(* aoc2024-d09, idiomatic: a block array with two pointers for part 1; a
   list of file spans and a list of the non-empty gap spans with a linear
   search for part 2, empty gaps removed. *)

(* The checksum after moving single blocks; [None] is a free block. *)
let compact_blocks digits =
  let blocks =
    List.mapi
      (fun i d ->
        List.init d (fun _ -> if i mod 2 = 0 then Some (i / 2) else None))
      digits
    |> List.concat |> Array.of_list
  in
  let left = ref 0 and right = ref (Array.length blocks - 1) in
  while !left < !right do
    if Option.is_some blocks.(!left) then incr left
    else if Option.is_none blocks.(!right) then decr right
    else begin
      blocks.(!left) <- blocks.(!right);
      blocks.(!right) <- None
    end
  done;
  let sum = ref 0 in
  Array.iteri
    (fun p block -> Option.iter (fun id -> sum := !sum + (p * id)) block)
    blocks;
  !sum

(* The start of a file of length [len] at [start] after it moves into the
   leftmost gap before it that fits, and the gaps after the move. *)
let rec place gaps start len =
  match gaps with
  | (s, l) :: rest when s < start ->
      if l > len then (s, (s + len, l - len) :: rest)
      else if l = len then (s, rest)
      else
        let found, rest' = place rest start len in
        (found, if rest' == rest then gaps else (s, l) :: rest')
  | _ -> (start, gaps)

(* The checksum after moving whole files. *)
let compact_files digits =
  let _, starts = List.fold_left_map (fun pos d -> (pos + d, pos)) 0 digits in
  let spans = List.combine starts digits in
  let files = List.filteri (fun i _ -> i mod 2 = 0) spans in
  let gaps = List.filteri (fun i (_, l) -> i mod 2 = 1 && l > 0) spans in
  let _, sum, _ =
    List.fold_left
      (fun (gaps, sum, id) (start, len) ->
        let start, gaps = place gaps start len in
        (gaps, sum + (id * ((len * start) + (len * (len - 1) / 2))), id - 1))
      (gaps, 0, List.length files - 1)
      (List.rev files)
  in
  sum

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let digits =
    String.trim text |> String.to_seq
    |> Seq.map (fun c -> Char.code c - Char.code '0')
    |> List.of_seq
  in
  Printf.printf "%d %d\n" (compact_blocks digits) (compact_files digits)
