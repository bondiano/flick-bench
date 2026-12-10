(* aoc2025-d05, idiomatic: (start, end) pairs sorted with List.sort, merged
   into disjoint ranges, and a binary search per id over an array of them. *)

(* The lines before the first empty one, and the lines after it. *)
let rec split_blank acc = function
  | "" :: rest -> (List.rev acc, rest)
  | line :: rest -> split_blank (line :: acc) rest
  | [] -> (List.rev acc, [])

(* Sorted ranges merged into disjoint ones, in increasing order. *)
let merge ranges =
  List.fold_left
    (fun acc (a, b) ->
      match acc with
      | (s, e) :: rest when a <= e -> (s, max e b) :: rest
      | _ -> (a, b) :: acc)
    [] ranges
  |> List.rev

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let range_lines, id_lines = split_blank [] (String.split_on_char '\n' text) in
  let ranges =
    List.map
      (fun line ->
        match String.split_on_char '-' line with
        | [ a; b ] -> (int_of_string a, int_of_string b)
        | _ -> failwith "a range is a-b")
      range_lines
  in
  let merged = Array.of_list (merge (List.sort compare ranges)) in
  (* The number of merged ranges that start at or before id. *)
  let rec starting_up_to id lo hi =
    if lo >= hi then lo
    else
      let mid = (lo + hi) / 2 in
      if fst merged.(mid) <= id then starting_up_to id (mid + 1) hi
      else starting_up_to id lo mid
  in
  let fresh =
    List.filter_map int_of_string_opt id_lines
    |> List.filter (fun id ->
           let i = starting_up_to id 0 (Array.length merged) in
           i > 0 && id <= snd merged.(i - 1))
    |> List.length
  in
  let total = Array.fold_left (fun sum (a, b) -> sum + b - a + 1) 0 merged in
  Printf.printf "%d %d\n" fresh total
