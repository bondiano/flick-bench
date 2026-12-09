(* aoc2025-d09, idiomatic: compressed coordinates with a hash table from
   coordinate to index, cell flags and prefix sums as arrays of rows, and every
   pair of red tiles. *)

(* The sorted distinct values [c] and [c + 1] of the coordinates [c], and the
   index of each: compressed cell [i] is the tile range from the [i]-th value
   to the next one, exclusive. *)
let compress coords =
  let values =
    List.concat_map (fun c -> [ c; c + 1 ]) coords |> List.sort_uniq compare
  in
  let index = Hashtbl.create (List.length values) in
  List.iteri (fun i c -> Hashtbl.replace index c i) values;
  (Array.of_list values, index)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let red =
    String.split_on_char '\n' text
    |> List.filter (fun line -> line <> "")
    |> List.map (fun line -> Scanf.sscanf line "%d,%d" (fun x y -> (x, y)))
    |> Array.of_list
  in
  let n = Array.length red in
  let xs, x_index = compress (Array.to_list (Array.map fst red)) in
  let ys, y_index = compress (Array.to_list (Array.map snd red)) in
  (* vertical edges: column, lowest and highest row *)
  let edges =
    List.init n (fun i -> (red.(i), red.((i + 1) mod n)))
    |> List.filter (fun ((ax, _), (bx, _)) -> ax = bx)
    |> List.map (fun ((x, ay), (_, by)) -> (x, min ay by, max ay by))
  in
  (* A tile of row [y] is in the polygon when it is in the closure of an
     inside run of the line just above the row or of the line just below it. *)
  let inside = Array.make_matrix (Array.length ys) (Array.length xs) false in
  ys
  |> Array.iteri (fun j y ->
         [ (fun lo hi -> lo <= y && y < hi); (fun lo hi -> lo < y && y <= hi) ]
         |> List.iter (fun crosses ->
                let rec fill = function
                  | a :: b :: rest ->
                      for i = Hashtbl.find x_index a to Hashtbl.find x_index b do
                        inside.(j).(i) <- true
                      done;
                      fill rest
                  | _ -> ()
                in
                edges
                |> List.filter (fun (_, lo, hi) -> crosses lo hi)
                |> List.map (fun (x, _, _) -> x)
                |> List.sort compare |> fill));
  (* sums.(j).(i): the inside cells in rows ..j - 1 and columns ..i - 1 *)
  let sums = Array.make_matrix (Array.length ys + 1) (Array.length xs + 1) 0 in
  inside
  |> Array.iteri (fun j row ->
         row
         |> Array.iteri (fun i cell ->
                sums.(j + 1).(i + 1) <-
                  sums.(j).(i + 1) + sums.(j + 1).(i) - sums.(j).(i)
                  + Bool.to_int cell));
  let cells =
    Array.map
      (fun (x, y) -> (Hashtbl.find x_index x, Hashtbl.find y_index y))
      red
  in
  let filled (ac, ar) (bc, br) =
    let x0 = min ac bc and x1 = max ac bc + 1 in
    let y0 = min ar br and y1 = max ar br + 1 in
    sums.(y1).(x1) - sums.(y0).(x1) - sums.(y1).(x0) + sums.(y0).(x0)
    = (x1 - x0) * (y1 - y0)
  in
  let part1 = ref 0 and part2 = ref 0 in
  for a = 0 to n - 1 do
    for b = a + 1 to n - 1 do
      let (ax, ay), (bx, by) = (red.(a), red.(b)) in
      let area = (abs (ax - bx) + 1) * (abs (ay - by) + 1) in
      part1 := max !part1 area;
      if filled cells.(a) cells.(b) then part2 := max !part2 area
    done
  done;
  Printf.printf "%d %d\n" !part1 !part2
