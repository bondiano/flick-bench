// aoc2025-d07, fast: two flat arrays of path counts, swapped between rows.
import { readFileSync } from "node:fs";

const P = 1000003;
const text = readFileSync(process.argv[2]);
const width = text.indexOf(10);
const height = Math.floor(text.length / (width + 1));
// A count is kept in 1..P (P standing for 0), so 0 marks a column without a beam.
let cur = new Int32Array(width);
let next = new Int32Array(width);
cur[text.indexOf(83)] = 1; // 'S'

// Adds n (in 1..P) to counts[i], keeping it in 1..P.
function add(counts, i, n) {
  const s = counts[i] + n;
  counts[i] = s > P ? s - P : s;
}

let hit = 0;
for (let y = 1; y < height; y++) {
  const base = y * (width + 1);
  for (let x = 0; x < width; x++) {
    const n = cur[x];
    if (n === 0) continue;
    cur[x] = 0;
    if (text[base + x] === 94) {
      // '^'
      hit++;
      add(next, x - 1, n);
      add(next, x + 1, n);
    } else {
      add(next, x, n);
    }
  }
  [cur, next] = [next, cur];
}
let total = 0;
for (const n of cur) total = (total + n) % P;
console.log(`${hit} ${total}`);
