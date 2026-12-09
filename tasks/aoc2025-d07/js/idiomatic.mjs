// aoc2025-d07, idiomatic: a Map from beam column to its number of paths, one per row.
import { readFileSync } from "node:fs";

const P = 1000003;
const rows = readFileSync(process.argv[2], "utf8")
  .split("\n")
  .filter((line) => line.length > 0);
let beams = new Map([[rows[0].indexOf("S"), 1]]);
let hit = 0;
for (const row of rows.slice(1)) {
  const next = new Map();
  const add = (x, paths) => next.set(x, ((next.get(x) ?? 0) + paths) % P);
  for (const [x, paths] of beams) {
    if (row[x] === "^") {
      hit++;
      add(x - 1, paths);
      add(x + 1, paths);
    } else {
      add(x, paths);
    }
  }
  beams = next;
}
let total = 0;
for (const paths of beams.values()) total = (total + paths) % P;
console.log(`${hit} ${total}`);
