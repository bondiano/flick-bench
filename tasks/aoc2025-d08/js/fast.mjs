// aoc2025-d08, fast: every pair packed into one 64-bit key (distance << 22 |
// i << 11 | j) in a BigUint64Array sorted in place; the keys are written and
// read as two 32-bit halves of the same buffer (little-endian), so no BigInt
// is made per pair. Flat Int32Array parent and size arrays.
import { readFileSync } from "node:fs";

const text = readFileSync(process.argv[2]);
const coords = [];
let v = 0;
for (const b of text) {
  if (b >= 48 && b <= 57) v = v * 10 + b - 48;
  else {
    coords.push(v);
    v = 0;
  }
}
const n = coords.length / 3;
if (n > 2048) throw new Error("at most 2048 boxes");
const m = (n * (n - 1)) / 2;
const buffer = new ArrayBuffer(m * 8);
const halves = new Uint32Array(buffer);
let t = 0;
for (let i = 0; i < n; i++) {
  const x = coords[3 * i];
  const y = coords[3 * i + 1];
  const z = coords[3 * i + 2];
  for (let j = i + 1; j < n; j++) {
    const dx = x - coords[3 * j];
    const dy = y - coords[3 * j + 1];
    const dz = z - coords[3 * j + 2];
    const d = dx * dx + dy * dy + dz * dz; // < 2^35, exact
    halves[t++] = (d % 1024) * 4194304 + i * 2048 + j;
    halves[t++] = Math.floor(d / 1024);
  }
}
new BigUint64Array(buffer).sort();

const parent = new Int32Array(n);
const size = new Int32Array(n).fill(1);
for (let i = 0; i < n; i++) parent[i] = i;
const find = (i) => {
  let root = i;
  while (parent[root] !== root) root = parent[root];
  while (parent[i] !== root) {
    const next = parent[i];
    parent[i] = root;
    i = next;
  }
  return root;
};

let circuits = n;
let part1 = 0;
let part2 = 0;
for (let k = 0; k < m; k++) {
  if (k === n) {
    let [t1, t2, t3] = [0, 0, 0];
    for (let r = 0; r < n; r++) {
      if (parent[r] !== r) continue;
      const s = size[r];
      if (s > t1) [t1, t2, t3] = [s, t1, t2];
      else if (s > t2) [t2, t3] = [s, t2];
      else if (s > t3) t3 = s;
    }
    part1 = t1 * t2 * t3;
  }
  const low = halves[2 * k];
  const i = (low >>> 11) & 2047;
  const j = low & 2047;
  let a = find(i);
  let b = find(j);
  if (a === b) continue;
  if (size[a] < size[b]) [a, b] = [b, a];
  parent[b] = a;
  size[a] += size[b];
  if (--circuits === 1) {
    part2 = coords[3 * i] * coords[3 * j];
    break;
  }
}
console.log(`${part1} ${part2}`);
