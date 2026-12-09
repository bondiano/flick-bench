// aoc2024-d20, idiomatic: a Map from "x,y" keys of track cells to their
// distance from the start, and a scan of the diamond around every track cell.
import { readFileSync } from "node:fs";

const MIN_SAVING = 100;

const rows = readFileSync(process.argv[2], "utf8").split("\n").filter((l) => l !== "");

/** The distance of every track cell, by one walk from S to E. */
function distances() {
  const find = (c) => {
    const y = rows.findIndex((row) => row.includes(c));
    return [rows[y].indexOf(c), y];
  };
  const [start, end] = [find("S"), find("E")];
  const dist = new Map([[start.join(","), 0]]);
  let [prev, cur] = [start, start];
  while (cur[0] !== end[0] || cur[1] !== end[1]) {
    const [x, y] = cur;
    const next = [
      [x + 1, y],
      [x, y + 1],
      [x - 1, y],
      [x, y - 1],
    ].find(([nx, ny]) => (nx !== prev[0] || ny !== prev[1]) && rows[ny][nx] !== "#");
    dist.set(next.join(","), dist.get(cur.join(",")) + 1);
    [prev, cur] = [cur, next];
  }
  return dist;
}

/** The number of shortcuts of at most `radius` steps saving at least MIN_SAVING. */
function shortcuts(dist, radius) {
  let count = 0;
  for (const [key, from] of dist) {
    const [x, y] = key.split(",").map(Number);
    for (let dy = -radius; dy <= radius; dy++) {
      const rest = radius - Math.abs(dy);
      for (let dx = -rest; dx <= rest; dx++) {
        const to = dist.get(`${x + dx},${y + dy}`);
        if (to !== undefined && to - from - Math.abs(dx) - Math.abs(dy) >= MIN_SAVING) count++;
      }
    }
  }
  return count;
}

const dist = distances();
console.log(`${shortcuts(dist, 2)} ${shortcuts(dist, 20)}`);
