// aoc2024-d11, fast: two preallocated open-addressing tables swapped every
// blink, cleared through their list of used slots; digit counts by a table
// of powers of ten. Stone values stay below 2^53, so a Float64Array holds
// them exactly.
import { readFileSync } from "node:fs";

const P = 1000003;
const BITS = 14;
const SIZE = 1 << BITS;
const MASK = SIZE - 1;
const EMPTY = -1;
const POW10 = Array.from({ length: 17 }, (_, i) => 10 ** i);

function table() {
  return {
    keys: new Float64Array(SIZE).fill(EMPTY),
    counts: new Int32Array(SIZE),
    used: new Int32Array(SIZE / 2),
    size: 0,
  };
}

// The slot for key: a mix of its low and high 26-bit halves.
function slot(key) {
  const lo = key % 67108864;
  const hi = (key - lo) / 67108864;
  return (Math.imul(lo ^ Math.imul(hi, 0x27d4eb2d), 0x9e3779b1) >>> (32 - BITS)) & MASK;
}

function add(t, key, count) {
  let i = slot(key);
  for (;;) {
    const k = t.keys[i];
    if (k === key) {
      const c = t.counts[i] + count;
      t.counts[i] = c >= P ? c - P : c;
      return;
    }
    if (k === EMPTY) {
      if (t.size >= SIZE / 2) throw new Error("table more than half full");
      t.keys[i] = key;
      t.counts[i] = count;
      t.used[t.size++] = i;
      return;
    }
    i = (i + 1) & MASK;
  }
}

function blink(from, to) {
  for (let j = 0; j < to.size; j++) to.keys[to.used[j]] = EMPTY;
  to.size = 0;
  for (let j = 0; j < from.size; j++) {
    const i = from.used[j];
    const n = from.keys[i];
    const count = from.counts[i];
    if (n === 0) {
      add(to, 1, count);
      continue;
    }
    let digits = 1;
    while (digits < 17 && n >= POW10[digits]) digits++;
    if (digits % 2 === 0) {
      const div = POW10[digits / 2];
      const right = n % div;
      add(to, (n - right) / div, count);
      add(to, right, count);
    } else {
      add(to, n * 2024, count);
    }
  }
}

function total(t) {
  let sum = 0;
  for (let j = 0; j < t.size; j++) sum = (sum + t.counts[t.used[j]]) % P;
  return sum;
}

const [blinks, ...initial] = readFileSync(process.argv[2], "utf8").trim().split(" ").map(Number);
let cur = table();
let next = table();
for (const n of initial) add(cur, n, 1);
let part1 = 0;
for (let i = 1; i <= blinks; i++) {
  blink(cur, next);
  [cur, next] = [next, cur];
  if (i === 25) part1 = total(cur);
}
console.log(`${part1} ${total(cur)}`);
