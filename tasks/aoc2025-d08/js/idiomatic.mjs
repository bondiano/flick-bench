// aoc2025-d08, idiomatic: pairs as { dist, i, j } objects sorted by
// (dist, i, j), then a union-find with path compression and union by size.
// Squared distances stay below 2^53, so plain numbers hold them exactly.
import { readFileSync } from "node:fs";

class Circuits {
  constructor(n) {
    this.parent = Array.from({ length: n }, (_, i) => i);
    this.size = new Array(n).fill(1);
    this.count = n;
  }

  find(i) {
    if (this.parent[i] !== i) this.parent[i] = this.find(this.parent[i]);
    return this.parent[i];
  }

  // Joins the circuits of a and b; whether they were different.
  union(a, b) {
    let [x, y] = [this.find(a), this.find(b)];
    if (x === y) return false;
    if (this.size[x] < this.size[y]) [x, y] = [y, x];
    this.parent[y] = x;
    this.size[x] += this.size[y];
    this.count--;
    return true;
  }

  // The product of the sizes of the three largest circuits.
  top3() {
    return this.parent
      .flatMap((p, i) => (p === i ? [this.size[i]] : []))
      .sort((a, b) => b - a)
      .slice(0, 3)
      .reduce((a, b) => a * b, 1);
  }
}

const boxes = readFileSync(process.argv[2], "utf8")
  .trimEnd()
  .split("\n")
  .map((line) => line.split(",").map(Number));
const n = boxes.length;
const pairs = [];
for (let i = 0; i < n; i++) {
  for (let j = i + 1; j < n; j++) {
    const dist = boxes[i].reduce((sum, v, k) => sum + (v - boxes[j][k]) ** 2, 0);
    pairs.push({ dist, i, j });
  }
}
pairs.sort((a, b) => a.dist - b.dist || a.i - b.i || a.j - b.j);
const circuits = new Circuits(n);
let part1 = 0;
let part2 = 0;
for (const [k, { i, j }] of pairs.entries()) {
  if (k === n) part1 = circuits.top3();
  if (circuits.union(i, j) && circuits.count === 1) {
    part2 = boxes[i][0] * boxes[j][0];
    break;
  }
}
console.log(`${part1} ${part2}`);
