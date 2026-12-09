// aoc2024-d23, fast: names as codes 26*a + b (0..676), the neighbours of each
// code as a bit set of 22 32-bit words in one flat Int32Array; Bron–Kerbosch
// over bit sets.
import { readFileSync } from "node:fs";

const N = 676;
const W = 22;
// Names starting with t have codes T_FIRST .. T_FIRST + 25.
const T_FIRST = 26 * 19;
const isT = (c) => c >= T_FIRST && c < T_FIRST + 26;

const popcount = (v) => {
  v -= (v >>> 1) & 0x55555555;
  v = (v & 0x33333333) + ((v >>> 2) & 0x33333333);
  return (Math.imul((v + (v >>> 4)) & 0x0f0f0f0f, 0x01010101) >>> 24);
};
// The index of the lowest set bit of a nonzero word.
const lowest = (v) => 31 - Math.clz32(v & -v);

const data = readFileSync(process.argv[2]);
const adj = new Int32Array(N * W);
const everyone = new Int32Array(W);
const links = [];
for (let i = 0; i + 5 <= data.length; i += 6) {
  const a = 26 * (data[i] - 97) + (data[i + 1] - 97);
  const b = 26 * (data[i + 3] - 97) + (data[i + 4] - 97);
  adj[a * W + (b >> 5)] |= 1 << (b & 31);
  adj[b * W + (a >> 5)] |= 1 << (a & 31);
  everyone[a >> 5] |= 1 << (a & 31);
  everyone[b >> 5] |= 1 << (b & 31);
  links.push(a < b ? [a, b] : [b, a]);
}

let triangles = 0;
for (const [a, b] of links) {
  const t = isT(a) || isT(b);
  for (let k = 0; k < W; k++) {
    for (let word = adj[a * W + k] & adj[b * W + k]; word !== 0; word &= word - 1) {
      const c = k * 32 + lowest(word);
      if (c > b && (t || isT(c))) triangles++;
    }
  }
}

// The members of p that are neighbours of v.
function near(p, v) {
  const out = new Int32Array(W);
  for (let k = 0; k < W; k++) out[k] = p[k] & adj[v * W + k];
  return out;
}

const isEmpty = (s) => s.every((word) => word === 0);

// The larger of best and the largest maximal clique that extends r with
// members of p and none of x.
function bronKerbosch(r, p, x, best) {
  if (isEmpty(p)) return isEmpty(x) && r.length > best.length ? r.slice() : best;
  let pivot = 0;
  let most = -1;
  for (let k = 0; k < W; k++) {
    for (let word = p[k] | x[k]; word !== 0; word &= word - 1) {
      const u = k * 32 + lowest(word);
      let c = 0;
      for (let j = 0; j < W; j++) c += popcount(p[j] & adj[u * W + j]);
      if (c > most) [pivot, most] = [u, c];
    }
  }
  for (let k = 0; k < W; k++) {
    for (let word = p[k] & ~adj[pivot * W + k]; word !== 0; word &= word - 1) {
      const v = k * 32 + lowest(word);
      r.push(v);
      best = bronKerbosch(r, near(p, v), near(x, v), best);
      r.pop();
      p[k] &= ~(1 << (v & 31));
      x[k] |= 1 << (v & 31);
    }
  }
  return best;
}

const best = bronKerbosch([], everyone, new Int32Array(W), []).sort((a, b) => a - b);
const checksum = best.reduce((h, c, i) => h + (i + 1) * c, 0);
console.log(`${triangles} ${best.length} ${checksum}`);
