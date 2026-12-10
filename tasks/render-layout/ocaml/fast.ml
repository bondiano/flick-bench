(* render-layout, fast: structure of int arrays. A node's size and position
   take two slots each, at 2 * v + axis (axis 0 is x and width, 1 is y and
   height), so rows and columns share one code path along the main axis
   axis.(v); the children are in CSR form (start, kids), ordered by id. *)

let p = 1_000_003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, edits = Scanf.sscanf text " %d %d %d" (fun s n e -> (s, n, e)) in
  let state = ref seed in
  let below k =
    state := !state * 48_271 mod 2_147_483_647;
    !state mod k
  in
  let parent = Array.make n (-1) and axis = Array.make n 0 in
  let pad = Array.make n 0 and gap = Array.make n 0 in
  let leaf = Array.make (2 * n) 0 and size = Array.make (2 * n) 0 in
  for i = 0 to n - 1 do
    if i > 0 then parent.(i) <- below i;
    axis.(i) <- below 2;
    leaf.(2 * i) <- 1 + below 100;
    leaf.((2 * i) + 1) <- 1 + below 30;
    pad.(i) <- below 5;
    gap.(i) <- below 4
  done;
  (* CSR: count, prefix-sum, then fill in id order so children stay sorted. *)
  let start = Array.make (n + 1) 0 and kids = Array.make (max (n - 1) 0) 0 in
  for i = 1 to n - 1 do
    start.(parent.(i) + 1) <- start.(parent.(i) + 1) + 1
  done;
  for v = 0 to n - 1 do
    start.(v + 1) <- start.(v + 1) + start.(v)
  done;
  let fill = Array.sub start 0 n in
  for i = 1 to n - 1 do
    let q = parent.(i) in
    kids.(fill.(q)) <- i;
    fill.(q) <- fill.(q) + 1
  done;
  let measure v =
    let s = start.(v) and e = start.(v + 1) in
    if s = e then begin
      size.(2 * v) <- leaf.(2 * v);
      size.((2 * v) + 1) <- leaf.((2 * v) + 1)
    end
    else begin
      let a = axis.(v) in
      let main = ref 0 and cross = ref 0 in
      for j = s to e - 1 do
        let c = kids.(j) in
        main := !main + size.((2 * c) + a);
        let x = size.((2 * c) + 1 - a) in
        if x > !cross then cross := x
      done;
      let pad2 = 2 * pad.(v) in
      size.((2 * v) + a) <- pad2 + !main + (gap.(v) * (e - s - 1));
      size.((2 * v) + 1 - a) <- pad2 + !cross
    end
  in
  (* Parents have smaller ids than their children: decreasing ids is bottom-up. *)
  for v = n - 1 downto 0 do
    measure v
  done;
  let s = ref 0 in
  for _ = 1 to edits do
    let v = below n in
    if start.(v) = start.(v + 1) then begin
      leaf.(2 * v) <- 1 + below 100;
      leaf.((2 * v) + 1) <- 1 + below 30
    end
    else gap.(v) <- below 4;
    let u = ref v in
    while !u >= 0 do
      measure !u;
      u := parent.(!u)
    done;
    s := (!s + (size.(0) * 31) + size.(1)) mod p
  done;
  (* Increasing ids is top-down. *)
  let pos = Array.make (2 * n) 0 in
  for v = 0 to n - 1 do
    let a = axis.(v) in
    let at = ref (pos.((2 * v) + a) + pad.(v)) in
    let cross = pos.((2 * v) + 1 - a) + pad.(v) in
    for j = start.(v) to start.(v + 1) - 1 do
      let c = kids.(j) in
      pos.((2 * c) + a) <- !at;
      pos.((2 * c) + 1 - a) <- cross;
      at := !at + size.((2 * c) + a) + gap.(v)
    done
  done;
  let d = ref 0 in
  for v = 0 to n - 1 do
    d :=
      (!d + (pos.(2 * v) * 31) + (pos.((2 * v) + 1) * 17) + (size.(2 * v) * 7)
     + size.((2 * v) + 1))
      mod p
  done;
  Printf.printf "%d %d\n" !s !d
