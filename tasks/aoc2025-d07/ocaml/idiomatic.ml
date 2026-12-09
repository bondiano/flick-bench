(* aoc2025-d07, idiomatic: a hash table from beam column to its number of
   paths, a new one per row. *)

let p = 1000003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let rows =
    String.split_on_char '\n' text |> List.filter (fun line -> line <> "")
  in
  let first = List.hd rows in
  let beams = Hashtbl.create 16 in
  Hashtbl.replace beams (String.index first 'S') 1;
  let hit = ref 0 in
  let last =
    List.fold_left
      (fun beams row ->
        let next = Hashtbl.create 16 in
        let add x paths =
          let n = Option.value ~default:0 (Hashtbl.find_opt next x) in
          Hashtbl.replace next x ((n + paths) mod p)
        in
        Hashtbl.iter
          (fun x paths ->
            if row.[x] = '^' then begin
              incr hit;
              add (x - 1) paths;
              add (x + 1) paths
            end
            else add x paths)
          beams;
        next)
      beams (List.tl rows)
  in
  let total = Hashtbl.fold (fun _ paths t -> (t + paths) mod p) last 0 in
  Printf.printf "%d %d\n" !hit total
