// aoc2025-d04, fast: flat arrays with a border of empty cells (stride W + 2),
// so neighbours need no bounds checks; a count array and one preallocated
// queue.
import { readFileSync } from "node:fs";

const text = readFileSync(process.argv[2]);
const w = text.indexOf(10);
const h = (text.length / (w + 1)) | 0;
const stride = w + 2;
const roll = new Uint8Array(stride * (h + 2));
for (let y = 0; y < h; y++) {
  for (let x = 0; x < w; x++) {
    roll[(y + 1) * stride + x + 1] = text[y * (w + 1) + x] === 64 ? 1 : 0;
  }
}
const offsets = [-stride - 1, -stride, -stride + 1, -1, 1, stride - 1, stride, stride + 1];
const count = new Uint8Array(roll.length);
const queue = new Int32Array(w * h);
let tail = 0;
for (let y = 1; y <= h; y++) {
  for (let i = y * stride + 1; i <= y * stride + w; i++) {
    if (!roll[i]) continue;
    let c = 0;
    for (let k = 0; k < 8; k++) c += roll[i + offsets[k]];
    count[i] = c;
    if (c < 4) queue[tail++] = i;
  }
}
const accessible = tail;
let head = 0;
while (head < tail) {
  const i = queue[head++];
  roll[i] = 0;
  for (let k = 0; k < 8; k++) {
    const j = i + offsets[k];
    if (roll[j] && --count[j] === 3) queue[tail++] = j;
  }
}
console.log(`${accessible} ${head}`);
