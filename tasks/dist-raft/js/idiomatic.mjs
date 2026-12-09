// dist-raft, idiomatic: an object per node with its log in an array;
// replication truncates a follower's log to the common prefix and appends
// the leader's suffix.
import { readFileSync } from "node:fs";

const P = 1000003;

const [seed, n, ticks, rate] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

const lastTerm = (node) => (node.log.length === 0 ? 0 : node.log[node.log.length - 1].term);

const nodes = Array.from({ length: n }, (_, i) => ({ term: 0, log: [], commit: 0, lead: i === 0, side: 0 }));

// Elects a leader on side `s` unless it has one with its highest term.
function elect(s) {
  const onSide = nodes.filter((node) => node.side === s);
  const high = Math.max(...onSide.map((node) => node.term));
  if (onSide.some((node) => node.lead && node.term === high)) return;
  const term = 1 + Math.max(...nodes.map((node) => node.term));
  const better = (a, b) => lastTerm(a) > lastTerm(b) || (lastTerm(a) === lastTerm(b) && a.log.length > b.log.length);
  const candidate = onSide.reduce((best, node) => (better(node, best) ? node : best));
  for (const node of onSide) {
    node.term = term;
    node.lead = false;
  }
  candidate.lead = true;
}

// Leader overwrites the logs of the nodes on its side: the number of entries truncated.
function replicate(leader) {
  let truncated = 0;
  for (const f of nodes) {
    if (f === leader || f.side !== leader.side) continue;
    if (f.term > leader.term) {
      leader.lead = false;
      break;
    }
    f.term = leader.term;
    f.lead = false;
    let p = Math.min(leader.log.length, f.log.length);
    while (p > 0 && leader.log[p - 1].term !== f.log[p - 1].term) p--;
    truncated += f.log.length - p;
    f.log.length = p;
    for (let k = p; k < leader.log.length; k++) f.log.push(leader.log[k]);
  }
  return truncated;
}

let truncated = 0;
for (let t = 0; t < ticks; t++) {
  if (below(rate) === 0) for (const node of nodes) node.side = below(2);
  const ones = nodes.filter((node) => node.side === 1).length;
  const majority = ones > n / 2 ? 1 : 0;
  elect(majority);
  for (const node of nodes) if (node.lead) node.log.push({ term: node.term, value: below(1000000) });
  for (const node of nodes) if (node.lead) truncated += replicate(node);
  const committer = nodes.find(
    (node) => node.lead && node.side === majority && node.log.length > 0 && lastTerm(node) === node.term,
  );
  if (committer) for (const node of nodes) if (node.side === majority) node.commit = committer.log.length;
}
const c = Math.max(...nodes.map((node) => node.commit));
const d = nodes
  .find((node) => node.commit === c)
  .log.slice(0, c)
  .reduce((d, e, k) => (d + (k + 1) * e.value) % P, 0);
console.log(`${c} ${d} ${truncated}`);
