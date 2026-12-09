(* aoc2024-d12, idiomatic: the grid as an array of rows, a hash table of
   visited positions and a flood fill with a Stack. *)

let neighbours = [ (0, -1); (1, 0); (0, 1); (-1, 0) ]
let diagonals = [ (1, -1); (1, 1); (-1, 1); (-1, -1) ]

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let grid =
    String.split_on_char '\n' text
    |> List.filter (fun line -> line <> "")
    |> Array.of_list
  in
  let height = Array.length grid and width = String.length grid.(0) in
  let at x y =
    if x < 0 || y < 0 || x >= width || y >= height then None
    else Some grid.(y).[x]
  in
  (* Corners of the region on cell (x, y): outer when both sides towards a
     diagonal leave the region, inner when both stay in it but the diagonal
     cell does not. *)
  let corners x y =
    let letter = at x y in
    List.length
      (List.filter
         (fun (dx, dy) ->
           let side = at (x + dx) y = letter
           and other = at x (y + dy) = letter
           and diagonal = at (x + dx) (y + dy) = letter in
           ((not side) && not other) || (side && other && not diagonal))
         diagonals)
  in
  let visited = Hashtbl.create 1024 in
  let price = ref 0 and discounted = ref 0 in
  for y = 0 to height - 1 do
    for x = 0 to width - 1 do
      if not (Hashtbl.mem visited (x, y)) then begin
        Hashtbl.add visited (x, y) ();
        let letter = at x y in
        let stack = Stack.create () in
        Stack.push (x, y) stack;
        let area = ref 0 and perimeter = ref 0 and sides = ref 0 in
        while not (Stack.is_empty stack) do
          let cx, cy = Stack.pop stack in
          incr area;
          sides := !sides + corners cx cy;
          List.iter
            (fun (dx, dy) ->
              let next = (cx + dx, cy + dy) in
              if at (fst next) (snd next) <> letter then incr perimeter
              else if not (Hashtbl.mem visited next) then begin
                Hashtbl.add visited next ();
                Stack.push next stack
              end)
            neighbours
        done;
        price := !price + (!area * !perimeter);
        discounted := !discounted + (!area * !sides)
      end
    done
  done;
  Printf.printf "%d %d\n" !price !discounted
