(* dist-crdt, fast: a replica keeps one sorted int array per element (with a
   separate length) whose entries are tag * 2 + removed, so a merge is one
   linear merge per element into a reused scratch array that is then swapped
   in, and a remove sets the flag bits. *)

let p = 1000003
let state = ref 0

let below k =
  state := !state * 48271 mod 2147483647;
  !state mod k

type replica = {
  counter : int array;
  sets : int array array;
  lens : int array;
  mutable seq : int;
}

let scratch = ref (Array.make 1024 0)

let merge_set r e b nb =
  if nb > 0 then begin
    let a = r.sets.(e) and na = r.lens.(e) in
    if Array.length !scratch < na + nb then scratch := Array.make (2 * (na + nb)) 0;
    let out = !scratch in
    let i = ref 0 and j = ref 0 and m = ref 0 in
    while !i < na && !j < nb do
      let x = a.(!i) and y = b.(!j) in
      let tx = x lsr 1 and ty = y lsr 1 in
      if tx < ty then begin
        out.(!m) <- x;
        incr i
      end
      else if ty < tx then begin
        out.(!m) <- y;
        incr j
      end
      else begin
        out.(!m) <- x lor y;
        incr i;
        incr j
      end;
      incr m
    done;
    Array.blit a !i out !m (na - !i);
    m := !m + na - !i;
    Array.blit b !j out !m (nb - !j);
    m := !m + nb - !j;
    scratch := a;
    r.sets.(e) <- out;
    r.lens.(e) <- !m
  end

let merge r q =
  for i = 0 to Array.length r.counter - 1 do
    r.counter.(i) <- max r.counter.(i) q.counter.(i)
  done;
  for e = 0 to Array.length r.sets - 1 do
    merge_set r e q.sets.(e) q.lens.(e)
  done

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let seed, n, ops, elements =
    Scanf.sscanf text " %d %d %d %d" (fun s n o e -> (s, n, o, e))
  in
  state := seed;
  let replicas =
    Array.init n (fun _ ->
        { counter = Array.make n 0; sets = Array.make elements [||];
          lens = Array.make elements 0; seq = 0 })
  in
  for _ = 1 to ops do
    let r = below n in
    let rep = replicas.(r) in
    let k = below 10 in
    if k <= 3 then rep.counter.(r) <- rep.counter.(r) + 1 + below 5
    else if k <= 6 then begin
      let e = below elements in
      rep.seq <- rep.seq + 1;
      let entry = ((r lsl 20) lor rep.seq) lsl 1 in
      let len = rep.lens.(e) in
      if Array.length rep.sets.(e) = len then begin
        let grown = Array.make (max 4 (2 * len)) 0 in
        Array.blit rep.sets.(e) 0 grown 0 len;
        rep.sets.(e) <- grown
      end;
      let set = rep.sets.(e) in
      let lo = ref 0 and hi = ref len in
      while !lo < !hi do
        let mid = (!lo + !hi) / 2 in
        if set.(mid) < entry then lo := mid + 1 else hi := mid
      done;
      Array.blit set !lo set (!lo + 1) (len - !lo);
      set.(!lo) <- entry;
      rep.lens.(e) <- len + 1
    end
    else if k <= 8 then begin
      let e = below elements in
      let set = rep.sets.(e) in
      for i = 0 to rep.lens.(e) - 1 do
        set.(i) <- set.(i) lor 1
      done
    end
    else begin
      let q = below n in
      if q <> r then merge rep replicas.(q)
    end
  done;
  let first = replicas.(0) in
  for q = 1 to n - 1 do
    merge first replicas.(q)
  done;
  let v = Array.fold_left ( + ) 0 first.counter mod p in
  let c = ref 0 and d = ref 0 in
  for e = 0 to elements - 1 do
    let live = ref 0 in
    for i = 0 to first.lens.(e) - 1 do
      live := !live + (first.sets.(e).(i) land 1 lxor 1)
    done;
    if !live > 0 then begin
      incr c;
      d := (!d + ((e + 1) * !live)) mod p
    end
  done;
  Printf.printf "%d %d %d\n" v !c !d
