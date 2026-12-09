// aoc2024-d20, fast: distances in an Int32Array with a margin of wall cells
// around the grid, scanned with precomputed diamond offsets.
import { readFileSync } from "node:fs";

const MIN_SAVING = 100;
// The largest shortcut radius: no diamond leaves the array.
const MARGIN = 20;
const WALL = -1;
const UNSEEN = 0x7fffffff;

const text = readFileSync(process.argv[2]);
const n = text.indexOf(10);
const rows = Math.floor(text.length / (n + 1));
const width = n + 2 * MARGIN;
const dist = new Int32Array(width * (rows + 2 * MARGIN)).fill(WALL);
let start = 0;
let end = 0;
for (let y = 0; y < rows; y++) {
  for (let x = 0; x < n; x++) {
    const c = text[y * (n + 1) + x];
    if (c === 35) continue;
    const i = (y + MARGIN) * width + x + MARGIN;
    if (c === 83) start = i;
    else if (c === 69) end = i;
    dist[i] = UNSEEN;
  }
}

const steps = [1, width, -1, -width];
const track = new Int32Array(rows * n);
let len = 0;
let cur = start;
dist[cur] = 0;
track[len++] = cur;
while (cur !== end) {
  for (const s of steps) {
    if (dist[cur + s] === UNSEEN) {
      dist[cur + s] = dist[cur] + 1;
      cur += s;
      break;
    }
  }
  track[len++] = cur;
}

/** The number of shortcuts of at most `radius` steps saving at least MIN_SAVING;
 * walls hold -1, so they never save enough. */
function shortcuts(radius) {
  const deltas = [];
  const lengths = [];
  for (let dy = -radius; dy <= radius; dy++) {
    const rest = radius - Math.abs(dy);
    for (let dx = -rest; dx <= rest; dx++) {
      deltas.push(dy * width + dx);
      lengths.push(Math.abs(dx) + Math.abs(dy));
    }
  }
  const delta = Int32Array.from(deltas);
  const length = Int32Array.from(lengths);
  const k = delta.length;
  let count = 0;
  for (let t = 0; t < len; t++) {
    const a = track[t];
    const from = dist[a] + MIN_SAVING;
    for (let j = 0; j < k; j++) {
      if (dist[a + delta[j]] - length[j] >= from) count++;
    }
  }
  return count;
}

console.log(`${shortcuts(2)} ${shortcuts(20)}`);
