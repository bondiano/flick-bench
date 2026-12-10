(* render-signals, fast: forward and reverse edges in flat CSR int arrays, a
   hand-written binary min-heap of ids, and per-batch stamps for "written"
   and "queued" instead of clearing. *)

let p = 1000003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let nums =
    String.split_on_char ' ' (String.trim text)
    |> List.filter (( <> ) "")
    |> List.map int_of_string
  in
  let seed, n, batches, batch =
    match nums with
    | [ a; b; c; d ] -> (a, b, c, d)
    | _ -> failwith "the input is `seed signals batches batch`"
  in
  let state = ref seed in
  let below k =
    state := !state * 48271 mod 2147483647;
    !state mod k
  in
  let sources = n / 8 in
  let m = n - sources in
  let values = Array.make n 0 in
  for i = 0 to sources - 1 do
    values.(i) <- below 1000
  done;
  (* Derived signal j (id sources + j) reads dep.(start.(j) .. start.(j + 1) - 1). *)
  let start = Array.make (m + 1) 0 in
  let dep = Array.make (3 * m) 0 in
  let op = Array.make m 0 in
  let rev_start = Array.make (n + 1) 0 in
  let edges = ref 0 in
  for i = sources to n - 1 do
    let k = 1 + below 3 in
    for _ = 1 to k do
      let d = below i in
      dep.(!edges) <- d;
      incr edges;
      rev_start.(d + 1) <- rev_start.(d + 1) + 1
    done;
    start.(i - sources + 1) <- !edges;
    op.(i - sources) <- below 3
  done;
  let eval i =
    let j = i - sources in
    let lo = start.(j) and hi = start.(j + 1) in
    match op.(j) with
    | 0 ->
        let sum = ref 0 in
        for e = lo to hi - 1 do
          sum := !sum + values.(dep.(e))
        done;
        !sum mod 1000
    | 1 ->
        let best = ref 0 in
        for e = lo to hi - 1 do
          let v = values.(dep.(e)) in
          if v > !best then best := v
        done;
        !best
    | _ -> ((3 * values.(dep.(lo))) + values.(dep.(hi - 1))) mod 1000
  in
  for i = sources to n - 1 do
    values.(i) <- eval i
  done;
  for i = 0 to n - 1 do
    rev_start.(i + 1) <- rev_start.(i + 1) + rev_start.(i)
  done;
  (* Dependents of i: rev.(rev_start.(i) .. rev_start.(i + 1) - 1). *)
  let fill = Array.sub rev_start 0 n in
  let rev = Array.make !edges 0 in
  for j = 0 to m - 1 do
    for e = start.(j) to start.(j + 1) - 1 do
      let d = dep.(e) in
      rev.(fill.(d)) <- sources + j;
      fill.(d) <- fill.(d) + 1
    done
  done;
  let heap = Array.make n 0 and size = ref 0 in
  let push x =
    let i = ref !size in
    incr size;
    let continue = ref true in
    while !continue && !i > 0 do
      let up = (!i - 1) / 2 in
      if heap.(up) <= x then continue := false
      else (
        heap.(!i) <- heap.(up);
        i := up)
    done;
    heap.(!i) <- x
  in
  let pop () =
    let top = heap.(0) in
    decr size;
    let last = heap.(!size) and i = ref 0 and continue = ref true in
    while !continue do
      let c = (2 * !i) + 1 in
      if c >= !size then continue := false
      else
        let c = if c + 1 < !size && heap.(c + 1) < heap.(c) then c + 1 else c in
        if heap.(c) >= last then continue := false
        else (
          heap.(!i) <- heap.(c);
          i := c)
    done;
    heap.(!i) <- last;
    top
  in
  let written = Array.make sources 0 and before = Array.make sources 0 in
  let touched = Array.make batch 0 and queued = Array.make n 0 in
  let recomputed = ref 0 and h = ref 0 in
  for b = 1 to batches do
    let changed i =
      h := (!h + ((i + 1) * (values.(i) + 1))) mod p;
      for e = rev_start.(i) to rev_start.(i + 1) - 1 do
        let d = rev.(e) in
        if queued.(d) <> b then (
          queued.(d) <- b;
          push d)
      done
    in
    let count = ref 0 in
    for _ = 1 to batch do
      let s = below sources in
      if written.(s) <> b then (
        written.(s) <- b;
        before.(s) <- values.(s);
        touched.(!count) <- s;
        incr count);
      values.(s) <- below 1000
    done;
    for t = 0 to !count - 1 do
      let s = touched.(t) in
      if values.(s) <> before.(s) then changed s
    done;
    while !size > 0 do
      let i = pop () in
      incr recomputed;
      let v = eval i in
      if v <> values.(i) then (
        values.(i) <- v;
        changed i)
    done
  done;
  let f = ref 0 in
  for i = 0 to n - 1 do
    f := (!f + ((i + 1) * values.(i))) mod p
  done;
  Printf.printf "%d %d %d\n" !recomputed !h !f
