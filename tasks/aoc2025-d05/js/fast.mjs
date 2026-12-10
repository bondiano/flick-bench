// aoc2025-d05, fast: starts and ends in two Float64Arrays (exact below 2^53),
// each sorted in place; a sweep writes the merged ranges over their fronts;
// ids are parsed from the bytes and binary-searched without allocation.
import { readFileSync } from "node:fs";

const text = readFileSync(process.argv[2]);
const split = text.indexOf("\n\n");
let count = 0;
for (let i = 0; i <= split; i++) if (text[i] === 10) count++;
const starts = new Float64Array(count);
const ends = new Float64Array(count);
let n = 0;
let k = 0;
for (let i = 0; i <= split; i++) {
  const b = text[i];
  if (b === 45) {
    starts[k] = n;
    n = 0;
  } else if (b === 10) {
    ends[k++] = n;
    n = 0;
  } else n = n * 10 + b - 48;
}
starts.sort();
ends.sort();

// The k-th smallest start never exceeds the k-th smallest end, so a merged
// range ends at end k - 1 exactly when start k lies past it.
let m = 0;
for (let k = 1; k < count; k++) {
  if (starts[k] > ends[k - 1]) {
    ends[m] = ends[k - 1];
    starts[++m] = starts[k];
  }
}
ends[m++] = ends[count - 1];

let fresh = 0;
let id = 0;
for (let i = split + 2; i < text.length; i++) {
  const b = text[i];
  if (b !== 10) {
    id = id * 10 + b - 48;
    continue;
  }
  // lo becomes the number of merged ranges starting at or before id.
  let lo = 0;
  let hi = m;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if (starts[mid] <= id) lo = mid + 1;
    else hi = mid;
  }
  if (lo > 0 && id <= ends[lo - 1]) fresh++;
  id = 0;
}
let total = 0;
for (let i = 0; i < m; i++) total += ends[i] - starts[i] + 1;
console.log(`${fresh} ${total}`);
