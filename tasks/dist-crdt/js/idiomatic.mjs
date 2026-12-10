// dist-crdt, idiomatic: a replica is a counter array and two Maps from
// element to a Set of tags; a merge unions them.
import { readFileSync } from "node:fs";

const P = 1000003;
const [seed, n, ops, elements] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const setOf = (sets, e) => {
  let set = sets.get(e);
  if (!set) {
    set = new Set();
    sets.set(e, set);
  }
  return set;
};

const union = (into, from) => {
  for (const [e, tags] of from) {
    const set = setOf(into, e);
    for (const t of tags) set.add(t);
  }
};

const merge = (r, q) => {
  r.counter.forEach((c, i) => (r.counter[i] = Math.max(c, q.counter[i])));
  union(r.adds, q.adds);
  union(r.removed, q.removed);
};

const replicas = Array.from({ length: n }, () => ({
  counter: new Array(n).fill(0),
  adds: new Map(),
  removed: new Map(),
  seq: 0,
}));

for (let s = 0; s < ops; s++) {
  const r = below(n);
  const rep = replicas[r];
  const k = below(10);
  if (k <= 3) {
    rep.counter[r] += 1 + below(5);
  } else if (k <= 6) {
    const e = below(elements);
    rep.seq++;
    setOf(rep.adds, e).add(r * 2 ** 20 + rep.seq);
  } else if (k <= 8) {
    const e = below(elements);
    const tags = rep.adds.get(e);
    if (tags) {
      const gone = setOf(rep.removed, e);
      for (const t of tags) gone.add(t);
    }
  } else {
    const q = below(n);
    if (q !== r) merge(rep, replicas[q]);
  }
}

const [first, ...rest] = replicas;
for (const q of rest) merge(first, q);
const v = first.counter.reduce((a, b) => a + b, 0) % P;
let c = 0;
let d = 0;
for (let e = 0; e < elements; e++) {
  const gone = first.removed.get(e) ?? new Set();
  const live = [...(first.adds.get(e) ?? [])].filter((t) => !gone.has(t)).length;
  if (live > 0) {
    c++;
    d = (d + (e + 1) * live) % P;
  }
}
console.log(`${v} ${c} ${d}`);
