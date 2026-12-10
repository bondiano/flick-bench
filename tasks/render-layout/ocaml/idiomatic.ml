(* render-layout, idiomatic: records with mutable fields, each with its own
   list of children, and an array of all nodes by id. *)

type axis = Row | Column

type node = {
  parent : int;  (* -1 for the root *)
  axis : axis;
  mutable w : int;
  mutable h : int;
  pad : int;
  mutable gap : int;
  mutable children : node list;
  mutable width : int;
  mutable height : int;
  mutable x : int;
  mutable y : int;
}

let p = 1_000_003

(* Sets the size of [nd] from its children's current sizes. *)
let measure nd =
  match nd.children with
  | [] ->
      nd.width <- nd.w;
      nd.height <- nd.h
  | kids -> (
      let sum f = List.fold_left (fun acc c -> acc + f c) 0 kids in
      let most f = List.fold_left (fun acc c -> max acc (f c)) 0 kids in
      let edge = 2 * nd.pad and gaps = nd.gap * (List.length kids - 1) in
      match nd.axis with
      | Row ->
          nd.width <- edge + sum (fun c -> c.width) + gaps;
          nd.height <- edge + most (fun c -> c.height)
      | Column ->
          nd.width <- edge + most (fun c -> c.width);
          nd.height <- edge + sum (fun c -> c.height) + gaps)

let place_children nd =
  List.fold_left
    (fun (x, y) c ->
      c.x <- x;
      c.y <- y;
      match nd.axis with
      | Row -> (x + c.width + nd.gap, y)
      | Column -> (x, y + c.height + nd.gap))
    (nd.x + nd.pad, nd.y + nd.pad)
    nd.children
  |> ignore

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, edits = Scanf.sscanf text " %d %d %d" (fun s n e -> (s, n, e)) in
  let state = ref seed in
  let below k =
    state := !state * 48_271 mod 2_147_483_647;
    !state mod k
  in
  (* Array.init draws the nodes in id order. *)
  let nodes =
    Array.init n (fun i ->
        let parent = if i > 0 then below i else -1 in
        let axis = if below 2 = 0 then Row else Column in
        let w = 1 + below 100 in
        let h = 1 + below 30 in
        let pad = below 5 in
        let gap = below 4 in
        { parent; axis; w; h; pad; gap; children = [];
          width = 0; height = 0; x = 0; y = 0 })
  in
  (* Going down from the last id keeps each child list in id order. *)
  for i = n - 1 downto 1 do
    let q = nodes.(nodes.(i).parent) in
    q.children <- nodes.(i) :: q.children
  done;
  (* A parent's id is below its children's: decreasing ids is bottom-up. *)
  for i = n - 1 downto 0 do
    measure nodes.(i)
  done;
  let root = nodes.(0) in
  let s = ref 0 in
  for _ = 1 to edits do
    let v = nodes.(below n) in
    if v.children = [] then begin
      v.w <- 1 + below 100;
      v.h <- 1 + below 30
    end
    else v.gap <- below 4;
    let rec up nd =
      measure nd;
      if nd.parent >= 0 then up nodes.(nd.parent)
    in
    up v;
    s := (!s + (root.width * 31) + root.height) mod p
  done;
  (* Increasing ids is top-down. *)
  Array.iter place_children nodes;
  let d =
    Array.fold_left
      (fun d v -> (d + (v.x * 31) + (v.y * 17) + (v.width * 7) + v.height) mod p)
      0 nodes
  in
  Printf.printf "%d %d\n" !s d
