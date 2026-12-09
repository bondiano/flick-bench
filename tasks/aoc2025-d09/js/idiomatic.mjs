// aoc2025-d09, idiomatic: compressed coordinates with a Map from coordinate
// to index, cell flags and prefix sums as arrays of rows, and every pair of
// red tiles. Areas stay below 2^53, so plain numbers hold them.
import { readFileSync } from "node:fs";

const red = readFileSync(process.argv[2], "utf8")
  .trim()
  .split("\n")
  .map((line) => line.split(",").map(Number));
const n = red.length;

// The sorted distinct values c and c + 1 of the coordinates c, and the index
// of each: compressed cell i is the tile range values[i] .. values[i + 1] - 1.
function compress(coords) {
  const values = [...new Set(coords.flatMap((c) => [c, c + 1]))].sort((a, b) => a - b);
  return [values, new Map(values.map((c, i) => [c, i]))];
}

const [xs, xIndex] = compress(red.map(([x]) => x));
const [ys, yIndex] = compress(red.map(([, y]) => y));
const edges = red
  .map((a, i) => [a, red[(i + 1) % n]])
  .filter(([a, b]) => a[0] === b[0])
  .map(([a, b]) => ({ x: a[0], lo: Math.min(a[1], b[1]), hi: Math.max(a[1], b[1]) }));

// A tile of row y is in the polygon when it is in the closure of an inside
// run of the line just above the row or of the line just below it.
const inside = ys.map((y) => {
  const row = new Array(xs.length).fill(false);
  for (const crosses of [(e) => e.lo <= y && y < e.hi, (e) => e.lo < y && y <= e.hi]) {
    const cuts = edges
      .filter(crosses)
      .map((e) => e.x)
      .sort((a, b) => a - b);
    for (let k = 0; k + 1 < cuts.length; k += 2) {
      row.fill(true, xIndex.get(cuts[k]), xIndex.get(cuts[k + 1]) + 1);
    }
  }
  return row;
});

// sums[j][i]: the inside cells in rows ..j - 1 and columns ..i - 1.
const sums = [new Array(xs.length + 1).fill(0)];
inside.forEach((row, j) => {
  const next = [0];
  row.forEach((cell, i) => {
    next.push(sums[j][i + 1] + next[i] - sums[j][i] + (cell ? 1 : 0));
  });
  sums.push(next);
});

const cells = red.map(([x, y]) => [xIndex.get(x), yIndex.get(y)]);
function filled([ac, ar], [bc, br]) {
  const [x0, x1] = [Math.min(ac, bc), Math.max(ac, bc) + 1];
  const [y0, y1] = [Math.min(ar, br), Math.max(ar, br) + 1];
  const count = sums[y1][x1] - sums[y0][x1] - sums[y1][x0] + sums[y0][x0];
  return count === (x1 - x0) * (y1 - y0);
}

let part1 = 0;
let part2 = 0;
for (let a = 0; a < n; a++) {
  for (let b = a + 1; b < n; b++) {
    const [[ax, ay], [bx, by]] = [red[a], red[b]];
    const area = (Math.abs(ax - bx) + 1) * (Math.abs(ay - by) + 1);
    part1 = Math.max(part1, area);
    if (filled(cells[a], cells[b])) part2 = Math.max(part2, area);
  }
}
console.log(`${part1} ${part2}`);
