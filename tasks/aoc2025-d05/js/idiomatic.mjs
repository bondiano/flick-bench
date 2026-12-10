// aoc2025-d05, idiomatic: [start, end] pairs sorted with Array.prototype.sort,
// merged into disjoint ranges, and a plain binary search per id.
import { readFileSync } from "node:fs";

const [head, tail] = readFileSync(process.argv[2], "utf8").split("\n\n");
const ranges = head.split("\n").map((line) => line.split("-").map(Number));
ranges.sort((x, y) => x[0] - y[0]);

const merged = [];
for (const [a, b] of ranges) {
  const last = merged.at(-1);
  if (last && a <= last[1]) last[1] = Math.max(last[1], b);
  else merged.push([a, b]);
}

// The number of merged ranges that start at or before id.
const startingUpTo = (id) => {
  let lo = 0;
  let hi = merged.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if (merged[mid][0] <= id) lo = mid + 1;
    else hi = mid;
  }
  return lo;
};

const fresh = tail
  .trim()
  .split("\n")
  .map(Number)
  .filter((id) => {
    const i = startingUpTo(id);
    return i > 0 && id <= merged[i - 1][1];
  }).length;
const total = merged.reduce((sum, [a, b]) => sum + b - a + 1, 0);
console.log(`${fresh} ${total}`);
