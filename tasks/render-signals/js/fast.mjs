// render-signals, fast: forward and reverse edges in flat CSR typed arrays,
// a binary min-heap of ids in an Int32Array, and per-batch stamps for
// "written" and "queued" instead of clearing.
import { readFileSync } from "node:fs";

const P = 1000003;

const [seed, n, batches, batch] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);
let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const sources = Math.floor(n / 8);
const m = n - sources;
const values = new Int32Array(n);
for (let i = 0; i < sources; i++) values[i] = below(1000);
// Derived signal j (id sources + j) reads dep[start[j] .. start[j + 1]).
const start = new Int32Array(m + 1);
const dep = new Int32Array(3 * m);
const op = new Int8Array(m);
const revStart = new Int32Array(n + 1);
let edges = 0;
for (let i = sources; i < n; i++) {
  const k = 1 + below(3);
  for (let t = 0; t < k; t++) {
    const d = below(i);
    dep[edges++] = d;
    revStart[d + 1]++;
  }
  start[i - sources + 1] = edges;
  op[i - sources] = below(3);
}

const evaluate = (i) => {
  const j = i - sources;
  const lo = start[j];
  const hi = start[j + 1];
  switch (op[j]) {
    case 0: {
      let sum = 0;
      for (let e = lo; e < hi; e++) sum += values[dep[e]];
      return sum % 1000;
    }
    case 1: {
      let best = 0;
      for (let e = lo; e < hi; e++) if (values[dep[e]] > best) best = values[dep[e]];
      return best;
    }
    default:
      return (3 * values[dep[lo]] + values[dep[hi - 1]]) % 1000;
  }
};
for (let i = sources; i < n; i++) values[i] = evaluate(i);
for (let i = 0; i < n; i++) revStart[i + 1] += revStart[i];
// Dependents of i: rev[revStart[i] .. revStart[i + 1]).
const fill = revStart.slice(0, n);
const rev = new Int32Array(edges);
for (let j = 0; j < m; j++) {
  for (let e = start[j]; e < start[j + 1]; e++) rev[fill[dep[e]]++] = sources + j;
}

const written = new Int32Array(sources);
const before = new Int32Array(sources);
const touched = new Int32Array(batch);
const queued = new Int32Array(n);
const heap = new Int32Array(n);
let size = 0;

const push = (x) => {
  let i = size++;
  while (i > 0) {
    const up = (i - 1) >> 1;
    if (heap[up] <= x) break;
    heap[i] = heap[up];
    i = up;
  }
  heap[i] = x;
};

const pop = () => {
  const top = heap[0];
  const last = heap[--size];
  let i = 0;
  for (;;) {
    let c = 2 * i + 1;
    if (c >= size) break;
    if (c + 1 < size && heap[c + 1] < heap[c]) c++;
    if (heap[c] >= last) break;
    heap[i] = heap[c];
    i = c;
  }
  heap[i] = last;
  return top;
};

let recomputed = 0;
let h = 0;
for (let b = 1; b <= batches; b++) {
  const changed = (i) => {
    h = (h + (i + 1) * (values[i] + 1)) % P;
    for (let e = revStart[i]; e < revStart[i + 1]; e++) {
      const d = rev[e];
      if (queued[d] !== b) {
        queued[d] = b;
        push(d);
      }
    }
  };
  let count = 0;
  for (let w = 0; w < batch; w++) {
    const s = below(sources);
    if (written[s] !== b) {
      written[s] = b;
      before[s] = values[s];
      touched[count++] = s;
    }
    values[s] = below(1000);
  }
  for (let t = 0; t < count; t++) {
    const s = touched[t];
    if (values[s] !== before[s]) changed(s);
  }
  while (size > 0) {
    const i = pop();
    recomputed++;
    const v = evaluate(i);
    if (v !== values[i]) {
      values[i] = v;
      changed(i);
    }
  }
}
let f = 0;
for (let i = 0; i < n; i++) f = (f + (i + 1) * values[i]) % P;
console.log(`${recomputed} ${h} ${f}`);
