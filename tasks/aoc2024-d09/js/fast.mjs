// aoc2024-d09, fast: two pointers over a flat block array for part 1; for
// part 2, nine hand-written binary min-heaps of gap starts over typed arrays,
// heap k holding the gaps of length exactly k.
import { readFileSync } from "node:fs";

const text = readFileSync(process.argv[2]);
let n = text.indexOf(10);
if (n < 0) n = text.length;
const digits = new Int32Array(n);
const starts = new Int32Array(n);
let total = 0;
for (let i = 0; i < n; i++) {
  digits[i] = text[i] - 48;
  starts[i] = total;
  total += digits[i];
}

// Part 1: blocks[p] is the file at p or -1; positions >= right are consumed.
const blocks = new Int32Array(total).fill(-1);
for (let i = 0; i < n; i += 2) blocks.fill(i / 2, starts[i], starts[i] + digits[i]);
let part1 = 0;
let left = 0;
let right = total;
while (left < right) {
  const id = blocks[left];
  if (id >= 0) part1 += left * id;
  else {
    right--;
    while (right > left && blocks[right] < 0) right--;
    if (right === left) break;
    part1 += left * blocks[right];
  }
  left++;
}

// Part 2: heap k lives in heaps[k][0 .. sizes[k]).
const cap = (n >> 1) + 1;
const heaps = Array.from({ length: 10 }, () => new Int32Array(cap));
const sizes = new Int32Array(10);

function push(k, v) {
  const a = heaps[k];
  let j = sizes[k]++;
  while (j > 0) {
    const p = (j - 1) >> 1;
    if (a[p] <= v) break;
    a[j] = a[p];
    j = p;
  }
  a[j] = v;
}

// Removes the smallest start of heap k, which is not empty.
function pop(k) {
  const a = heaps[k];
  const size = --sizes[k];
  const v = a[size];
  let j = 0;
  for (;;) {
    let c = 2 * j + 1;
    if (c >= size) break;
    if (c + 1 < size && a[c + 1] < a[c]) c++;
    if (a[c] >= v) break;
    a[j] = a[c];
    j = c;
  }
  a[j] = v;
}

for (let i = 1; i < n; i += 2) if (digits[i] > 0) push(digits[i], starts[i]);
let part2 = 0;
for (let i = (n - 1) & ~1; i >= 0; i -= 2) {
  const len = digits[i];
  let start = starts[i];
  let best = start;
  let bestK = 0;
  for (let k = len; k <= 9; k++) {
    if (sizes[k] > 0 && heaps[k][0] < best) {
      best = heaps[k][0];
      bestK = k;
    }
  }
  if (bestK > 0) {
    pop(bestK);
    if (bestK > len) push(bestK - len, best + len);
    start = best;
  }
  part2 += (i / 2) * (len * start + (len * (len - 1)) / 2);
}
console.log(`${part1} ${part2}`);
