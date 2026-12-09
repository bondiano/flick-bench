// render-table, fast: rows in flat typed-array columns; one pass per query
// keeps the best k in a bounded max-heap of packed cost * n + id keys, adds
// into 16 per-category accumulators and sorts only the k kept keys at the end.
import { readFileSync } from "node:fs";

const P = 1000003;

const [seed, n, queries] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
function below(k) {
  state = (state * 48271) % 2147483647;
  return state % k;
}

const category = new Int32Array(n);
const price = new Int32Array(n);
const qty = new Int32Array(n);
const day = new Int32Array(n);
for (let i = 0; i < n; i++) {
  category[i] = below(16);
  price[i] = 1 + below(100000);
  qty[i] = below(100);
  day[i] = below(365);
}
// Sort costs, smaller first: descending price, descending qty, ascending day.
const costs = [price.map((v) => 100000 - v), qty.map((v) => 99 - v), day];

// Packed keys stay below 2^53: cost < 100000 and id < n.
const heap = new Float64Array(64);
const acc = new Float64Array(16);

function siftDown(size) {
  let i = 0;
  for (;;) {
    let l = 2 * i + 1;
    if (l >= size) return;
    if (l + 1 < size && heap[l + 1] > heap[l]) l++;
    if (heap[l] <= heap[i]) return;
    const t = heap[i];
    heap[i] = heap[l];
    heap[l] = t;
    i = l;
  }
}

let A = 0;
let B = 0;
for (let q = 0; q < queries; q++) {
  const mask = 1 + below(65535);
  const lo = below(365);
  const hi = lo + below(365 - lo);
  const k = 1 + below(50);
  const cost = costs[below(3)];
  acc.fill(0);
  let size = 0;
  for (let i = 0; i < n; i++) {
    const c = category[i];
    const d = day[i];
    if (((mask >> c) & 1) === 0 || d < lo || d > hi) continue;
    acc[c] += price[i] * qty[i];
    const x = cost[i] * n + i;
    if (size < k) {
      let j = size++;
      heap[j] = x;
      while (j > 0 && heap[(j - 1) >> 1] < heap[j]) {
        const parent = (j - 1) >> 1;
        heap[j] = heap[parent];
        heap[parent] = x;
        j = parent;
      }
    } else if (x < heap[0]) {
      heap[0] = x;
      siftDown(size);
    }
  }
  const page = heap.subarray(0, size).sort();
  for (let j = 0; j < size; j++) A = (A + (j + 1) * ((page[j] % n) + 1)) % P;
  for (let c = 0; c < 16; c++) B = (B + (c + 1) * (acc[c] % P)) % P;
}
console.log(`${A} ${B}`);
