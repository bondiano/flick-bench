(* aoc2024-d23, fast: names as codes 26*a + b (0..676), the neighbours of each
   code as a bit set of 11 words of 62 bits in one flat int array;
   Bron–Kerbosch over bit sets. *)

let n = 676
let bits = 62
let w = (n + bits - 1) / bits

(* Names starting with t have codes 494 .. 519. *)
let is_t c = c >= 494 && c < 520

let popcount word =
  let rec go v c = if v = 0 then c else go (v land (v - 1)) (c + 1) in
  go word 0

(* The position of the only set bit of [low]. *)
let ctz low =
  let rec go v k =
    if v = 1 then k
    else if v land 0xFFFFFFFF = 0 then go (v lsr 32) (k + 32)
    else if v land 0xFFFF = 0 then go (v lsr 16) (k + 16)
    else if v land 0xFF = 0 then go (v lsr 8) (k + 8)
    else go (v lsr 1) (k + 1)
  in
  go low 0

(* Calls [f] with every member of the words [word k] for k in 0 .. w-1. *)
let iter_bits word f =
  for k = 0 to w - 1 do
    let v = ref (word k) in
    while !v <> 0 do
      let low = !v land - !v in
      f k low ((k * bits) + ctz low);
      v := !v lxor low
    done
  done

let adj = Array.make (n * w) 0
let best = ref [||]

let is_empty s = Array.for_all (fun word -> word = 0) s

(* Keeps in [best] the largest maximal clique that extends the first [depth]
   codes of [r] with members of [p] and none of [x]. *)
let rec bron_kerbosch r depth p x =
  if is_empty p then begin
    if is_empty x && depth > Array.length !best then best := Array.sub r 0 depth
  end
  else begin
    let pivot = ref 0 and most = ref (-1) in
    iter_bits
      (fun k -> p.(k) lor x.(k))
      (fun _ _ u ->
        let c = ref 0 in
        for j = 0 to w - 1 do
          c := !c + popcount (p.(j) land adj.((u * w) + j))
        done;
        if !c > !most then begin
          pivot := u;
          most := !c
        end);
    let pivot = !pivot in
    iter_bits
      (fun k -> p.(k) land lnot adj.((pivot * w) + k))
      (fun k low v ->
        r.(depth) <- v;
        let near s = Array.init w (fun j -> s.(j) land adj.((v * w) + j)) in
        bron_kerbosch r (depth + 1) (near p) (near x);
        p.(k) <- p.(k) land lnot low;
        x.(k) <- x.(k) lor low)
  end

let () =
  let data = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let count = String.length data / 6 in
  let code i = (26 * (Char.code data.[i] - 97)) + Char.code data.[i + 1] - 97 in
  let everyone = Array.make w 0 in
  let set s base c = s.(base + (c / bits)) <- s.(base + (c / bits)) lor (1 lsl (c mod bits)) in
  let links =
    Array.init count (fun i ->
        let a = code (6 * i) and b = code ((6 * i) + 3) in
        set adj (a * w) b;
        set adj (b * w) a;
        set everyone 0 a;
        set everyone 0 b;
        (min a b, max a b))
  in
  let triangles = ref 0 in
  Array.iter
    (fun (a, b) ->
      let t = is_t a || is_t b in
      iter_bits
        (fun k -> adj.((a * w) + k) land adj.((b * w) + k))
        (fun _ _ c -> if c > b && (t || is_t c) then incr triangles))
    links;
  bron_kerbosch (Array.make (n + 1) 0) 0 everyone (Array.make w 0);
  let best = !best in
  Array.sort compare best;
  let checksum = ref 0 in
  Array.iteri (fun i c -> checksum := !checksum + ((i + 1) * c)) best;
  Printf.printf "%d %d %d\n" !triangles (Array.length best) !checksum
