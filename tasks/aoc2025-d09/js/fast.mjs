// aoc2025-d09, fast: sorted typed arrays of coordinates searched by
// bisection, the vertical edges sorted by column once, one flat typed array of
// prefix sums. Areas stay below 2^53, so plain numbers hold them.
import { readFileSync } from "node:fs";

const data = readFileSync(process.argv[2]);
const px = [];
const py = [];
let x = 0;
let v = 0;
for (const b of data) {
  if (b >= 48 && b <= 57) v = v * 10 + b - 48;
  else if (b === 44) [x, v] = [v, 0];
  else if (b === 10) {
    px.push(x);
    py.push(v);
    v = 0;
  }
}
const n = px.length;

// The sorted distinct values c and c + 1 of the coordinates c: compressed
// cell i is the tile range values[i] .. values[i + 1] - 1.
function compress(coords) {
  const all = new Int32Array(2 * coords.length);
  coords.forEach((c, i) => {
    all[2 * i] = c;
    all[2 * i + 1] = c + 1;
  });
  all.sort();
  let m = 0;
  for (let i = 0; i < all.length; i++) if (i === 0 || all[i] !== all[m - 1]) all[m++] = all[i];
  return all.subarray(0, m);
}

// The position of v in the sorted array values, which holds it.
function index(values, v) {
  let lo = 0;
  let hi = values.length;
  while (hi - lo > 1) {
    const mid = (lo + hi) >> 1;
    if (values[mid] <= v) lo = mid;
    else hi = mid;
  }
  return lo;
}

const xs = compress(px);
const ys = compress(py);
const edges = [];
for (let i = 0; i < n; i++) {
  const j = (i + 1) % n;
  if (px[i] === px[j]) edges.push([index(xs, px[i]), Math.min(py[i], py[j]), Math.max(py[i], py[j])]);
}
edges.sort((a, b) => a[0] - b[0]);
const ecol = Int32Array.from(edges, (e) => e[0]);
const elo = Int32Array.from(edges, (e) => e[1]);
const ehi = Int32Array.from(edges, (e) => e[2]);

// Sets row over the closed runs that the edges crossing the line between rows
// t and t + 1 cut from it.
function mark(row, t) {
  let start = -1;
  for (let k = 0; k < ecol.length; k++) {
    if (elo[k] <= t && t < ehi[k]) {
      if (start < 0) start = ecol[k];
      else {
        row.fill(1, start, ecol[k] + 1);
        start = -1;
      }
    }
  }
}

// sums[j * stride + i]: the inside cells in rows ..j - 1 and columns ..i - 1.
// A tile of row y is inside when it is in the closure of an inside run of
// the line just above the row or of the line just below it.
const w = xs.length;
const stride = w + 1;
const sums = new Int32Array((ys.length + 1) * stride);
const row = new Uint8Array(w);
for (let j = 0; j < ys.length; j++) {
  row.fill(0);
  mark(row, ys[j]);
  mark(row, ys[j] - 1);
  const prev = j * stride;
  const base = prev + stride;
  let acc = 0;
  for (let i = 0; i < w; i++) {
    acc += row[i];
    sums[base + i + 1] = sums[prev + i + 1] + acc;
  }
}

const cols = Int32Array.from(px, (c) => index(xs, c));
const rows = Int32Array.from(py, (c) => index(ys, c));
let part1 = 0;
let part2 = 0;
for (let a = 0; a < n; a++) {
  const ax = px[a];
  const ay = py[a];
  const ac = cols[a];
  const ar = rows[a];
  for (let b = a + 1; b < n; b++) {
    const area = (Math.abs(ax - px[b]) + 1) * (Math.abs(ay - py[b]) + 1);
    if (area > part1) part1 = area;
    const bc = cols[b];
    const br = rows[b];
    const c0 = ac < bc ? ac : bc;
    const c1 = (ac < bc ? bc : ac) + 1;
    const r0 = ar < br ? ar : br;
    const r1 = (ar < br ? br : ar) + 1;
    const lo = r0 * stride;
    const hi = r1 * stride;
    const count = sums[hi + c1] - sums[lo + c1] - sums[hi + c0] + sums[lo + c0];
    if (count === (c1 - c0) * (r1 - r0) && area > part2) part2 = area;
  }
}
console.log(`${part1} ${part2}`);
