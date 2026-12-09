// dist-gossip, idiomatic: each node's knowledge is a Set of rumor ids; the
// deliveries of a round collect in a Map from node to Set and are merged once
// the round's sends are done.
import { readFileSync } from "node:fs";

const [seed, nodes, fanout, rumors] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const known = Array.from({ length: nodes }, () => new Set());
let messages = 0;
let t = 0;
for (;;) {
  if (t < rumors) known[(t * 7919) % nodes].add(t);
  const incoming = new Map();
  for (const m of known) {
    if (m.size === 0) continue;
    for (let k = 0; k < fanout; k++) {
      const j = below(nodes);
      const lost = below(16) === 0;
      messages++;
      if (!lost) {
        if (!incoming.has(j)) incoming.set(j, new Set());
        const into = incoming.get(j);
        for (const r of m) into.add(r);
      }
    }
  }
  for (const [j, got] of incoming) for (const r of got) known[j].add(r);
  t++;
  if (t >= rumors && known.every((m) => m.size === rumors)) break;
}
console.log(`${t} ${messages}`);
