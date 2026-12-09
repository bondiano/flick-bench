// aoc2024-d16, fast: flat cost arrays over states cell*4+facing and a
// hand-written binary heap of packed keys cost*K + state in a Float64Array
// (K a power of two, so the keys stay exact doubles).
import { readFileSync } from "node:fs";

const UNSEEN = 0x7fffffff;

const text = readFileSync(process.argv[2]);
const width = text.indexOf(10);
const grid = new Uint8Array(text.length);
let size = 0;
for (const b of text) if (b !== 10 && b !== 13) grid[size++] = b;
const start = grid.indexOf(83); // 'S'
const end = grid.indexOf(69); // 'E'
const states = size * 4;
let K = 1;
while (K < states) K *= 2;

let heap = new Float64Array(1024);
let len = 0;

function push(key) {
  if (len === heap.length) {
    const bigger = new Float64Array(len * 2);
    bigger.set(heap);
    heap = bigger;
  }
  let i = len++;
  while (i > 0) {
    const parent = (i - 1) >> 1;
    if (heap[parent] <= key) break;
    heap[i] = heap[parent];
    i = parent;
  }
  heap[i] = key;
}

function pop() {
  const top = heap[0];
  const last = heap[--len];
  let i = 0;
  for (;;) {
    let child = 2 * i + 1;
    if (child >= len) break;
    if (child + 1 < len && heap[child + 1] < heap[child]) child++;
    if (heap[child] >= last) break;
    heap[i] = heap[child];
    i = child;
  }
  heap[i] = last;
  return top;
}

// The cheapest cost of every state from the seeds, where a step moves from
// cell c facing d to c + steps[d].
function search(seeds, steps) {
  const dist = new Int32Array(states).fill(UNSEEN);
  const relax = (t, next) => {
    if (next < dist[t]) {
      dist[t] = next;
      push(next * K + t);
    }
  };
  for (const s of seeds) {
    dist[s] = 0;
    push(s);
  }
  while (len > 0) {
    const key = pop();
    const cost = Math.floor(key / K);
    const s = key - cost * K;
    if (cost > dist[s]) continue;
    const c = s >> 2;
    const d = s & 3;
    const ahead = c + steps[d];
    if (grid[ahead] !== 35) relax(ahead * 4 + d, cost + 1);
    relax(c * 4 + ((d + 1) & 3), cost + 1000);
    relax(c * 4 + ((d + 3) & 3), cost + 1000);
  }
  return dist;
}

const forward = search([start * 4], [1, width, -1, -width]);
const ends = [0, 1, 2, 3].map((d) => end * 4 + d);
const backward = search(ends, [-1, -width, 1, width]);
let best = UNSEEN;
for (const s of ends) best = Math.min(best, forward[s]);
let tiles = 0;
for (let c = 0; c < size; c++) {
  for (let d = 0; d < 4; d++) {
    const f = forward[c * 4 + d];
    const b = backward[c * 4 + d];
    if (f !== UNSEEN && b !== UNSEEN && f + b === best) {
      tiles++;
      break;
    }
  }
}
console.log(`${best} ${tiles}`);
