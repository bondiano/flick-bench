// aoc2024-d12, idiomatic: the grid as rows, a set of visited "x,y" keys and
// a flood fill with an array as the stack.
import { readFileSync } from "node:fs";

const NEIGHBOURS = [
  [0, -1],
  [1, 0],
  [0, 1],
  [-1, 0],
];
const DIAGONALS = [
  [1, -1],
  [1, 1],
  [-1, 1],
  [-1, -1],
];

const grid = readFileSync(process.argv[2], "utf8").trimEnd().split("\n");
const height = grid.length;
const width = grid[0].length;

const at = (x, y) => (x >= 0 && y >= 0 && x < width && y < height ? grid[y][x] : null);

// Corners of the region on cell (x, y): outer when both sides towards a
// diagonal leave the region, inner when both stay in it but the diagonal does not.
function corners(x, y) {
  const letter = at(x, y);
  let n = 0;
  for (const [dx, dy] of DIAGONALS) {
    const side = at(x + dx, y) === letter;
    const other = at(x, y + dy) === letter;
    const diagonal = at(x + dx, y + dy) === letter;
    if ((!side && !other) || (side && other && !diagonal)) n++;
  }
  return n;
}

const visited = new Set();
let price = 0;
let discounted = 0;
for (let y = 0; y < height; y++) {
  for (let x = 0; x < width; x++) {
    if (visited.has(`${x},${y}`)) continue;
    visited.add(`${x},${y}`);
    const letter = grid[y][x];
    const stack = [[x, y]];
    let area = 0;
    let perimeter = 0;
    let sides = 0;
    while (stack.length > 0) {
      const [cx, cy] = stack.pop();
      area++;
      sides += corners(cx, cy);
      for (const [dx, dy] of NEIGHBOURS) {
        const [nx, ny] = [cx + dx, cy + dy];
        if (at(nx, ny) !== letter) perimeter++;
        else if (!visited.has(`${nx},${ny}`)) {
          visited.add(`${nx},${ny}`);
          stack.push([nx, ny]);
        }
      }
    }
    price += area * perimeter;
    discounted += area * sides;
  }
}
console.log(`${price} ${discounted}`);
