// aoc2024-d06, idiomatic: sets of position and (position, direction) keys.
import { readFileSync } from "node:fs";

const DIRS = [
  [0, -1],
  [1, 0],
  [0, 1],
  [-1, 0],
];

const grid = readFileSync(process.argv[2], "utf8").trimEnd().split("\n");
const height = grid.length;
const width = grid[0].length;
const startY = grid.findIndex((line) => line.includes("^"));
const start = [grid[startY].indexOf("^"), startY];

const inside = (x, y) => x >= 0 && y >= 0 && x < width && y < height;

// Cells visited by the walk, or null when the walk loops.
function walk(extra) {
  let [x, y] = start;
  let dir = 0;
  const visited = new Set();
  const states = new Set();
  for (;;) {
    visited.add(`${x},${y}`);
    const state = `${x},${y},${dir}`;
    if (states.has(state)) return null;
    states.add(state);
    const [nx, ny] = [x + DIRS[dir][0], y + DIRS[dir][1]];
    if (!inside(nx, ny)) return visited;
    const blocked = grid[ny][nx] === "#" || (extra !== null && nx === extra[0] && ny === extra[1]);
    if (blocked) dir = (dir + 1) % 4;
    else [x, y] = [nx, ny];
  }
}

const path = walk(null);
const startKey = start.join(",");
let loops = 0;
for (const cell of path) {
  if (cell !== startKey && walk(cell.split(",").map(Number)) === null) loops++;
}
console.log(`${path.size} ${loops}`);
