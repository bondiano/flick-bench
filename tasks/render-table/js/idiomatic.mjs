// render-table, idiomatic: an array of row objects; per query the library
// filter, a full sort of the selected rows with a comparator, the first k, and
// a group-by into a Map from category to its sum.
import { readFileSync } from "node:fs";

const P = 1000003;

const [seed, n, queries] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
function below(k) {
  state = (state * 48271) % 2147483647;
  return state % k;
}

const rows = Array.from({ length: n }, (_, id) => ({
  id,
  category: below(16),
  price: 1 + below(100000),
  qty: below(100),
  day: below(365),
}));

const orders = [
  (a, b) => b.price - a.price || a.id - b.id,
  (a, b) => b.qty - a.qty || a.id - b.id,
  (a, b) => a.day - b.day || a.id - b.id,
];

let A = 0;
let B = 0;
for (let q = 0; q < queries; q++) {
  const mask = 1 + below(65535);
  const lo = below(365);
  const hi = lo + below(365 - lo);
  const k = 1 + below(50);
  const key = below(3);
  const selected = rows.filter((r) => ((mask >> r.category) & 1) === 1 && r.day >= lo && r.day <= hi);
  const page = selected.toSorted(orders[key]).slice(0, k);
  A = page.reduce((d, r, j) => (d + (j + 1) * (r.id + 1)) % P, A);
  const sums = Map.groupBy(selected, (r) => r.category);
  for (const [c, group] of sums) {
    const s = group.reduce((t, r) => (t + r.price * r.qty) % P, 0);
    B = (B + (c + 1) * s) % P;
  }
}
console.log(`${A} ${B}`);
