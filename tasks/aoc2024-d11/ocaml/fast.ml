(* aoc2024-d11, fast: two preallocated open-addressing tables swapped every
   blink, cleared through their list of used slots; digit counts by a table
   of powers of ten. Stone values fit OCaml's 63-bit int. *)

let p = 1000003
let bits = 14
let size = 1 lsl bits
let mask = size - 1
let empty = -1
let pow10 =
  let a = Array.make 19 1 in
  for i = 1 to 18 do
    a.(i) <- a.(i - 1) * 10
  done;
  a

(* Stone value to count modulo [p], with linear probing. *)
type table = {
  keys : int array;
  counts : int array;
  used : int array;
  mutable len : int;
}

let table () =
  {
    keys = Array.make size empty;
    counts = Array.make size 0;
    used = Array.make (size / 2) 0;
    len = 0;
  }

let add t key count =
  let rec probe i =
    let k = t.keys.(i) in
    if k = key then begin
      let c = t.counts.(i) + count in
      t.counts.(i) <- (if c >= p then c - p else c)
    end
    else if k = empty then begin
      if t.len >= size / 2 then failwith "table more than half full";
      t.keys.(i) <- key;
      t.counts.(i) <- count;
      t.used.(t.len) <- i;
      t.len <- t.len + 1
    end
    else probe ((i + 1) land mask)
  in
  probe ((key * 0x1E3779B97F4A7C15) lsr (63 - bits) land mask)

let blink from into =
  for j = 0 to into.len - 1 do
    into.keys.(into.used.(j)) <- empty
  done;
  into.len <- 0;
  for j = 0 to from.len - 1 do
    let i = from.used.(j) in
    let n = from.keys.(i) and count = from.counts.(i) in
    if n = 0 then add into 1 count
    else begin
      let digits = ref 1 in
      while !digits < 19 && n >= pow10.(!digits) do
        incr digits
      done;
      if !digits land 1 = 0 then begin
        let div = pow10.(!digits / 2) in
        add into (n / div) count;
        add into (n mod div) count
      end
      else add into (n * 2024) count
    end
  done

let total t =
  let sum = ref 0 in
  for j = 0 to t.len - 1 do
    sum := (!sum + t.counts.(t.used.(j))) mod p
  done;
  !sum

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  match
    String.split_on_char ' ' (String.trim text) |> List.map int_of_string
  with
  | [] -> failwith "empty input"
  | blinks :: initial ->
      let cur = ref (table ()) and next = ref (table ()) in
      List.iter (fun n -> add !cur n 1) initial;
      let part1 = ref 0 in
      for i = 1 to blinks do
        blink !cur !next;
        let t = !cur in
        cur := !next;
        next := t;
        if i = 25 then part1 := total !cur
      done;
      Printf.printf "%d %d\n" !part1 (total !cur)
