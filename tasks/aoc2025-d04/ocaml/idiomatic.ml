(* aoc2025-d04, idiomatic: a hash table of roll positions, a hash table of
   neighbour counts and a Queue. *)

let offsets =
  [ (-1, -1); (0, -1); (1, -1); (-1, 0); (1, 0); (-1, 1); (0, 1); (1, 1) ]

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let rows =
    String.split_on_char '\n' text |> List.filter (fun line -> line <> "")
  in
  let rolls = Hashtbl.create 1024 in
  List.iteri
    (fun y row ->
      String.iteri
        (fun x c -> if c = '@' then Hashtbl.replace rolls (x, y) ())
        row)
    rows;
  (* The rolls around (x, y). *)
  let near (x, y) =
    List.filter_map
      (fun (dx, dy) ->
        let n = (x + dx, y + dy) in
        if Hashtbl.mem rolls n then Some n else None)
      offsets
  in
  let counts = Hashtbl.create 1024 in
  let queue = Queue.create () in
  Hashtbl.iter
    (fun p () ->
      let c = List.length (near p) in
      Hashtbl.replace counts p c;
      if c < 4 then Queue.add p queue)
    rolls;
  let accessible = Queue.length queue in
  let removed = ref 0 in
  while not (Queue.is_empty queue) do
    let p = Queue.pop queue in
    Hashtbl.remove rolls p;
    incr removed;
    List.iter
      (fun n ->
        let c = Hashtbl.find counts n - 1 in
        Hashtbl.replace counts n c;
        if c = 3 then Queue.add n queue)
      (near p)
  done;
  Printf.printf "%d %d\n" accessible !removed
