// aoc2024-d23, idiomatic: a Map from each name to the Set of its neighbours'
// names; Bron–Kerbosch over Sets of names.
import { readFileSync } from "node:fs";

const graph = new Map();
const links = [];
for (const line of readFileSync(process.argv[2], "utf8").split("\n")) {
  if (!line) continue;
  const [a, b] = line.split("-");
  for (const [u, v] of [[a, b], [b, a]]) {
    if (!graph.has(u)) graph.set(u, new Set());
    graph.get(u).add(v);
  }
  links.push(a < b ? [a, b] : [b, a]);
}

let triangles = 0;
for (const [a, b] of links) {
  const t = a[0] === "t" || b[0] === "t";
  for (const c of graph.get(a).intersection(graph.get(b))) {
    if (c > b && (t || c[0] === "t")) triangles++;
  }
}

// The larger of best and the largest maximal clique that extends r with
// members of p and none of x.
function bronKerbosch(r, p, x, best) {
  if (p.size === 0) return x.size === 0 && r.length > best.length ? r : best;
  let pivot = null;
  let most = -1;
  for (const u of p.union(x)) {
    const c = p.intersection(graph.get(u)).size;
    if (c > most) [pivot, most] = [u, c];
  }
  for (const v of p.difference(graph.get(pivot))) {
    const near = graph.get(v);
    best = bronKerbosch([...r, v], p.intersection(near), x.intersection(near), best);
    p.delete(v);
    x.add(v);
  }
  return best;
}

const best = bronKerbosch([], new Set(graph.keys()), new Set(), []).sort();
const code = (name) => 26 * (name.charCodeAt(0) - 97) + (name.charCodeAt(1) - 97);
const checksum = best.reduce((h, name, i) => h + (i + 1) * code(name), 0);
console.log(`${triangles} ${best.length} ${checksum}`);
