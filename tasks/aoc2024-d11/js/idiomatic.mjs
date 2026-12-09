// aoc2024-d11, idiomatic: a Map from stone value to count, rebuilt every blink.
// Stone values stay below 2^53, so numbers hold them exactly.
import { readFileSync } from "node:fs";

const P = 1000003;

// The stones that n becomes after one blink.
function blinkOne(n) {
  if (n === 0) return [1];
  const digits = String(n);
  if (digits.length % 2 === 0) {
    const half = digits.length / 2;
    return [Number(digits.slice(0, half)), Number(digits.slice(half))];
  }
  return [n * 2024];
}

function blink(stones) {
  const next = new Map();
  for (const [n, count] of stones) {
    for (const m of blinkOne(n)) next.set(m, ((next.get(m) ?? 0) + count) % P);
  }
  return next;
}

const total = (stones) => [...stones.values()].reduce((a, c) => (a + c) % P, 0);

const [blinks, ...initial] = readFileSync(process.argv[2], "utf8").trim().split(" ").map(Number);
let stones = new Map();
for (const n of initial) stones.set(n, (stones.get(n) ?? 0) + 1);
let part1 = 0;
for (let i = 1; i <= blinks; i++) {
  stones = blink(stones);
  if (i === 25) part1 = total(stones);
}
console.log(`${part1} ${total(stones)}`);
