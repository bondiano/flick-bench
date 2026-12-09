(* mt-histogram, idiomatic: one domain per worker, chunk c goes to worker
   c mod T, partial results merged after join. *)

let m = 2_147_483_647
let p = 1_000_003

type partial = { hist : int array; mutable acc : int }

let chunk seed c per_chunk part =
  let s = ref (1 + ((seed + (c * 7919)) mod (m - 1))) in
  for _ = 1 to per_chunk do
    s := !s * 48_271 mod m;
    let b = !s mod 1024 in
    part.hist.(b) <- part.hist.(b) + 1;
    part.acc <- (part.acc + (!s mod p * (!s mod 1009))) mod p
  done

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let threads = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 1 in
  let seed, chunks, per_chunk =
    Scanf.sscanf text " %d %d %d" (fun s c n -> (s, c, n))
  in
  let partials =
    List.init threads (fun w ->
        Domain.spawn (fun () ->
            let part = { hist = Array.make 1024 0; acc = 0 } in
            let c = ref w in
            while !c < chunks do
              chunk seed !c per_chunk part;
              c := !c + threads
            done;
            part))
    |> List.map Domain.join
  in
  let hist = Array.make 1024 0 in
  let acc =
    List.fold_left
      (fun acc part ->
        Array.iteri (fun b n -> hist.(b) <- hist.(b) + n) part.hist;
        (acc + part.acc) mod p)
      0 partials
  in
  let _, h =
    Array.fold_left
      (fun (b, h) n -> (b + 1, (h + (n mod p * (b + 1))) mod p))
      (0, 0) hist
  in
  Printf.printf "%d %d\n" h acc
