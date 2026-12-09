(* aoc2024-d11, idiomatic: a hash table from stone value to count, rebuilt
   every blink. Stone values fit OCaml's 63-bit int. *)

let p = 1000003

(* The stones that [n] becomes after one blink. *)
let blink_one n =
  if n = 0 then [ 1 ]
  else
    let digits = string_of_int n in
    let len = String.length digits in
    if len mod 2 = 0 then
      let half = len / 2 in
      [
        int_of_string (String.sub digits 0 half);
        int_of_string (String.sub digits half half);
      ]
    else [ n * 2024 ]

let blink stones =
  let next = Hashtbl.create (Hashtbl.length stones * 2) in
  Hashtbl.iter
    (fun n count ->
      List.iter
        (fun m ->
          let c = Option.value (Hashtbl.find_opt next m) ~default:0 in
          Hashtbl.replace next m ((c + count) mod p))
        (blink_one n))
    stones;
  next

let total stones = Hashtbl.fold (fun _ c acc -> (acc + c) mod p) stones 0

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  match
    String.split_on_char ' ' (String.trim text) |> List.map int_of_string
  with
  | [] -> failwith "empty input"
  | blinks :: initial ->
      let stones = Hashtbl.create 16 in
      List.iter
        (fun n ->
          let c = Option.value (Hashtbl.find_opt stones n) ~default:0 in
          Hashtbl.replace stones n (c + 1))
        initial;
      let part1 = ref 0 and stones = ref stones in
      for i = 1 to blinks do
        stones := blink !stones;
        if i = 25 then part1 := total !stones
      done;
      Printf.printf "%d %d\n" !part1 (total !stones)
