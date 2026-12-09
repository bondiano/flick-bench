(* render-keyed-diff, fast: rows are dense ids; labels, versions and old
   positions live in arrays indexed by id with generation stamps, buffers are
   preallocated and reused, and an update bumps a version instead of comparing
   strings. *)

let adj =
  [| "quick"; "silent"; "brave"; "tiny"; "bright"; "calm"; "eager"; "fancy";
     "gentle"; "happy"; "jolly"; "kind"; "lively"; "merry"; "nimble"; "odd";
     "proud"; "quiet"; "rapid"; "witty" |]

let colour =
  [| "red"; "amber"; "green"; "teal"; "blue"; "indigo"; "violet"; "white";
     "black"; "grey" |]

let noun =
  [| "table"; "lamp"; "river"; "cloud"; "piano"; "garden"; "rocket"; "pencil";
     "window"; "bridge"; "candle"; "harbor" |]

let p = 1_000_003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, rounds = Scanf.sscanf text " %d %d %d" (fun s n r -> (s, n, r)) in
  (* Every round creates 2n + 10 rows; ids start at 1. *)
  let ids = (rounds * ((2 * n) + 10)) + 1 in
  let labels = Array.make ids "" and version = Array.make ids 0 in
  let next_id = ref 1 and state = ref seed in
  let below k =
    state := !state * 48_271 mod 2_147_483_647;
    !state mod k
  in
  let new_row () =
    let a = below 20 in
    let c = below 10 in
    let m = below 12 in
    let id = !next_id in
    incr next_id;
    labels.(id) <- String.concat " " [ adj.(a); colour.(c); noun.(m) ];
    id
  in
  (* The list never exceeds 2n + 10 rows. *)
  let cap = (2 * n) + 11 in
  let list = Array.make cap 0 and len = ref 0 in
  let old = Array.make cap 0 and old_len = ref 0 in
  let old_stamp = Array.make ids 0 and new_stamp = Array.make ids 0 in
  let old_pos = Array.make ids 0 and old_version = Array.make ids 0 in
  let tails = Array.make cap 0 in
  let generation = ref 0 in
  let inserted = ref 0 and removed = ref 0 and updated = ref 0 and moved = ref 0 in
  let snapshot () =
    incr generation;
    let g = !generation in
    Array.blit list 0 old 0 !len;
    old_len := !len;
    for i = 0 to !len - 1 do
      let id = list.(i) in
      old_stamp.(id) <- g;
      old_pos.(id) <- i;
      old_version.(id) <- version.(id)
    done
  in
  let diff () =
    let g = !generation in
    for i = 0 to !len - 1 do
      new_stamp.(list.(i)) <- g
    done;
    for i = 0 to !old_len - 1 do
      if new_stamp.(old.(i)) <> g then incr removed
    done;
    let tails_len = ref 0 and kept = ref 0 in
    for i = 0 to !len - 1 do
      let id = list.(i) in
      if old_stamp.(id) <> g then incr inserted
      else begin
        if old_version.(id) <> version.(id) then incr updated;
        incr kept;
        let v = old_pos.(id) in
        let lo = ref 0 and hi = ref !tails_len in
        while !lo < !hi do
          let mid = (!lo + !hi) lsr 1 in
          if tails.(mid) < v then lo := mid + 1 else hi := mid
        done;
        tails.(!lo) <- v;
        if !lo = !tails_len then incr tails_len
      end
    done;
    moved := !moved + !kept - !tails_len
  in
  let insert i id =
    Array.blit list i list (i + 1) (!len - i);
    list.(i) <- id;
    incr len
  in
  for _ = 1 to rounds do
    for k = 0 to 7 do
      snapshot ();
      (match k with
      | 0 ->
          for i = 0 to n - 1 do
            list.(i) <- new_row ()
          done;
          len := n
      | 1 ->
          let i = ref 0 in
          while !i < !len do
            let id = list.(!i) in
            labels.(id) <- labels.(id) ^ " !!!";
            version.(id) <- version.(id) + 1;
            i := !i + 10
          done
      | 2 ->
          if !len >= 4 then begin
            let last = !len - 2 in
            let t = list.(1) in
            list.(1) <- list.(last);
            list.(last) <- t
          end
      | 3 ->
          if !len > 0 then begin
            let i = below !len in
            Array.blit list (i + 1) list i (!len - i - 1);
            decr len
          end
      | 4 ->
          for i = !len to !len + n - 1 do
            list.(i) <- new_row ()
          done;
          len := !len + n
      | 5 ->
          let sorted = Array.sub list 0 !len in
          Array.stable_sort (fun a b -> String.compare labels.(a) labels.(b)) sorted;
          Array.blit sorted 0 list 0 !len
      | 6 ->
          let kept = ref 0 in
          for i = 0 to !len - 1 do
            let id = list.(i) in
            if id mod 3 <> 0 then begin
              list.(!kept) <- id;
              incr kept
            end
          done;
          len := !kept;
          for _ = 1 to 10 do
            let i = below (!len + 1) in
            insert i (new_row ())
          done
      | _ ->
          if !len > 2 * n then begin
            Array.blit list (!len - n) list 0 n;
            len := n
          end);
      diff ()
    done
  done;
  let h = ref 0 in
  for i = 0 to !len - 1 do
    let id = list.(i) in
    h := ((!h * 31) + (id mod p)) mod p;
    String.iter (fun b -> h := ((!h * 31) + Char.code b) mod p) labels.(id)
  done;
  Printf.printf "%d %d %d %d %d\n" !inserted !removed !updated !moved !h
