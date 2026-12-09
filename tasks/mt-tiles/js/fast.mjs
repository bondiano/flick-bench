// mt-tiles, fast: one worker thread per worker index over interleaved rows, the
// escape loop inlined on int32 values with per-worker accumulators and the real
// parts precomputed once in an Int32Array.
import { readFileSync } from "node:fs";
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";

const P = 1000003;

function processRows(width, height, maxiter, worker, threads) {
  const cxs = new Int32Array(width);
  for (let px = 0; px < width; px++) cxs[px] = -10240 + (((px * 14336) / width) | 0);
  let s = 0;
  let n = 0;
  for (let py = worker; py < height; py += threads) {
    const cy = -6144 + (((py * 12288) / height) | 0);
    for (let px = 0; px < width; px++) {
      const cx = cxs[px];
      let x = 0;
      let y = 0;
      let i = 0;
      for (; i < maxiter; i++) {
        const x2 = (x * x) >> 12;
        const y2 = (y * y) >> 12;
        if (x2 + y2 > 16384) break;
        y = (((2 * x * y) >> 12) + cy) | 0;
        x = (x2 - y2 + cx) | 0;
      }
      s = (s + i) % P;
      if (i === maxiter) n++;
    }
  }
  return [s, n];
}

if (isMainThread) {
  const threads = Number(process.argv[3] ?? 1);
  const [width, height, maxiter] = readFileSync(process.argv[2], "utf8").trim().split(/\s+/).map(Number);
  const partials = await Promise.all(
    Array.from(
      { length: threads },
      (_, worker) =>
        new Promise((resolve, reject) => {
          const w = new Worker(new URL(import.meta.url), {
            workerData: [width, height, maxiter, worker, threads],
          });
          w.once("message", resolve);
          w.once("error", reject);
        }),
    ),
  );
  let s = 0;
  let n = 0;
  for (const [ps, pn] of partials) {
    s = (s + ps) % P;
    n += pn;
  }
  console.log(`${s} ${n}`);
} else {
  parentPort.postMessage(processRows(...workerData));
}
