(* aoc2024-d22, fast: flat arrays of 19^4 totals and buyer stamps, indexed
   by a rolling base-19 number of the last four changes. *)

let p = 1000003
let mask = (1 lsl 24) - 1
let seqs = 19 * 19 * 19 * 19

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let totals = Array.make seqs 0 in
  (* stamp.(k) = buyer marks sequence k as already offered by this buyer. *)
  let stamp = Array.make seqs 0 in
  let buyer = ref 0 and sum = ref 0 and s = ref 0 and digits = ref 0 in
  String.iter
    (fun c ->
      if c >= '0' && c <= '9' then begin
        s := (!s * 10) + Char.code c - 48;
        incr digits
      end
      else if c = '\n' && !digits > 0 then begin
        incr buyer;
        let b = !buyer in
        let x = ref !s in
        let price = ref (!x mod 10) and key = ref 0 in
        for i = 0 to 1999 do
          let v = (!x lxor (!x lsl 6)) land mask in
          let v = v lxor (v lsr 5) in
          let v = (v lxor (v lsl 11)) land mask in
          x := v;
          let q = v mod 10 in
          key := ((!key * 19) + q + 9 - !price) mod seqs;
          price := q;
          if i >= 3 && stamp.(!key) <> b then begin
            stamp.(!key) <- b;
            totals.(!key) <- totals.(!key) + q
          end
        done;
        sum := (!sum + !x) mod p;
        s := 0;
        digits := 0
      end)
    text;
  Printf.printf "%d %d\n" !sum (Array.fold_left max 0 totals)
