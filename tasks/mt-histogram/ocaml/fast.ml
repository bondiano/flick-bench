(* mt-histogram, fast: per-worker histograms preallocated before the domains
   start, Mersenne reduction for the minstd step and a mask for mod 1024. *)

let m = 2_147_483_647
let p = 1_000_003

let step s =
  let x = s * 48_271 in
  let r = (x land m) + (x lsr 31) in
  if r >= m then r - m else r

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let threads = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 1 in
  let seed, chunks, per_chunk =
    Scanf.sscanf text " %d %d %d" (fun s c n -> (s, c, n))
  in
  let hists = Array.init threads (fun _ -> Array.make 1024 0) in
  let workers =
    Array.init threads (fun w ->
        let hist = hists.(w) in
        Domain.spawn (fun () ->
            let acc = ref 0 in
            let c = ref w in
            while !c < chunks do
              let s = ref (1 + ((seed + (!c * 7919)) mod (m - 1))) in
              for _ = 1 to per_chunk do
                let v = step !s in
                s := v;
                let b = v land 1023 in
                hist.(b) <- hist.(b) + 1;
                acc := (!acc + (v mod p * (v mod 1009))) mod p
              done;
              c := !c + threads
            done;
            !acc))
  in
  let acc = Array.fold_left (fun acc d -> (acc + Domain.join d) mod p) 0 workers in
  let h = ref 0 in
  for b = 0 to 1023 do
    let n = Array.fold_left (fun n hist -> n + hist.(b)) 0 hists in
    h := (!h + (n mod p * (b + 1))) mod p
  done;
  Printf.printf "%d %d\n" !h acc
