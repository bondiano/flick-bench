(* aoc2024-d16, idiomatic: a Set of (cost, state) pairs as the priority queue
   (the standard library has none) and hash tables of states to costs. *)

(* East, south, west, north: turning right adds 1. *)
let dirs = [| (1, 0); (0, 1); (-1, 0); (0, -1) |]

module Queue = Set.Make (struct
  type t = int * (int * int * int)

  let compare = compare
end)

let find grid c =
  Array.find_mapi
    (fun y row -> Option.map (fun x -> (x, y)) (String.index_opt row c))
    grid
  |> Option.get

(* The cheapest cost of every reachable state from [seeds]; [sign] is 1 for
   steps forward and -1 for steps backward. *)
let search grid seeds sign =
  let dist = Hashtbl.create 1024 in
  let relax queue s cost =
    match Hashtbl.find_opt dist s with
    | Some old when old <= cost -> queue
    | _ ->
        Hashtbl.replace dist s cost;
        Queue.add (cost, s) queue
  in
  let rec go queue =
    match Queue.min_elt_opt queue with
    | None -> ()
    | Some ((cost, ((x, y, dir) as s)) as e) ->
        let queue = Queue.remove e queue in
        if cost > Hashtbl.find dist s then go queue
        else
          let dx, dy = dirs.(dir) in
          let nx = x + (sign * dx) and ny = y + (sign * dy) in
          let queue = relax queue (x, y, (dir + 1) mod 4) (cost + 1000) in
          let queue = relax queue (x, y, (dir + 3) mod 4) (cost + 1000) in
          let queue =
            if grid.(ny).[nx] <> '#' then relax queue (nx, ny, dir) (cost + 1)
            else queue
          in
          go queue
  in
  go (List.fold_left (fun q s -> relax q s 0) Queue.empty seeds);
  dist

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let grid =
    String.split_on_char '\n' text
    |> List.filter (fun line -> line <> "")
    |> Array.of_list
  in
  let sx, sy = find grid 'S' and ex, ey = find grid 'E' in
  let forward = search grid [ (sx, sy, 0) ] 1 in
  let ends = List.init 4 (fun dir -> (ex, ey, dir)) in
  let backward = search grid ends (-1) in
  let best =
    List.filter_map (Hashtbl.find_opt forward) ends |> List.fold_left min max_int
  in
  let tiles = Hashtbl.create 1024 in
  Hashtbl.iter
    (fun ((x, y, _) as s) f ->
      match Hashtbl.find_opt backward s with
      | Some b when f + b = best -> Hashtbl.replace tiles (x, y) ()
      | _ -> ())
    forward;
  Printf.printf "%d %d\n" best (Hashtbl.length tiles)
