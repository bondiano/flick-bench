(* render-table, fast: rows in flat int-array columns; one pass per query keeps
   the best k in a bounded max-heap of packed (cost lsl 32) lor id keys, adds
   into 16 per-category accumulators and sorts only the k kept keys at the
   end. *)

let p = 1_000_003

let state = ref 0

let below k =
  state := !state * 48_271 mod 2_147_483_647;
  !state mod k

(* Restores the max-heap order of heap.(0 .. size - 1) below the root. *)
let sift_down heap size =
  let i = ref 0 and continue = ref true in
  while !continue do
    let l = (2 * !i) + 1 in
    if l >= size then continue := false
    else begin
      let l = if l + 1 < size && heap.(l + 1) > heap.(l) then l + 1 else l in
      if heap.(l) <= heap.(!i) then continue := false
      else begin
        let t = heap.(!i) in
        heap.(!i) <- heap.(l);
        heap.(l) <- t;
        i := l
      end
    end
  done

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, queries = Scanf.sscanf text " %d %d %d" (fun s n q -> (s, n, q)) in
  state := seed;
  let category = Array.make n 0 and price = Array.make n 0 in
  let qty = Array.make n 0 and day = Array.make n 0 in
  for i = 0 to n - 1 do
    category.(i) <- below 16;
    price.(i) <- 1 + below 100_000;
    qty.(i) <- below 100;
    day.(i) <- below 365
  done;
  (* Sort costs, smaller first: descending price, descending qty, ascending day. *)
  let costs =
    [| Array.map (fun v -> 100_000 - v) price; Array.map (fun v -> 99 - v) qty; day |]
  in
  let heap = Array.make 64 0 and acc = Array.make 16 0 in
  let a = ref 0 and b = ref 0 in
  for _ = 1 to queries do
    let mask = 1 + below 65_535 in
    let lo = below 365 in
    let hi = lo + below (365 - lo) in
    let k = 1 + below 50 in
    let cost = costs.(below 3) in
    Array.fill acc 0 16 0;
    let size = ref 0 in
    for i = 0 to n - 1 do
      let c = category.(i) and d = day.(i) in
      if (mask lsr c) land 1 = 1 && d >= lo && d <= hi then begin
        acc.(c) <- acc.(c) + (price.(i) * qty.(i));
        let x = (cost.(i) lsl 32) lor i in
        if !size < k then begin
          let j = ref !size in
          incr size;
          while !j > 0 && heap.((!j - 1) / 2) < x do
            heap.(!j) <- heap.((!j - 1) / 2);
            j := (!j - 1) / 2
          done;
          heap.(!j) <- x
        end
        else if x < heap.(0) then begin
          heap.(0) <- x;
          sift_down heap !size
        end
      end
    done;
    let page = Array.sub heap 0 !size in
    Array.sort compare page;
    Array.iteri
      (fun j x -> a := (!a + ((j + 1) * ((x land 0xffffffff) + 1))) mod p)
      page;
    Array.iteri (fun c s -> b := (!b + ((c + 1) * (s mod p))) mod p) acc
  done;
  Printf.printf "%d %d\n" !a !b
