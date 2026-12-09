// mt-histogram, fast: preallocated per-worker typed arrays returned by transfer,
// Schrage's method for the minstd step (every intermediate fits in int32) and a
// mask for mod 1024.
import { readFileSync } from "node:fs";
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";

const M = 2147483647;
const P = 1000003;

function processChunks(seed, chunks, perChunk, worker, threads, hist) {
  let acc = 0;
  for (let c = worker; c < chunks; c += threads) {
    let s = 1 + ((seed + c * 7919) % (M - 1));
    for (let i = 0; i < perChunk; i++) {
      s = 48271 * (s % 44488) - 3399 * ((s / 44488) | 0);
      if (s <= 0) s += M;
      hist[s & 1023]++;
      acc = (acc + (s % P) * (s % 1009)) % P;
    }
  }
  return acc;
}

if (isMainThread) {
  const threads = Number(process.argv[3] ?? 1);
  const [seed, chunks, perChunk] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);
  // Float64Array keeps bucket counts exact past 2^32.
  const hists = Array.from({ length: threads }, () => new Float64Array(1024));
  const accs = await Promise.all(
    hists.map(
      (hist, worker) =>
        new Promise((resolve, reject) => {
          const w = new Worker(new URL(import.meta.url), {
            workerData: { seed, chunks, perChunk, worker, threads, buffer: hist.buffer },
            transferList: [hist.buffer],
          });
          w.once("message", ({ acc, buffer }) => {
            hists[worker] = new Float64Array(buffer);
            resolve(acc);
          });
          w.once("error", reject);
        }),
    ),
  );
  const hist = new Float64Array(1024);
  for (const part of hists) for (let b = 0; b < 1024; b++) hist[b] += part[b];
  let h = 0;
  for (let b = 0; b < 1024; b++) h = (h + (hist[b] % P) * (b + 1)) % P;
  const acc = accs.reduce((a, x) => (a + x) % P, 0);
  console.log(`${h} ${acc}`);
} else {
  const { seed, chunks, perChunk, worker, threads, buffer } = workerData;
  const acc = processChunks(seed, chunks, perChunk, worker, threads, new Float64Array(buffer));
  parentPort.postMessage({ acc, buffer }, [buffer]);
}
