// aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
// rows, Kahn's queue and path counts in typed arrays.
import { readFileSync } from "node:fs";

const P = 1000003;
const CODES = 26 * 26 * 26;

const b = readFileSync(process.argv[2]);
const code = (i) => (b[i] - 97) * 676 + (b[i + 1] - 97) * 26 + (b[i + 2] - 97);
const name = (s) => (s.charCodeAt(0) - 97) * 676 + (s.charCodeAt(1) - 97) * 26 + (s.charCodeAt(2) - 97);

// first pass: out-degrees and in-degrees; a line is `abc: def ghi\n`
const start = new Int32Array(CODES + 1);
const indeg = new Int32Array(CODES);
const sources = [];
for (let i = 0; i < b.length; ) {
  const from = code(i);
  sources.push(from);
  for (i += 4; b[i] === 32; i += 4) {
    start[from + 1]++;
    indeg[code(i + 1)]++;
  }
  i++;
}
for (let c = 0; c < CODES; c++) start[c + 1] += start[c];
// second pass: targets, each line's in its own row
const targets = new Int32Array(start[CODES]);
const fill = start.slice(0, CODES);
for (let i = 0; i < b.length; ) {
  const from = code(i);
  for (i += 4; b[i] === 32; i += 4) targets[fill[from]++] = code(i + 1);
  i++;
}
// Kahn: every device with a line or as a target; out has no line but is a target
const order = new Int32Array(sources.length + 1);
let tail = 0;
for (const s of sources) if (indeg[s] === 0) order[tail++] = s;
for (let head = 0; head < tail; head++) {
  const u = order[head];
  for (let i = start[u]; i < start[u + 1]; i++) {
    const v = targets[i];
    if (--indeg[v] === 0) order[tail++] = v;
  }
}
const dac = name("dac");
const fft = name("fft");
const paths = new Int32Array(CODES);
const states = new Int32Array(CODES * 4);
paths[name("you")] = 1;
states[name("svr") * 4] = 1;
for (let k = 0; k < tail; k++) {
  const u = order[k];
  const here = paths[u];
  for (let i = start[u]; i < start[u + 1]; i++) {
    const v = targets[i];
    paths[v] = (paths[v] + here) % P;
    const bit = v === dac ? 1 : v === fft ? 2 : 0;
    for (let seen = 0; seen < 4; seen++) {
      const slot = v * 4 + (seen | bit);
      states[slot] = (states[slot] + states[u * 4 + seen]) % P;
    }
  }
}
const out = name("out");
console.log(`${paths[out]} ${states[out * 4 + 3]}`);
