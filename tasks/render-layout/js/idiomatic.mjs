// render-layout, idiomatic: node objects linked by references, each with its
// own array of children, and an array of all nodes by id.
import { readFileSync } from "node:fs";

const P = 1000003;
const [seed, n, edits] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
const below = (k) => {
  state = (state * 48271) % 2147483647;
  return state % k;
};

// Sets the size of node from its children's current sizes.
function measure(node) {
  if (node.children.length === 0) {
    node.width = node.w;
    node.height = node.h;
    return;
  }
  const row = node.axis === "row";
  let sum = 0;
  let most = 0;
  for (const c of node.children) {
    sum += row ? c.width : c.height;
    most = Math.max(most, row ? c.height : c.width);
  }
  const along = 2 * node.pad + sum + node.gap * (node.children.length - 1);
  const across = 2 * node.pad + most;
  node.width = row ? along : across;
  node.height = row ? across : along;
}

const nodes = [];
for (let i = 0; i < n; i++) {
  const parent = i > 0 ? nodes[below(i)] : null;
  const node = {
    parent,
    axis: below(2) === 0 ? "row" : "column",
    w: 1 + below(100),
    h: 1 + below(30),
    pad: below(5),
    gap: below(4),
    children: [],
    width: 0,
    height: 0,
    x: 0,
    y: 0,
  };
  nodes.push(node);
  parent?.children.push(node);
}
// A parent's id is below its children's: decreasing ids is bottom-up.
for (let i = n - 1; i >= 0; i--) measure(nodes[i]);
const root = nodes[0];
let s = 0;
for (let e = 0; e < edits; e++) {
  const v = nodes[below(n)];
  if (v.children.length === 0) {
    v.w = 1 + below(100);
    v.h = 1 + below(30);
  } else {
    v.gap = below(4);
  }
  for (let u = v; u !== null; u = u.parent) measure(u);
  s = (s + root.width * 31 + root.height) % P;
}
// Increasing ids is top-down.
for (const node of nodes) {
  let x = node.x + node.pad;
  let y = node.y + node.pad;
  for (const c of node.children) {
    c.x = x;
    c.y = y;
    if (node.axis === "row") x += c.width + node.gap;
    else y += c.height + node.gap;
  }
}
const d = nodes.reduce((d, v) => (d + v.x * 31 + v.y * 17 + v.width * 7 + v.height) % P, 0);
console.log(`${s} ${d}`);
