// aoc2025-d04, idiomatic: a set of roll "x,y" keys, a map of neighbour counts
// and an array as the queue.
import { readFileSync } from "node:fs";

const OFFSETS = [
  [-1, -1],
  [0, -1],
  [1, -1],
  [-1, 0],
  [1, 0],
  [-1, 1],
  [0, 1],
  [1, 1],
];

const rows = readFileSync(process.argv[2], "utf8").trimEnd().split("\n");
const rolls = new Set();
rows.forEach((row, y) => {
  [...row].forEach((c, x) => {
    if (c === "@") rolls.add(`${x},${y}`);
  });
});

// The rolls around the roll with key `key`.
function near(key) {
  const [x, y] = key.split(",").map(Number);
  return OFFSETS.map(([dx, dy]) => `${x + dx},${y + dy}`).filter((n) => rolls.has(n));
}

const counts = new Map();
const queue = [];
for (const key of rolls) {
  counts.set(key, near(key).length);
  if (counts.get(key) < 4) queue.push(key);
}
const accessible = queue.length;
let removed = 0;
for (let head = 0; head < queue.length; head++) {
  const key = queue[head];
  rolls.delete(key);
  removed++;
  for (const n of near(key)) {
    const c = counts.get(n) - 1;
    counts.set(n, c);
    if (c === 3) queue.push(n);
  }
}
console.log(`${accessible} ${removed}`);
