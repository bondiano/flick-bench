// dist-crdt, fast: a replica keeps one sorted Int32Array per element whose
// entries are tag * 2 + removed, so a merge is one linear merge per element
// (into a reused scratch buffer) and a remove sets the flag bits.
import { readFileSync } from "node:fs";

const P = 1000003;
const [seed, n, ops, elements] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const EMPTY = new Int32Array(0);
let scratch = new Int32Array(1024);

// The union of a and b (equal tags OR their flags), as a new exact-size array.
function mergeSet(a, b) {
  if (b.length === 0) return a;
  if (a.length === 0) return b.slice();
  if (scratch.length < a.length + b.length) scratch = new Int32Array(2 * (a.length + b.length));
  const out = scratch;
  let i = 0;
  let j = 0;
  let m = 0;
  while (i < a.length && j < b.length) {
    const x = a[i];
    const y = b[j];
    if (x >> 1 < y >> 1) {
      out[m++] = x;
      i++;
    } else if (y >> 1 < x >> 1) {
      out[m++] = y;
      j++;
    } else {
      out[m++] = x | y;
      i++;
      j++;
    }
  }
  while (i < a.length) out[m++] = a[i++];
  while (j < b.length) out[m++] = b[j++];
  return out.slice(0, m);
}

function merge(r, q) {
  const rc = r.counter;
  const qc = q.counter;
  for (let i = 0; i < n; i++) if (qc[i] > rc[i]) rc[i] = qc[i];
  const rs = r.sets;
  const qs = q.sets;
  for (let e = 0; e < elements; e++) rs[e] = mergeSet(rs[e], qs[e]);
}

const replicas = Array.from({ length: n }, () => ({
  counter: new Int32Array(n),
  sets: new Array(elements).fill(EMPTY),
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
    const entry = (r * 2 ** 20 + rep.seq) * 2;
    const set = rep.sets[e];
    let lo = 0;
    let hi = set.length;
    while (lo < hi) {
      const mid = (lo + hi) >> 1;
      if (set[mid] < entry) lo = mid + 1;
      else hi = mid;
    }
    const next = new Int32Array(set.length + 1);
    next.set(set.subarray(0, lo));
    next[lo] = entry;
    next.set(set.subarray(lo), lo + 1);
    rep.sets[e] = next;
  } else if (k <= 8) {
    const set = rep.sets[below(elements)];
    for (let i = 0; i < set.length; i++) set[i] |= 1;
  } else {
    const q = below(n);
    if (q !== r) merge(rep, replicas[q]);
  }
}

const first = replicas[0];
for (let q = 1; q < n; q++) merge(first, replicas[q]);
let v = 0;
for (let i = 0; i < n; i++) v += first.counter[i];
let c = 0;
let d = 0;
for (let e = 0; e < elements; e++) {
  const set = first.sets[e];
  let live = 0;
  for (let i = 0; i < set.length; i++) live += (set[i] & 1) ^ 1;
  if (live > 0) {
    c++;
    d = (d + (e + 1) * live) % P;
  }
}
console.log(`${v % P} ${c} ${d}`);
