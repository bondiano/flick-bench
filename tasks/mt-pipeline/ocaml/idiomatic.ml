(* mt-pipeline, idiomatic: a bounded channel of a Queue guarded by a mutex and
   two conditions, one domain per stage and per worker; one message per
   value. *)

let m = 2_147_483_647
let p = 1_000_003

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

let next s = s * 48_271 mod m

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let threads = if Array.length Sys.argv > 2 then int_of_string Sys.argv.(2) else 1 in
  let seed, items, capacity =
    Scanf.sscanf text " %d %d %d" (fun s n c -> (s, n, c))
  in
  let a = Chan.make capacity and b = Chan.make capacity in
  let producer =
    Domain.spawn (fun () ->
        let s = ref seed in
        for _ = 1 to items do
          s := next !s;
          Chan.send a !s
        done;
        Chan.close a)
  in
  let rec work () =
    match Chan.recv a with
    | Some v ->
        let w = ref v in
        for _ = 1 to 32 do
          w := next !w
        done;
        Chan.send b !w;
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
  let rec consume acc =
    match Chan.recv b with
    | Some w ->
        hist.(w mod 1024) <- hist.(w mod 1024) + 1;
        consume ((acc + (w mod p * (w mod 1009))) mod p)
    | None -> acc
  in
  let acc = consume 0 in
  Domain.join producer;
  Domain.join closer;
  let _, h =
    Array.fold_left
      (fun (b, h) n -> (b + 1, (h + (n mod p * (b + 1))) mod p))
      (0, 0) hist
  in
  Printf.printf "%d %d\n" h acc
