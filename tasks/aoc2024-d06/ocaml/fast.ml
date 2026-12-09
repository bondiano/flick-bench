(* aoc2024-d06, fast: flat byte grid, direction bit sets with generation
   stamps. *)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let width = String.index text '\n' in
  let height = String.length text / (width + 1) in
  let grid = Bytes.create (width * height) in
  for y = 0 to height - 1 do
    Bytes.blit_string text (y * (width + 1)) grid (y * width) width
  done;
  let start = Bytes.index grid '^' in
  let dx = [| 0; 1; 0; -1 |] and dy = [| -1; 0; 1; 0 |] in
  (* stamp.(i) = generation marks cell i as seen in this walk; dirs.(i) holds
     its direction bits. *)
  let stamp = Array.make (width * height) 0 in
  let dirs = Array.make (width * height) 0 in
  let generation = ref 0 in
  let path = Array.make (width * height) 0 and path_len = ref 0 in
  (* Whether the walk leaves the grid; with [record], appends new cells to
     [path]. *)
  let run record =
    incr generation;
    let g = !generation in
    let rec go x y d =
      let i = (y * width) + x in
      if stamp.(i) <> g then begin
        stamp.(i) <- g;
        dirs.(i) <- 0;
        if record then begin
          path.(!path_len) <- i;
          incr path_len
        end
      end;
      let bit = 1 lsl d in
      if dirs.(i) land bit <> 0 then false
      else begin
        dirs.(i) <- dirs.(i) lor bit;
        let nx = x + dx.(d) and ny = y + dy.(d) in
        if nx < 0 || ny < 0 || nx >= width || ny >= height then true
        else if Bytes.get grid ((ny * width) + nx) = '#' then
          go x y ((d + 1) land 3)
        else go nx ny d
      end
    in
    go (start mod width) (start / width) 0
  in
  ignore (run true);
  let loops = ref 0 in
  for k = 0 to !path_len - 1 do
    let c = path.(k) in
    if c <> start then begin
      Bytes.set grid c '#';
      if not (run false) then incr loops;
      Bytes.set grid c '.'
    end
  done;
  Printf.printf "%d %d\n" !path_len !loops
