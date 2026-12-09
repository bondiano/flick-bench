// render-keyed-diff, fast: rows are dense ids; labels, versions and old
// positions live in arrays indexed by id with generation stamps, buffers are
// preallocated and reused, and an update bumps a version instead of comparing
// strings.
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

// Each round creates exactly 2n + 10 rows; ids start at 1, slot 0 is a placeholder.
const maxIds = rounds * (2 * n + 10) + 1;
const labels = [""];
const version = new Uint32Array(maxIds);
const oldStamp = new Uint32Array(maxIds);
const newStamp = new Uint32Array(maxIds);
const oldPos = new Uint32Array(maxIds);
const oldVersion = new Uint32Array(maxIds);
let state = seed;

function below(k) {
  state = (state * 48271) % 2147483647;
  return state % k;
}

function newRow() {
  const a = below(20);
  const c = below(10);
  const m = below(12);
  labels.push(ADJ[a] + " " + COLOUR[c] + " " + NOUN[m]);
  return labels.length - 1;
}

const byLabel = (a, b) => {
  const x = labels[a];
  const y = labels[b];
  return x < y ? -1 : x > y ? 1 : 0;
};

const list = [];
let old = new Int32Array(64);
let kept = new Int32Array(64);
let tails = new Int32Array(64);
let oldLen = 0;
let generation = 0;
let inserted = 0;
let removed = 0;
let updated = 0;
let moved = 0;

function snapshot() {
  generation++;
  oldLen = list.length;
  if (old.length < oldLen) old = new Int32Array(oldLen * 2);
  for (let i = 0; i < oldLen; i++) {
    const id = list[i];
    old[i] = id;
    oldStamp[id] = generation;
    oldPos[id] = i;
    oldVersion[id] = version[id];
  }
}

function diff() {
  const g = generation;
  const len = list.length;
  if (kept.length < len) {
    kept = new Int32Array(len * 2);
    tails = new Int32Array(len * 2);
  }
  for (let i = 0; i < len; i++) newStamp[list[i]] = g;
  for (let i = 0; i < oldLen; i++) if (newStamp[old[i]] !== g) removed++;
  let keptLen = 0;
  for (let i = 0; i < len; i++) {
    const id = list[i];
    if (oldStamp[id] !== g) inserted++;
    else {
      if (oldVersion[id] !== version[id]) updated++;
      kept[keptLen++] = oldPos[id];
    }
  }
  let tailsLen = 0;
  for (let i = 0; i < keptLen; i++) {
    const v = kept[i];
    let lo = 0;
    let hi = tailsLen;
    while (lo < hi) {
      const mid = (lo + hi) >> 1;
      if (tails[mid] < v) lo = mid + 1;
      else hi = mid;
    }
    tails[lo] = v;
    if (lo === tailsLen) tailsLen++;
  }
  moved += keptLen - tailsLen;
}

for (let r = 0; r < rounds; r++) {
  for (let k = 0; k < 8; k++) {
    snapshot();
    switch (k) {
      case 0:
        list.length = 0;
        for (let i = 0; i < n; i++) list.push(newRow());
        break;
      case 1:
        for (let i = 0; i < list.length; i += 10) {
          const id = list[i];
          labels[id] += " !!!";
          version[id]++;
        }
        break;
      case 2:
        if (list.length >= 4) {
          const last = list.length - 2;
          const t = list[1];
          list[1] = list[last];
          list[last] = t;
        }
        break;
      case 3:
        if (list.length > 0) list.splice(below(list.length), 1);
        break;
      case 4:
        for (let i = 0; i < n; i++) list.push(newRow());
        break;
      case 5:
        list.sort(byLabel);
        break;
      case 6: {
        let w = 0;
        for (let i = 0; i < list.length; i++) if (list[i] % 3 !== 0) list[w++] = list[i];
        list.length = w;
        for (let j = 0; j < 10; j++) {
          const i = below(list.length + 1);
          list.splice(i, 0, newRow());
        }
        break;
      }
      default:
        if (list.length > 2 * n) list.splice(0, list.length - n);
    }
    diff();
  }
}

let h = 0;
for (const id of list) {
  h = (h * 31 + (id % P)) % P;
  const label = labels[id];
  for (let i = 0; i < label.length; i++) h = (h * 31 + label.charCodeAt(i)) % P;
}
console.log(`${inserted} ${removed} ${updated} ${moved} ${h}`);
