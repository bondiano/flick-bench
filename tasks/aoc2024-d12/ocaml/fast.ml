(* aoc2024-d12, fast: a flat byte grid with a border of zero bytes (stride
   W + 2), so neighbours need no bounds checks; a visited array and one
   preallocated stack. *)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let w = String.index text '\n' in
  let h = String.length text / (w + 1) in
  let stride = w + 2 in
  let grid = Bytes.make (stride * (h + 2)) '\000' in
  for y = 0 to h - 1 do
    Bytes.blit_string text (y * (w + 1)) grid (((y + 1) * stride) + 1) w
  done;
  let seen = Bytes.make (Bytes.length grid) '\000' in
  let stack = Array.make (w * h) 0 in
  let top = ref 0 in
  let push j =
    Bytes.set seen j '\001';
    stack.(!top) <- j;
    incr top
  in
  let price = ref 0 and discounted = ref 0 in
  for y = 1 to h do
    for x = 1 to w do
      let start = (y * stride) + x in
      if Bytes.get seen start = '\000' then begin
        let c = Bytes.get grid start in
        push start;
        (* A corner on each diagonal: outer when both sides towards it leave
           the region, inner when both stay and the diagonal [d] leaves. *)
        let corner a b d = a = b && ((not a) || Bytes.get grid d <> c) in
        let area = ref 0 and perimeter = ref 0 and corners = ref 0 in
        while !top > 0 do
          decr top;
          let i = stack.(!top) in
          incr area;
          let n = i - stride and s = i + stride in
          let bn = Bytes.get grid n = c
          and be = Bytes.get grid (i + 1) = c
          and bs = Bytes.get grid s = c
          and bw = Bytes.get grid (i - 1) = c in
          perimeter :=
            !perimeter + 4 - Bool.to_int bn - Bool.to_int be - Bool.to_int bs
            - Bool.to_int bw;
          corners :=
            !corners
            + Bool.to_int (corner bn be (n + 1))
            + Bool.to_int (corner be bs (s + 1))
            + Bool.to_int (corner bs bw (s - 1))
            + Bool.to_int (corner bw bn (n - 1));
          if bn && Bytes.get seen n = '\000' then push n;
          if be && Bytes.get seen (i + 1) = '\000' then push (i + 1);
          if bs && Bytes.get seen s = '\000' then push s;
          if bw && Bytes.get seen (i - 1) = '\000' then push (i - 1)
        done;
        price := !price + (!area * !perimeter);
        discounted := !discounted + (!area * !corners)
      end
    done
  done;
  Printf.printf "%d %d\n" !price !discounted
