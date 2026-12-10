// render-layout, fast: structure of typed arrays. A node's size and position
// take two slots each, at 2 * v + axis (axis 0 is x and width, 1 is y and
// height), so rows and columns share one code path along the main axis
// axis[v]; the children are in CSR form (start, kids), ordered by id.
import { readFileSync } from "node:fs";

const P = 1000003;
const [seed, n, edits] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const parent = new Int32Array(n);
const axis = new Uint8Array(n);
const pad = new Int32Array(n);
const gap = new Int32Array(n);
const leaf = new Int32Array(2 * n);
const size = new Int32Array(2 * n);
const start = new Int32Array(n + 1);
const kids = new Int32Array(Math.max(n - 1, 0));
parent[0] = -1;
for (let i = 0; i < n; i++) {
  if (i > 0) parent[i] = below(i);
  axis[i] = below(2);
  leaf[2 * i] = 1 + below(100);
  leaf[2 * i + 1] = 1 + below(30);
  pad[i] = below(5);
  gap[i] = below(4);
}
// CSR: count, prefix-sum, then fill in id order so children stay sorted.
for (let i = 1; i < n; i++) start[parent[i] + 1]++;
for (let v = 0; v < n; v++) start[v + 1] += start[v];
const fill = start.slice(0, n);
for (let i = 1; i < n; i++) kids[fill[parent[i]]++] = i;

function measure(v) {
  const s = start[v];
  const e = start[v + 1];
  if (s === e) {
    size[2 * v] = leaf[2 * v];
    size[2 * v + 1] = leaf[2 * v + 1];
    return;
  }
  const a = axis[v];
  let main = 0;
  let cross = 0;
  for (let j = s; j < e; j++) {
    const c = kids[j];
    main += size[2 * c + a];
    const x = size[2 * c + 1 - a];
    if (x > cross) cross = x;
  }
  const pad2 = 2 * pad[v];
  size[2 * v + a] = pad2 + main + gap[v] * (e - s - 1);
  size[2 * v + 1 - a] = pad2 + cross;
}

// Parents have smaller ids than their children: decreasing ids is bottom-up.
for (let v = n - 1; v >= 0; v--) measure(v);
let s = 0;
for (let e = 0; e < edits; e++) {
  const v = below(n);
  if (start[v] === start[v + 1]) {
    leaf[2 * v] = 1 + below(100);
    leaf[2 * v + 1] = 1 + below(30);
  } else {
    gap[v] = below(4);
  }
  for (let u = v; u >= 0; u = parent[u]) measure(u);
  s = (s + size[0] * 31 + size[1]) % P;
}
// Increasing ids is top-down.
const pos = new Int32Array(2 * n);
for (let v = 0; v < n; v++) {
  const a = axis[v];
  let at = pos[2 * v + a] + pad[v];
  const cross = pos[2 * v + 1 - a] + pad[v];
  for (let j = start[v]; j < start[v + 1]; j++) {
    const c = kids[j];
    pos[2 * c + a] = at;
    pos[2 * c + 1 - a] = cross;
    at += size[2 * c + a] + gap[v];
  }
}
let d = 0;
for (let v = 0; v < n; v++) {
  d = (d + pos[2 * v] * 31 + pos[2 * v + 1] * 17 + size[2 * v] * 7 + size[2 * v + 1]) % P;
}
console.log(`${s} ${d}`);
