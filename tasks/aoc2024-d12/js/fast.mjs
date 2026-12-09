// aoc2024-d12, fast: a flat byte grid with a border of zero bytes (stride
// W + 2), so neighbours need no bounds checks; a visited array and one
// preallocated stack.
import { readFileSync } from "node:fs";

const text = readFileSync(process.argv[2]);
const w = text.indexOf(10);
const h = (text.length / (w + 1)) | 0;
const stride = w + 2;
const grid = new Uint8Array(stride * (h + 2));
for (let y = 0; y < h; y++) {
  grid.set(text.subarray(y * (w + 1), y * (w + 1) + w), (y + 1) * stride + 1);
}
const seen = new Uint8Array(grid.length);
const stack = new Int32Array(w * h);
let price = 0;
let discounted = 0;
for (let y = 1; y <= h; y++) {
  for (let x = 1; x <= w; x++) {
    const start = y * stride + x;
    if (seen[start]) continue;
    const c = grid[start];
    seen[start] = 1;
    stack[0] = start;
    let top = 1;
    let area = 0;
    let perimeter = 0;
    let corners = 0;
    while (top > 0) {
      const i = stack[--top];
      area++;
      const n = i - stride;
      const s = i + stride;
      const bn = grid[n] === c;
      const be = grid[i + 1] === c;
      const bs = grid[s] === c;
      const bw = grid[i - 1] === c;
      perimeter += 4 - bn - be - bs - bw;
      // A corner on each diagonal: outer when both sides towards it leave
      // the region, inner when both stay and the diagonal leaves.
      if (bn === be && (!bn || grid[n + 1] !== c)) corners++;
      if (be === bs && (!be || grid[s + 1] !== c)) corners++;
      if (bs === bw && (!bs || grid[s - 1] !== c)) corners++;
      if (bw === bn && (!bw || grid[n - 1] !== c)) corners++;
      if (bn && !seen[n]) {
        seen[n] = 1;
        stack[top++] = n;
      }
      if (be && !seen[i + 1]) {
        seen[i + 1] = 1;
        stack[top++] = i + 1;
      }
      if (bs && !seen[s]) {
        seen[s] = 1;
        stack[top++] = s;
      }
      if (bw && !seen[i - 1]) {
        seen[i - 1] = 1;
        stack[top++] = i - 1;
      }
    }
    price += area * perimeter;
    discounted += area * corners;
  }
}
console.log(`${price} ${discounted}`);
