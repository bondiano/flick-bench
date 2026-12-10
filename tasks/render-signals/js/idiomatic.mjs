// render-signals, idiomatic: signal objects with dependency and dependent
// arrays, a Map of each batch's writes, a Set of queued ids and a binary
// min-heap of ids (JavaScript has no built-in priority queue).
import { readFileSync } from "node:fs";

const P = 1000003;

class MinHeap {
  items = [];

  get size() {
    return this.items.length;
  }

  push(x) {
    const a = this.items;
    a.push(x);
    let i = a.length - 1;
    while (i > 0) {
      const up = (i - 1) >> 1;
      if (a[up] <= a[i]) break;
      [a[up], a[i]] = [a[i], a[up]];
      i = up;
    }
  }

  pop() {
    const a = this.items;
    const top = a[0];
    const last = a.pop();
    if (a.length > 0) {
      a[0] = last;
      let i = 0;
      for (;;) {
        const l = 2 * i + 1;
        const r = l + 1;
        let m = i;
        if (l < a.length && a[l] < a[m]) m = l;
        if (r < a.length && a[r] < a[m]) m = r;
        if (m === i) break;
        [a[m], a[i]] = [a[i], a[m]];
        i = m;
      }
    }
    return top;
  }
}

const [seed, n, batches, batch] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);
let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const sources = Math.floor(n / 8);
const signals = [];
for (let i = 0; i < sources; i++) signals.push({ value: below(1000), deps: [], op: -1, dependents: [] });
for (let i = sources; i < n; i++) {
  const k = 1 + below(3);
  const deps = Array.from({ length: k }, () => below(i));
  signals.push({ value: 0, deps, op: below(3), dependents: [] });
}

const evaluate = ({ deps, op }) => {
  const vals = deps.map((d) => signals[d].value);
  if (op === 0) return vals.reduce((a, b) => a + b, 0) % 1000;
  if (op === 1) return Math.max(...vals);
  return (3 * vals[0] + vals[vals.length - 1]) % 1000;
};

signals.forEach((s, i) => {
  if (i < sources) return;
  s.value = evaluate(s);
  for (const d of s.deps) signals[d].dependents.push(i);
});

let recomputed = 0;
let h = 0;
for (let b = 0; b < batches; b++) {
  const writes = new Map();
  for (let w = 0; w < batch; w++) {
    const s = below(sources);
    writes.set(s, below(1000));
  }
  const queue = new MinHeap();
  const queued = new Set();
  const changed = (i) => {
    h = (h + (i + 1) * (signals[i].value + 1)) % P;
    for (const d of signals[i].dependents) {
      if (!queued.has(d)) {
        queued.add(d);
        queue.push(d);
      }
    }
  };
  for (const [s, v] of writes) {
    if (signals[s].value !== v) {
      signals[s].value = v;
      changed(s);
    }
  }
  while (queue.size > 0) {
    const i = queue.pop();
    recomputed++;
    const v = evaluate(signals[i]);
    if (v !== signals[i].value) {
      signals[i].value = v;
      changed(i);
    }
  }
}
const f = signals.reduce((acc, s, i) => (acc + (i + 1) * s.value) % P, 0);
console.log(`${recomputed} ${h} ${f}`);
