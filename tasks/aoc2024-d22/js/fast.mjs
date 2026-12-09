// aoc2024-d22, fast: flat typed arrays of 19^4 totals and buyer stamps,
// indexed by a rolling base-19 number of the last four changes.
import { readFileSync } from "node:fs";

const P = 1000003;
const MASK = (1 << 24) - 1;
const SEQS = 19 * 19 * 19 * 19;

const text = readFileSync(process.argv[2]);
const totals = new Int32Array(SEQS);
// stamp[k] === buyer marks sequence k as already offered by this buyer.
const stamp = new Int32Array(SEQS);
let buyer = 0;
let sum = 0;
let s = 0;
let digits = 0;
for (const b of text) {
  if (b >= 48 && b <= 57) {
    s = s * 10 + b - 48;
    digits++;
    continue;
  }
  if (b !== 10 || digits === 0) continue;
  buyer++;
  let price = s % 10;
  let key = 0;
  for (let i = 0; i < 2000; i++) {
    s = (s ^ (s << 6)) & MASK;
    s ^= s >> 5;
    s = (s ^ (s << 11)) & MASK;
    const q = s % 10;
    key = (key * 19 + q + 9 - price) % SEQS;
    price = q;
    if (i >= 3 && stamp[key] !== buyer) {
      stamp[key] = buyer;
      totals[key] += q;
    }
  }
  sum = (sum + s) % P;
  s = 0;
  digits = 0;
}
let best = 0;
for (const t of totals) if (t > best) best = t;
console.log(`${sum} ${best}`);
