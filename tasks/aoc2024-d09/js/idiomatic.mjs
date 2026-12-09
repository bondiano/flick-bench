// aoc2024-d09, idiomatic: a block array with two pointers for part 1; file
// and gap span arrays with a linear search for part 2, empty gaps removed.
import { readFileSync } from "node:fs";

// The checksum after moving single blocks.
function compactBlocks(digits) {
  const blocks = digits.flatMap((d, i) => Array(d).fill(i % 2 === 0 ? i / 2 : null));
  let left = 0;
  let right = blocks.length - 1;
  for (;;) {
    while (left < right && blocks[left] !== null) left++;
    while (left < right && blocks[right] === null) right--;
    if (left >= right) break;
    [blocks[left], blocks[right]] = [blocks[right], null];
  }
  return blocks.reduce((sum, id, p) => (id === null ? sum : sum + p * id), 0);
}

// The checksum after moving whole files.
function compactFiles(digits) {
  const files = [];
  const gaps = [];
  let pos = 0;
  digits.forEach((d, i) => {
    if (i % 2 === 0) files.push({ start: pos, len: d });
    else if (d > 0) gaps.push({ start: pos, len: d });
    pos += d;
  });
  for (const file of files.toReversed()) {
    const j = gaps.findIndex((g) => g.start >= file.start || g.len >= file.len);
    if (j < 0 || gaps[j].start >= file.start) continue;
    const gap = gaps[j];
    file.start = gap.start;
    gap.start += file.len;
    gap.len -= file.len;
    if (gap.len === 0) gaps.splice(j, 1);
  }
  return files.reduce((sum, f, id) => sum + id * (f.len * f.start + (f.len * (f.len - 1)) / 2), 0);
}

const digits = [...readFileSync(process.argv[2], "utf8").trim()].map(Number);
console.log(`${compactBlocks(digits)} ${compactFiles(digits)}`);
