(* mt-pipeline, fast: the idiomatic pipeline with batches of 256 values per
   message (workers rewrite a batch in place and pass it on), the Mersenne
   reduction for the minstd step and a mask for mod 1024. *)

let m = 2_147_483_647
let p = 1_000_003
let batch = 256

module Chan = struct
  type 'a t = {
    items : 'a Queue.t;
    capacity : int;
    lock : Mutex.t;
    not_empty : Condition.t;
    not_full : Condition.t;
    mutable closed : bool;
  }

  let make capacity =
    {
      items = Queue.create ();
      capacity;
      lock = Mutex.create ();
      not_empty = Condition.create ();
      not_full = Condition.create ();
      closed = false;
    }

  let send c x =
    Mutex.protect c.lock (fun () ->
        while Queue.length c.items >= c.capacity do
          Condition.wait c.not_full c.lock
        done;
        Queue.push x c.items;
        Condition.signal c.not_empty)

  (* [None] once the channel is closed and drained. *)
  let recv c =
    Mutex.protect c.lock (fun () ->
        while Queue.is_empty c.items && not c.closed do
          Condition.wait c.not_empty c.lock
        done;
        let x = Queue.take_opt c.items in
        if x <> None then Condition.signal c.not_full;
        x)

  let close c =
    Mutex.protect c.lock (fun () ->
        c.closed <- true;
        Condition.broadcast c.not_empty)
end

let step s =
  let x = s * 48_271 in
  let r = (x land m) + (x lsr 31) in
  if r >= m then r - m else r

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let threads = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 1 in
  let seed, items, capacity =
    Scanf.sscanf text " %d %d %d" (fun s n c -> (s, n, c))
  in
  let a = Chan.make capacity and b = Chan.make capacity in
  let producer =
    Domain.spawn (fun () ->
        let s = ref seed and left = ref items in
        while !left > 0 do
          let vs =
            Array.init (min !left batch) (fun _ ->
                s := step !s;
                !s)
          in
          Chan.send a vs;
          left := !left - batch
        done;
        Chan.close a)
  in
  let rec work () =
    match Chan.recv a with
    | Some vs ->
        for i = 0 to Array.length vs - 1 do
          let w = ref vs.(i) in
          for _ = 1 to 32 do
            w := step !w
          done;
          vs.(i) <- !w
        done;
        Chan.send b vs;
        work ()
    | None -> ()
  in
  let workers = List.init threads (fun _ -> Domain.spawn work) in
  let closer =
    Domain.spawn (fun () ->
        List.iter Domain.join workers;
        Chan.close b)
  in
  let hist = Array.make 1024 0 in
  let acc = ref 0 in
  let rec consume () =
    match Chan.recv b with
    | Some ws ->
        Array.iter
          (fun w ->
            let i = w land 1023 in
            hist.(i) <- hist.(i) + 1;
            acc := (!acc + (w mod p * (w mod 1009))) mod p)
          ws;
        consume ()
    | None -> ()
  in
  consume ();
  Domain.join producer;
  Domain.join closer;
  let h = ref 0 in
  for i = 0 to 1023 do
    h := (!h + (hist.(i) mod p * (i + 1))) mod p
  done;
  Printf.printf "%d %d\n" !h !acc
