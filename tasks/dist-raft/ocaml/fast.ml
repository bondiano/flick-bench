(* dist-raft, fast: node fields in parallel arrays, all logs in one flat
   array of packed entries (ticks slots per node) with explicit lengths;
   replication copies only the suffix after the common prefix. *)

let p = 1_000_003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let nums =
    String.split_on_char ' ' (String.trim text)
    |> List.filter (( <> ) "")
    |> List.map int_of_string
  in
  let seed, n, ticks, rate =
    match nums with
    | [ a; b; c; d ] -> (a, b, c, d)
    | _ -> failwith "the input is `seed nodes ticks rate`"
  in
  let cap = ticks in
  let state = ref seed in
  let below k =
    state := !state * 48271 mod 2147483647;
    !state mod k
  in
  let term = Array.make n 0 in
  let lead = Array.make n false in
  let side = Array.make n 0 in
  let len = Array.make n 0 in
  let commit = Array.make n 0 in
  (* an entry is term lsl 32 lor value *)
  let log = Array.make (n * cap) 0 in
  lead.(0) <- true;
  let truncated = ref 0 in
  for _ = 1 to ticks do
    if below rate = 0 then
      for i = 0 to n - 1 do
        side.(i) <- below 2
      done;
    let ones = ref 0 in
    for i = 0 to n - 1 do
      ones := !ones + side.(i)
    done;
    let maj = if !ones > n / 2 then 1 else 0 in
    let high = ref 0 and top = ref 0 and has = ref false in
    for i = 0 to n - 1 do
      if term.(i) > !top then top := term.(i);
      if side.(i) = maj && term.(i) > !high then high := term.(i)
    done;
    for i = 0 to n - 1 do
      if side.(i) = maj && lead.(i) && term.(i) = !high then has := true
    done;
    if not !has then begin
      let cand = ref (-1) and best_last = ref 0 and best_len = ref 0 in
      for i = 0 to n - 1 do
        if side.(i) = maj then begin
          let last = if len.(i) > 0 then log.((i * cap) + len.(i) - 1) lsr 32 else 0 in
          if !cand < 0 || last > !best_last || (last = !best_last && len.(i) > !best_len)
          then begin
            cand := i;
            best_last := last;
            best_len := len.(i)
          end;
          term.(i) <- !top + 1;
          lead.(i) <- false
        end
      done;
      lead.(!cand) <- true
    end;
    for i = 0 to n - 1 do
      if lead.(i) then begin
        log.((i * cap) + len.(i)) <- (term.(i) lsl 32) lor below 1_000_000;
        len.(i) <- len.(i) + 1
      end
    done;
    for i = 0 to n - 1 do
      if lead.(i) then begin
        let bi = i * cap and li = len.(i) in
        let j = ref 0 in
        while !j < n do
          let jj = !j in
          if jj <> i && side.(jj) = side.(i) then begin
            if term.(jj) > term.(i) then begin
              lead.(i) <- false;
              j := n
            end
            else begin
              term.(jj) <- term.(i);
              lead.(jj) <- false;
              let bj = jj * cap and lj = len.(jj) in
              let p = ref (min li lj) in
              while !p > 0 && log.(bi + !p - 1) lsr 32 <> log.(bj + !p - 1) lsr 32 do
                decr p
              done;
              truncated := !truncated + lj - !p;
              Array.blit log (bi + !p) log (bj + !p) (li - !p);
              len.(jj) <- li
            end
          end;
          incr j
        done
      end
    done;
    for i = 0 to n - 1 do
      let l = len.(i) in
      if lead.(i) && side.(i) = maj && l > 0 && log.((i * cap) + l - 1) lsr 32 = term.(i)
      then
        for j = 0 to n - 1 do
          if side.(j) = maj then commit.(j) <- l
        done
    done
  done;
  let c = ref 0 and lo = ref 0 in
  for i = 0 to n - 1 do
    if commit.(i) > !c then begin
      c := commit.(i);
      lo := i
    end
  done;
  let d = ref 0 in
  for k = 0 to !c - 1 do
    d := (!d + ((k + 1) * (log.((!lo * cap) + k) land 0xffffffff))) mod p
  done;
  Printf.printf "%d %d %d\n" !c !d !truncated
