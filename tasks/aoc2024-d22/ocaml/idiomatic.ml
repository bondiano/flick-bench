(* aoc2024-d22, idiomatic: a hash table of totals keyed by a tuple of the
   four changes and a hash table as the set of sequences each buyer has
   already offered. *)

let p = 1000003
let mask = (1 lsl 24) - 1

let next s =
  let s = (s lxor (s lsl 6)) land mask in
  let s = (s lxor (s lsr 5)) land mask in
  (s lxor (s lsl 11)) land mask

let () =
  let initials =
    In_channel.with_open_bin Sys.argv.(1) In_channel.input_all
    |> String.split_on_char '\n'
    |> List.filter (fun line -> line <> "")
    |> List.map int_of_string
  in
  let totals = Hashtbl.create 65536 in
  let sum =
    List.fold_left
      (fun sum initial ->
        let secrets = Array.make 2001 initial in
        for i = 1 to 2000 do
          secrets.(i) <- next secrets.(i - 1)
        done;
        let prices = Array.map (fun s -> s mod 10) secrets in
        let changes = Array.init 2000 (fun i -> prices.(i + 1) - prices.(i)) in
        let seen = Hashtbl.create 2048 in
        for i = 4 to 2000 do
          let key = (changes.(i - 4), changes.(i - 3), changes.(i - 2), changes.(i - 1)) in
          if not (Hashtbl.mem seen key) then begin
            Hashtbl.add seen key ();
            let total = Option.value (Hashtbl.find_opt totals key) ~default:0 in
            Hashtbl.replace totals key (total + prices.(i))
          end
        done;
        (sum + secrets.(2000)) mod p)
      0 initials
  in
  let best = Hashtbl.fold (fun _ total best -> max best total) totals 0 in
  Printf.printf "%d %d\n" sum best
