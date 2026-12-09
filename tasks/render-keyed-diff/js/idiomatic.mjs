// render-keyed-diff, idiomatic: immutable row objects, every operation returns
// a new list; a Map from id to old index and a patience-sorting LIS.
import { readFileSync } from "node:fs";

const ADJ = [
  "quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
  "jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
];
const COLOUR = ["red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey"];
const NOUN = [
  "table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
  "candle", "harbor",
];
const P = 1000003;

const [seed, n, rounds] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);

let state = seed;
let nextId = 1;

function below(k) {
  state = (state * 48271) % 2147483647;
  return state % k;
}

function newRow() {
  const adj = ADJ[below(20)];
  const colour = COLOUR[below(10)];
  const noun = NOUN[below(12)];
  return { id: nextId++, label: `${adj} ${colour} ${noun}` };
}

const newRows = (count) => Array.from({ length: count }, () => newRow());

// Labels are ASCII, so comparing UTF-16 code units compares bytes.
const byLabel = (a, b) => (a.label < b.label ? -1 : a.label > b.label ? 1 : 0);

const operations = [
  () => newRows(n),
  (list) => list.map((row, i) => (i % 10 === 0 ? { ...row, label: `${row.label} !!!` } : row)),
  (list) => {
    if (list.length < 4) return list;
    const next = [...list];
    const last = next.length - 2;
    [next[1], next[last]] = [next[last], next[1]];
    return next;
  },
  (list) => (list.length > 0 ? list.toSpliced(below(list.length), 1) : list),
  (list) => [...list, ...newRows(n)],
  (list) => list.toSorted(byLabel),
  (list) => {
    const next = list.filter((row) => row.id % 3 !== 0);
    for (let k = 0; k < 10; k++) {
      const i = below(next.length + 1);
      next.splice(i, 0, newRow());
    }
    return next;
  },
  (list) => (list.length > 2 * n ? list.slice(-n) : list),
];

function lis(seq) {
  const tails = [];
  for (const v of seq) {
    let lo = 0;
    let hi = tails.length;
    while (lo < hi) {
      const mid = (lo + hi) >> 1;
      if (tails[mid] < v) lo = mid + 1;
      else hi = mid;
    }
    if (lo === tails.length) tails.push(v);
    else tails[lo] = v;
  }
  return tails.length;
}

function diff(old, next, totals) {
  const oldIndex = new Map(old.map((row, i) => [row.id, i]));
  const newIds = new Set(next.map((row) => row.id));
  totals.removed += old.filter((row) => !newIds.has(row.id)).length;
  const kept = [];
  for (const row of next) {
    const i = oldIndex.get(row.id);
    if (i === undefined) {
      totals.inserted++;
      continue;
    }
    if (old[i].label !== row.label) totals.updated++;
    kept.push(i);
  }
  totals.moved += kept.length - lis(kept);
}

const totals = { inserted: 0, removed: 0, updated: 0, moved: 0 };
let list = [];
for (let r = 0; r < rounds; r++) {
  for (const operation of operations) {
    const old = list;
    list = operation(list);
    diff(old, list, totals);
  }
}

let h = 0;
for (const { id, label } of list) {
  h = (h * 31 + (id % P)) % P;
  for (const b of Buffer.from(label)) h = (h * 31 + b) % P;
}
console.log(`${totals.inserted} ${totals.removed} ${totals.updated} ${totals.moved} ${h}`);
