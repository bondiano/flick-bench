(* aoc2024-d23, idiomatic: a map from each name to the set of its neighbours'
   names; Bron–Kerbosch over persistent sets of names. *)

module Names = Set.Make (String)
module Graph = Map.Make (String)

let neighbours graph name =
  Option.value ~default:Names.empty (Graph.find_opt name graph)

(* The larger of [best] and the largest maximal clique that extends [r] with
   members of [p] and none of [x]. *)
let rec bron_kerbosch graph r p x best =
  if Names.is_empty p then
    if Names.is_empty x && List.length r > List.length best then r else best
  else
    let most u (pivot, n) =
      let c = Names.cardinal (Names.inter p (neighbours graph u)) in
      if c > n then (u, c) else (pivot, n)
    in
    let pivot, _ = Names.fold most (Names.union p x) ("", -1) in
    let candidates = Names.diff p (neighbours graph pivot) in
    let _, _, best =
      Names.fold
        (fun v (p, x, best) ->
          let near = neighbours graph v in
          let best =
            bron_kerbosch graph (v :: r) (Names.inter p near)
              (Names.inter x near) best
          in
          (Names.remove v p, Names.add v x, best))
        candidates (p, x, best)
    in
    best

let code name =
  (26 * (Char.code name.[0] - Char.code 'a')) + Char.code name.[1] - Char.code 'a'

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let links =
    String.split_on_char '\n' text
    |> List.filter (fun line -> line <> "")
    |> List.map (fun line ->
           match String.split_on_char '-' line with
           | [ a; b ] -> (min a b, max a b)
           | _ -> failwith "a link")
  in
  let add a b graph = Graph.add a (Names.add b (neighbours graph a)) graph in
  let graph =
    List.fold_left (fun g (a, b) -> add a b (add b a g)) Graph.empty links
  in
  let starts_t name = name.[0] = 't' in
  let triangles =
    List.fold_left
      (fun n (a, b) ->
        let t = starts_t a || starts_t b in
        Names.fold
          (fun c n -> if c > b && (t || starts_t c) then n + 1 else n)
          (Names.inter (neighbours graph a) (neighbours graph b))
          n)
      0 links
  in
  let everyone = Graph.fold (fun name _ s -> Names.add name s) graph Names.empty in
  let best =
    List.sort compare (bron_kerbosch graph [] everyone Names.empty [])
  in
  let checksum = List.fold_left ( + ) 0 (List.mapi (fun i n -> (i + 1) * code n) best) in
  Printf.printf "%d %d %d\n" triangles (List.length best) checksum
