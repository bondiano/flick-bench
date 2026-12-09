// aoc2024-d22, idiomatic: a Map of totals keyed by the four changes and a
// Set of the sequences each buyer has already offered.
import { readFileSync } from "node:fs";

const P = 1000003;
const MASK = (1 << 24) - 1;

function next(s) {
  s = (s ^ (s << 6)) & MASK;
  s = (s ^ (s >> 5)) & MASK;
  return (s ^ (s << 11)) & MASK;
}

const initials = readFileSync(process.argv[2], "utf8").trim().split("\n").map(Number);
let sum = 0;
const totals = new Map();
for (let s of initials) {
  const prices = [s % 10];
  for (let i = 0; i < 2000; i++) {
    s = next(s);
    prices.push(s % 10);
  }
  sum = (sum + s) % P;
  // changes[i] leads from prices[i] to prices[i + 1]
  const changes = prices.slice(1).map((price, i) => price - prices[i]);
  const seen = new Set();
  for (let i = 4; i < prices.length; i++) {
    const key = changes.slice(i - 4, i).join(",");
    if (!seen.has(key)) {
      seen.add(key);
      totals.set(key, (totals.get(key) ?? 0) + prices[i]);
    }
  }
}
let best = 0;
for (const total of totals.values()) best = Math.max(best, total);
console.log(`${sum} ${best}`);
