// mt-histogram, idiomatic: one worker thread per worker index, chunk c goes to
// worker c mod T, partial results merged after every worker has answered.
import { readFileSync } from "node:fs";
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";

const M = 2147483647;
const P = 1000003;

function processChunks({ seed, chunks, perChunk, worker, threads }) {
  const hist = new Array(1024).fill(0);
  let acc = 0;
  for (let c = worker; c < chunks; c += threads) {
    let s = 1 + ((seed + c * 7919) % (M - 1));
    for (let i = 0; i < perChunk; i++) {
      s = (s * 48271) % M;
      hist[s % 1024] += 1;
      acc = (acc + (s % P) * (s % 1009)) % P;
    }
  }
  return { hist, acc };
}

function runWorker(data) {
  return new Promise((resolve, reject) => {
    const worker = new Worker(new URL(import.meta.url), { workerData: data });
    worker.once("message", resolve);
    worker.once("error", reject);
  });
}

if (isMainThread) {
  const [path, threadArg = "1"] = process.argv.slice(2);
  const threads = Number(threadArg);
  const [seed, chunks, perChunk] = readFileSync(path, "utf8").trim().split(/\s+/).map(Number);
  const partials = await Promise.all(
    Array.from({ length: threads }, (_, worker) =>
      runWorker({ seed, chunks, perChunk, worker, threads }),
    ),
  );
  const hist = new Array(1024).fill(0);
  let acc = 0;
  for (const part of partials) {
    part.hist.forEach((n, b) => (hist[b] += n));
    acc = (acc + part.acc) % P;
  }
  const h = hist.reduce((h, n, b) => (h + (n % P) * (b + 1)) % P, 0);
  console.log(`${h} ${acc}`);
} else {
  parentPort.postMessage(processChunks(workerData));
}
