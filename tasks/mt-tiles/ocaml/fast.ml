(* mt-tiles, fast: one domain per worker over interleaved rows, the escape loop
   inlined with per-worker accumulators and the real parts precomputed once. *)

let p = 1_000_003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let threads = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 1 in
  let width, height, maxiter =
    Scanf.sscanf text " %d %d %d" (fun w h m -> (w, h, m))
  in
  let cxs = Array.init width (fun px -> -10240 + (px * 14336 / width)) in
  let workers =
    Array.init threads (fun w ->
        Domain.spawn (fun () ->
            let s = ref 0 and n = ref 0 in
            let py = ref w in
            while !py < height do
              let cy = -6144 + (!py * 12288 / height) in
              for px = 0 to width - 1 do
                let cx = cxs.(px) in
                let x = ref 0 and y = ref 0 and i = ref 0 and go = ref true in
                while !go && !i < maxiter do
                  let x2 = (!x * !x) asr 12 and y2 = (!y * !y) asr 12 in
                  if x2 + y2 > 16384 then go := false
                  else begin
                    y := ((2 * !x * !y) asr 12) + cy;
                    x := x2 - y2 + cx;
                    incr i
                  end
                done;
                s := (!s + !i) mod p;
                if !i = maxiter then incr n
              done;
              py := !py + threads
            done;
            (!s, !n)))
  in
  let s, n =
    Array.fold_left
      (fun (s, n) d ->
        let ps, pn = Domain.join d in
        ((s + ps) mod p, n + pn))
      (0, 0) workers
  in
  Printf.printf "%d %d\n" s n
