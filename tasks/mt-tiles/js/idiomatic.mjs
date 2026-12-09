// mt-tiles, idiomatic: one worker thread per worker index, row py goes to
// worker py mod T, an escape function per pixel, partial (S, N) combined after
// every worker has answered.
import { readFileSync } from "node:fs";
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";

const P = 1000003;

// The escape count of the fixed-point point (cx, cy).
function escape(cx, cy, maxiter) {
  let x = 0;
  let y = 0;
  for (let i = 0; i < maxiter; i++) {
    const x2 = (x * x) >> 12;
    const y2 = (y * y) >> 12;
    if (x2 + y2 > 16384) return i;
    [x, y] = [x2 - y2 + cx, ((2 * x * y) >> 12) + cy];
  }
  return maxiter;
}

function processRows({ width, height, maxiter, worker, threads }) {
  let s = 0;
  let n = 0;
  for (let py = worker; py < height; py += threads) {
    const cy = -6144 + Math.floor((py * 12288) / height);
    for (let px = 0; px < width; px++) {
      const count = escape(-10240 + Math.floor((px * 14336) / width), cy, maxiter);
      s = (s + count) % P;
      if (count === maxiter) n++;
    }
  }
  return { s, n };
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
  const [width, height, maxiter] = readFileSync(path, "utf8").trim().split(/\s+/).map(Number);
  const partials = await Promise.all(
    Array.from({ length: threads }, (_, worker) =>
      runWorker({ width, height, maxiter, worker, threads }),
    ),
  );
  const s = partials.reduce((s, part) => (s + part.s) % P, 0);
  const n = partials.reduce((n, part) => n + part.n, 0);
  console.log(`${s} ${n}`);
} else {
  parentPort.postMessage(processRows(workerData));
}
