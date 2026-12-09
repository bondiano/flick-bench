(* mt-tiles, idiomatic: one domain per worker, row py goes to worker py mod T,
   an escape function per pixel, partial (S, N) combined after join. *)

let p = 1_000_003

(* The escape count of the fixed-point point (cx, cy). *)
let escape cx cy maxiter =
  let rec go i x y =
    if i = maxiter then maxiter
    else
      let x2 = (x * x) asr 12 and y2 = (y * y) asr 12 in
      if x2 + y2 > 16384 then i
      else go (i + 1) (x2 - y2 + cx) (((2 * x * y) asr 12) + cy)
  in
  go 0 0 0

let rows width height maxiter threads w =
  let s = ref 0 and n = ref 0 in
  let py = ref w in
  while !py < height do
    let cy = -6144 + (!py * 12288 / height) in
    for px = 0 to width - 1 do
      let count = escape (-10240 + (px * 14336 / width)) cy maxiter in
      s := (!s + count) mod p;
      if count = maxiter then incr n
    done;
    py := !py + threads
  done;
  (!s, !n)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let threads = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 1 in
  let width, height, maxiter =
    Scanf.sscanf text " %d %d %d" (fun w h m -> (w, h, m))
  in
  let s, n =
    List.init threads (fun w ->
        Domain.spawn (fun () -> rows width height maxiter threads w))
    |> List.map Domain.join
    |> List.fold_left (fun (s, n) (ps, pn) -> ((s + ps) mod p, n + pn)) (0, 0)
  in
  Printf.printf "%d %d\n" s n
