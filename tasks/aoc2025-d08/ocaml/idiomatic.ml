(* aoc2025-d08, idiomatic: pairs as (distance, i, j) tuples sorted with
   [compare], then a union-find with path compression and union by size.
   OCaml ints are 63-bit, enough for squared distances. *)

let rec find parent i =
  if parent.(i) = i then i
  else begin
    let root = find parent parent.(i) in
    parent.(i) <- root;
    root
  end

let () =
  let boxes =
    In_channel.with_open_bin Sys.argv.(1) In_channel.input_all
    |> String.split_on_char '\n'
    |> List.filter (fun line -> line <> "")
    |> List.map (fun line -> Scanf.sscanf line "%d,%d,%d" (fun x y z -> (x, y, z)))
    |> Array.of_list
  in
  let n = Array.length boxes in
  let distance (x1, y1, z1) (x2, y2, z2) =
    let sq d = d * d in
    sq (x1 - x2) + sq (y1 - y2) + sq (z1 - z2)
  in
  let pairs =
    List.init n (fun i ->
        List.init (n - i - 1) (fun k ->
            let j = i + 1 + k in
            (distance boxes.(i) boxes.(j), i, j)))
    |> List.concat |> List.sort compare
  in
  let parent = Array.init n Fun.id and size = Array.make n 1 in
  let count = ref n in
  (* joins the circuits of [a] and [b]; whether they were different *)
  let union a b =
    let a = find parent a and b = find parent b in
    if a = b then false
    else begin
      let big, small = if size.(a) >= size.(b) then (a, b) else (b, a) in
      parent.(small) <- big;
      size.(big) <- size.(big) + size.(small);
      decr count;
      true
    end
  in
  let top3 () =
    match
      List.init n Fun.id
      |> List.filter (fun i -> parent.(i) = i)
      |> List.map (fun i -> size.(i))
      |> List.sort (fun a b -> compare b a)
    with
    | a :: b :: c :: _ -> a * b * c
    | _ -> failwith "fewer than three circuits"
  in
  let x (x, _, _) = x in
  let rec connect k part1 = function
    | [] -> (part1, 0)
    | (_, i, j) :: rest ->
        let part1 = if k = n then top3 () else part1 in
        if union i j && !count = 1 then (part1, x boxes.(i) * x boxes.(j))
        else connect (k + 1) part1 rest
  in
  let part1, part2 = connect 0 0 pairs in
  Printf.printf "%d %d\n" part1 part2
