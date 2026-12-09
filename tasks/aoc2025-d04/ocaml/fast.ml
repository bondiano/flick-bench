(* aoc2025-d04, fast: flat arrays with a border of empty cells (stride
   W + 2), so neighbours need no bounds checks; a count array and one
   preallocated queue. *)

let () =
  let text = In_channel.with_open_bin Sys.argv.(1) In_channel.input_all in
  let w = String.index text '\n' in
  let h = String.length text / (w + 1) in
  let stride = w + 2 in
  let roll = Bytes.make (stride * (h + 2)) '\000' in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      if text.[(y * (w + 1)) + x] = '@' then
        Bytes.set roll (((y + 1) * stride) + x + 1) '\001'
    done
  done;
  let offsets =
    [| -stride - 1; -stride; -stride + 1; -1; 1; stride - 1; stride; stride + 1 |]
  in
  let count = Bytes.make (Bytes.length roll) '\000' in
  let queue = Array.make (w * h) 0 in
  let tail = ref 0 in
  for y = 1 to h do
    for i = (y * stride) + 1 to (y * stride) + w do
      if Bytes.get roll i <> '\000' then begin
        let c = ref 0 in
        for k = 0 to 7 do
          c := !c + Char.code (Bytes.get roll (i + offsets.(k)))
        done;
        Bytes.set count i (Char.chr !c);
        if !c < 4 then begin
          queue.(!tail) <- i;
          incr tail
        end
      end
    done
  done;
  let accessible = !tail in
  let head = ref 0 in
  while !head < !tail do
    let i = queue.(!head) in
    incr head;
    Bytes.set roll i '\000';
    for k = 0 to 7 do
      let j = i + offsets.(k) in
      if Bytes.get roll j <> '\000' then begin
        let c = Char.code (Bytes.get count j) - 1 in
        Bytes.set count j (Char.chr c);
        if c = 3 then begin
          queue.(!tail) <- j;
          incr tail
        end
      end
    done
  done;
  Printf.printf "%d %d\n" accessible !head
