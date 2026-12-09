(* aoc2024-d06, idiomatic: hash tables as sets of positions and
   (position, direction) states. *)

let dirs = [| (0, -1); (1, 0); (0, 1); (-1, 0) |]

(* Cells visited by the walk, or [None] when the walk loops. *)
let walk grid start extra =
  let height = Array.length grid and width = String.length grid.(0) in
  let visited = Hashtbl.create 16 and states = Hashtbl.create 16 in
  let rec go x y dir =
    Hashtbl.replace visited (x, y) ();
    if Hashtbl.mem states (x, y, dir) then None
    else begin
      Hashtbl.add states (x, y, dir) ();
      let dx, dy = dirs.(dir) in
      let nx = x + dx and ny = y + dy in
      if nx < 0 || ny < 0 || nx >= width || ny >= height then Some visited
      else if extra = Some (nx, ny) || grid.(ny).[nx] = '#' then
        go x y ((dir + 1) mod 4)
      else go nx ny dir
    end
  in
  go (fst start) (snd start) 0

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let grid =
    String.split_on_char '\n' text
    |> List.filter (fun line -> line <> "")
    |> Array.of_list
  in
  let start =
    Array.find_mapi
      (fun y row -> Option.map (fun x -> (x, y)) (String.index_opt row '^'))
      grid
    |> Option.get
  in
  let path = Option.get (walk grid start None) in
  let loops =
    Hashtbl.fold
      (fun cell () n ->
        if cell <> start && Option.is_none (walk grid start (Some cell)) then
          n + 1
        else n)
      path 0
  in
  Printf.printf "%d %d\n" (Hashtbl.length path) loops
