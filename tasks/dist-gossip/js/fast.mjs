// dist-gossip, fast: flat Int32Array bit masks allocated once, the minstd
// step on doubles (exact below 2^53), a mask for below(16), and a running
// count of complete nodes kept by injection and delivery.
import { readFileSync } from "node:fs";

const [seed, nodes, fanout, rumors] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

const full = (1 << rumors) - 1;
const known = new Int32Array(nodes);
const incoming = new Int32Array(nodes);
let s = seed;
let complete = 0;
let messages = 0;
let t = 0;
for (;;) {
  if (t < rumors) {
    const i = (t * 7919) % nodes;
    const was = known[i];
    known[i] |= 1 << t;
    if (was !== full && known[i] === full) complete++;
  }
  for (let i = 0; i < nodes; i++) {
    const m = known[i];
    if (m === 0) continue;
    for (let k = 0; k < fanout; k++) {
      s = (s * 48271) % 2147483647;
      const j = s % nodes;
      s = (s * 48271) % 2147483647;
      if ((s & 15) !== 0) incoming[j] |= m;
    }
    messages += fanout;
  }
  for (let i = 0; i < nodes; i++) {
    const inc = incoming[i];
    if (inc !== 0) {
      const was = known[i];
      known[i] = was | inc;
      incoming[i] = 0;
      if (was !== full && known[i] === full) complete++;
    }
  }
  t++;
  if (t >= rumors && complete === nodes) break;
}
console.log(`${t} ${messages}`);
