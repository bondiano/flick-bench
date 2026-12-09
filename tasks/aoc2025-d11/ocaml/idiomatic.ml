(* aoc2025-d11, idiomatic: hash tables from names to outputs, incoming
   counts and path counts; one topological order by Kahn's algorithm. *)

let p = 1000003

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let outputs = Hashtbl.create 1024 in
  let incoming = Hashtbl.create 1024 in
  let count tbl name = Option.value ~default:0 (Hashtbl.find_opt tbl name) in
  String.split_on_char '\n' text
  |> List.iter (fun line ->
         match String.split_on_char ':' line with
         | [ name; rest ] ->
             let outs = String.split_on_char ' ' (String.trim rest) in
             Hashtbl.replace outputs name outs;
             Hashtbl.replace incoming name (count incoming name);
             List.iter (fun o -> Hashtbl.replace incoming o (count incoming o + 1)) outs
         | _ -> ());
  let outputs_of name = Option.value ~default:[] (Hashtbl.find_opt outputs name) in
  let queue = Queue.create () in
  Hashtbl.iter (fun name n -> if n = 0 then Queue.add name queue) incoming;
  let order = ref [] in
  while not (Queue.is_empty queue) do
    let name = Queue.pop queue in
    order := name :: !order;
    List.iter
      (fun o ->
        let n = count incoming o - 1 in
        Hashtbl.replace incoming o n;
        if n = 0 then Queue.add o queue)
      (outputs_of name)
  done;
  (* part 1: paths from you; part 2: paths from svr by visited set
     (none, dac, fft, both) *)
  let paths = Hashtbl.create 1024 in
  let states = Hashtbl.create 1024 in
  Hashtbl.replace paths "you" 1;
  Hashtbl.replace states "svr" [| 1; 0; 0; 0 |];
  let states_of name =
    match Hashtbl.find_opt states name with
    | Some s -> s
    | None ->
        let s = Array.make 4 0 in
        Hashtbl.replace states name s;
        s
  in
  List.iter
    (fun name ->
      let here = count paths name in
      let from = states_of name in
      List.iter
        (fun o ->
          Hashtbl.replace paths o ((count paths o + here) mod p);
          let bit = match o with "dac" -> 1 | "fft" -> 2 | _ -> 0 in
          let into = states_of o in
          Array.iteri (fun seen c -> into.(seen lor bit) <- (into.(seen lor bit) + c) mod p) from)
        (outputs_of name))
    (List.rev !order);
  Printf.printf "%d %d\n" (count paths "out") (states_of "out").(3)
