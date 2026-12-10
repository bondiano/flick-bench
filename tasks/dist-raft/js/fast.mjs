// dist-raft, fast: node fields in typed arrays, all logs in flat typed arrays
// of terms and values (ticks slots per node) with explicit lengths;
// replication copies only the suffix after the common prefix.
import { readFileSync } from "node:fs";

const P = 1000003;

const [seed, n, ticks, rate] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);
const cap = ticks;

let state = seed;
function below(k) {
  state = (state * 48271) % 2147483647;
  return state % k;
}

const term = new Int32Array(n);
const lead = new Uint8Array(n);
const side = new Uint8Array(n);
const len = new Int32Array(n);
const commit = new Int32Array(n);
const logTerm = new Int32Array(n * cap);
const logValue = new Int32Array(n * cap);
lead[0] = 1;
let truncated = 0;

for (let t = 0; t < ticks; t++) {
  if (below(rate) === 0) for (let i = 0; i < n; i++) side[i] = below(2);
  let ones = 0;
  for (let i = 0; i < n; i++) ones += side[i];
  const maj = ones > n >> 1 ? 1 : 0;

  let high = 0;
  let top = 0;
  let has = false;
  for (let i = 0; i < n; i++) {
    if (term[i] > top) top = term[i];
    if (side[i] === maj && term[i] > high) high = term[i];
  }
  for (let i = 0; i < n; i++) {
    if (side[i] === maj && lead[i] === 1 && term[i] === high) {
      has = true;
      break;
    }
  }
  if (!has) {
    let cand = -1;
    let bestLast = 0;
    let bestLen = 0;
    for (let i = 0; i < n; i++) {
      if (side[i] !== maj) continue;
      const last = len[i] > 0 ? logTerm[i * cap + len[i] - 1] : 0;
      if (cand < 0 || last > bestLast || (last === bestLast && len[i] > bestLen)) {
        cand = i;
        bestLast = last;
        bestLen = len[i];
      }
      term[i] = top + 1;
      lead[i] = 0;
    }
    lead[cand] = 1;
  }

  for (let i = 0; i < n; i++) {
    if (lead[i] === 1) {
      logTerm[i * cap + len[i]] = term[i];
      logValue[i * cap + len[i]] = below(1000000);
      len[i]++;
    }
  }

  for (let i = 0; i < n; i++) {
    if (lead[i] === 0) continue;
    const bi = i * cap;
    const li = len[i];
    for (let j = 0; j < n; j++) {
      if (j === i || side[j] !== side[i]) continue;
      if (term[j] > term[i]) {
        lead[i] = 0;
        break;
      }
      term[j] = term[i];
      lead[j] = 0;
      const bj = j * cap;
      const lj = len[j];
      let p = li < lj ? li : lj;
      while (p > 0 && logTerm[bi + p - 1] !== logTerm[bj + p - 1]) p--;
      truncated += lj - p;
      for (let k = p; k < li; k++) {
        logTerm[bj + k] = logTerm[bi + k];
        logValue[bj + k] = logValue[bi + k];
      }
      len[j] = li;
    }
  }

  for (let i = 0; i < n; i++) {
    const l = len[i];
    if (lead[i] === 1 && side[i] === maj && l > 0 && logTerm[i * cap + l - 1] === term[i]) {
      for (let j = 0; j < n; j++) if (side[j] === maj) commit[j] = l;
    }
  }
}

let c = 0;
let lo = 0;
for (let i = 0; i < n; i++) {
  if (commit[i] > c) {
    c = commit[i];
    lo = i;
  }
}
let d = 0;
for (let k = 0; k < c; k++) d = (d + (k + 1) * logValue[lo * cap + k]) % P;
console.log(`${c} ${d} ${truncated}`);
