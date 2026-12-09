// aoc2024-d16, idiomatic: a small binary heap of [cost, state] pairs (JavaScript
// has no priority queue) and maps of "x,y,dir" keys to costs.
import { readFileSync } from "node:fs";

// East, south, west, north: turning right adds 1.
const DIRS = [
  [1, 0],
  [0, 1],
  [-1, 0],
  [0, -1],
];

class MinHeap {
  items = [];

  get size() {
    return this.items.length;
  }

  push(item) {
    const a = this.items;
    a.push(item);
    let i = a.length - 1;
    while (i > 0) {
      const parent = (i - 1) >> 1;
      if (a[parent][0] <= a[i][0]) break;
      [a[parent], a[i]] = [a[i], a[parent]];
      i = parent;
    }
  }

  pop() {
    const a = this.items;
    const top = a[0];
    const last = a.pop();
    if (a.length > 0) {
      a[0] = last;
      let i = 0;
      for (;;) {
        const l = 2 * i + 1;
        const r = l + 1;
        let m = i;
        if (l < a.length && a[l][0] < a[m][0]) m = l;
        if (r < a.length && a[r][0] < a[m][0]) m = r;
        if (m === i) break;
        [a[m], a[i]] = [a[i], a[m]];
        i = m;
      }
    }
    return top;
  }
}

const grid = readFileSync(process.argv[2], "utf8").trimEnd().split("\n");

function find(c) {
  const y = grid.findIndex((line) => line.includes(c));
  return [grid[y].indexOf(c), y];
}

const key = (x, y, dir) => `${x},${y},${dir}`;

// The cheapest cost of every reachable state from the seeds; sign is 1 for
// steps forward and -1 for steps backward.
function search(seeds, sign) {
  const dist = new Map();
  const queue = new MinHeap();
  for (const s of seeds) {
    dist.set(key(...s), 0);
    queue.push([0, s]);
  }
  const relax = (s, cost) => {
    const k = key(...s);
    const old = dist.get(k);
    if (old === undefined || cost < old) {
      dist.set(k, cost);
      queue.push([cost, s]);
    }
  };
  while (queue.size > 0) {
    const [cost, [x, y, dir]] = queue.pop();
    if (cost > dist.get(key(x, y, dir))) continue;
    relax([x, y, (dir + 1) % 4], cost + 1000);
    relax([x, y, (dir + 3) % 4], cost + 1000);
    const [nx, ny] = [x + sign * DIRS[dir][0], y + sign * DIRS[dir][1]];
    if (grid[ny][nx] !== "#") relax([nx, ny, dir], cost + 1);
  }
  return dist;
}

const [sx, sy] = find("S");
const [ex, ey] = find("E");
const forward = search([[sx, sy, 0]], 1);
const ends = [0, 1, 2, 3].map((dir) => key(ex, ey, dir));
const backward = search(
  [0, 1, 2, 3].map((dir) => [ex, ey, dir]),
  -1,
);
const best = Math.min(...ends.map((k) => forward.get(k) ?? Infinity));
const tiles = new Set();
for (const [k, f] of forward) {
  const b = backward.get(k);
  if (b !== undefined && f + b === best) tiles.add(k.slice(0, k.lastIndexOf(",")));
}
console.log(`${best} ${tiles.size}`);
