(* aoc2024-d20, idiomatic: a hash table from (x, y) track cells to their
   distance from the start, and a scan of the diamond around every track
   cell. *)

let min_saving = 100

let find grid c =
  Array.find_mapi
    (fun y row -> Option.map (fun x -> (x, y)) (String.index_opt row c))
    grid
  |> Option.get

(* The distance of every track cell, by one walk from S to E. *)
let distances grid =
  let start = find grid 'S' and end_ = find grid 'E' in
  let dist = Hashtbl.create 4096 in
  let rec walk prev ((x, y) as cur) d =
    Hashtbl.replace dist cur d;
    if cur <> end_ then
      let next =
        List.find
          (fun ((nx, ny) as p) -> p <> prev && grid.(ny).[nx] <> '#')
          [ (x + 1, y); (x, y + 1); (x - 1, y); (x, y - 1) ]
      in
      walk cur next (d + 1)
  in
  walk start start 0;
  dist

(* The number of shortcuts of at most [radius] steps that save at least
   [min_saving] steps. *)
let shortcuts dist radius =
  Hashtbl.fold
    (fun (x, y) from count ->
      let count = ref count in
      for dy = -radius to radius do
        let rest = radius - abs dy in
        for dx = -rest to rest do
          match Hashtbl.find_opt dist (x + dx, y + dy) with
          | Some to_ when to_ - from - abs dx - abs dy >= min_saving -> incr count
          | _ -> ()
        done
      done;
      !count)
    dist 0

let () =
  let grid =
    In_channel.with_open_bin Sys.argv.(1) In_channel.input_all
    |> String.split_on_char '\n'
    |> List.filter (fun l -> l <> "")
    |> Array.of_list
  in
  let dist = distances grid in
  Printf.printf "%d %d\n" (shortcuts dist 2) (shortcuts dist 20)
