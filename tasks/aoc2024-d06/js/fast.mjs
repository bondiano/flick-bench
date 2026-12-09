// aoc2024-d06, fast: flat byte grid, direction bit sets with generation stamps.
import { readFileSync } from "node:fs";

const text = readFileSync(process.argv[2]);
const width = text.indexOf(10);
const grid = new Uint8Array(text.length);
let size = 0;
for (const b of text) if (b !== 10 && b !== 13) grid[size++] = b;
const height = size / width;
const start = grid.indexOf(94); // '^'
const DX = [0, 1, 0, -1];
const DY = [-1, 0, 1, 0];
// stamp[i] === generation marks cell i as seen in this walk; seen[i] holds its direction bits.
const stamp = new Uint32Array(size);
const seen = new Uint8Array(size);
let generation = 0;

// Walks from the start; returns -1 on a loop, else the number of distinct
// cells, which are written to path when it is given.
function run(path) {
  generation++;
  let x = start % width;
  let y = (start / width) | 0;
  let d = 0;
  let count = 0;
  for (;;) {
    const i = y * width + x;
    if (stamp[i] !== generation) {
      stamp[i] = generation;
      seen[i] = 0;
      if (path !== null) path[count] = i;
      count++;
    }
    const bit = 1 << d;
    if (seen[i] & bit) return -1;
    seen[i] |= bit;
    const nx = x + DX[d];
    const ny = y + DY[d];
    if (nx < 0 || ny < 0 || nx >= width || ny >= height) return count;
    if (grid[ny * width + nx] === 35) d = (d + 1) & 3; // '#'
    else {
      x = nx;
      y = ny;
    }
  }
}

const path = new Int32Array(size);
const visited = run(path);
let loops = 0;
for (let k = 0; k < visited; k++) {
  const c = path[k];
  if (c === start) continue;
  grid[c] = 35;
  if (run(null) < 0) loops++;
  grid[c] = 46; // '.'
}
console.log(`${visited} ${loops}`);
