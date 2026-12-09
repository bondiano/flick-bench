// mt-pipeline, fast: the credit-based pipeline of idiomatic.mjs with batches
// of 256 values per message (an Int32Array whose buffer is transferred, not
// copied, and rewritten in place by a worker; a credit covers one batch),
// Schrage's method for the minstd step (every intermediate fits in int32) and
// a mask for mod 1024.
import { readFileSync } from "node:fs";
import { MessageChannel, Worker, isMainThread, workerData } from "node:worker_threads";

const M = 2147483647;
const P = 1000003;
const BATCH = 256;

const step = (s) => {
  const t = 48271 * (s % 44488) - 3399 * ((s / 44488) | 0);
  return t > 0 ? t : t + M;
};

// Worker i's share of a channel's `capacity` slots, at least one.
const share = (i, threads, capacity) =>
  Math.max(1, Math.floor(capacity / threads) + (i < capacity % threads ? 1 : 0));

function producer({ seed, items, ports, credits }) {
  let s = seed;
  let left = items;
  let turn = 0;
  // Sends round-robin to the workers with credit until none is left.
  const pump = () => {
    for (let idle = 0; left > 0 && idle < ports.length; turn = (turn + 1) % ports.length) {
      if (credits[turn] === 0) {
        idle += 1;
        continue;
      }
      idle = 0;
      const n = Math.min(left, BATCH);
      const batch = new Int32Array(n);
      for (let k = 0; k < n; k++) batch[k] = s = step(s);
      ports[turn].postMessage(batch, [batch.buffer]);
      credits[turn] -= 1;
      left -= n;
    }
    if (left > 0) return;
    for (const port of ports) {
      port.postMessage(null);
      port.unref();
    }
  };
  ports.forEach((port, i) =>
    port.on("message", () => {
      credits[i] += 1;
      if (left > 0) pump();
    }),
  );
  pump();
}

function worker({ a, b, credit }) {
  const held = [];
  let closed = false;
  const drain = () => {
    while (credit > 0 && held.length > 0) {
      const batch = held.shift();
      for (let i = 0; i < batch.length; i++) {
        let w = batch[i];
        for (let k = 0; k < 32; k++) w = step(w);
        batch[i] = w;
      }
      b.postMessage(batch, [batch.buffer]);
      a.postMessage(1);
      credit -= 1;
    }
    if (closed && held.length === 0) {
      closed = false; // close B once
      b.postMessage(null);
      a.unref();
      b.unref();
    }
  };
  a.on("message", (batch) => {
    if (batch === null) closed = true;
    else held.push(batch);
    drain();
  });
  b.on("message", () => {
    credit += 1;
    drain();
  });
}

if (isMainThread) {
  const [path, threadArg = "1"] = process.argv.slice(2);
  const threads = Number(threadArg);
  const [seed, items, capacity] = readFileSync(path, "utf8").trim().split(/\s+/).map(Number);
  const url = new URL(import.meta.url);
  const as = Array.from({ length: threads }, () => new MessageChannel());
  const bs = Array.from({ length: threads }, () => new MessageChannel());
  const ports = as.map((c) => c.port1);
  const credits = as.map((_, i) => share(i, threads, capacity));
  new Worker(url, {
    workerData: { role: "producer", seed, items, ports, credits },
    transferList: ports,
  });
  const hist = new Float64Array(1024);
  let acc = 0;
  let open = threads;
  bs.forEach(({ port1, port2 }, i) => {
    new Worker(url, {
      workerData: { role: "worker", a: as[i].port2, b: port2, credit: share(i, threads, capacity) },
      transferList: [as[i].port2, port2],
    });
    port1.on("message", (batch) => {
      if (batch === null) {
        port1.close();
        open -= 1;
        if (open === 0) {
          const h = hist.reduce((h, n, b) => (h + (n % P) * (b + 1)) % P, 0);
          console.log(`${h} ${acc}`);
        }
        return;
      }
      for (let k = 0; k < batch.length; k++) {
        const w = batch[k];
        hist[w & 1023] += 1;
        acc = (acc + (w % P) * (w % 1009)) % P;
      }
      port1.postMessage(1);
    });
  });
} else if (workerData.role === "producer") {
  producer(workerData);
} else {
  worker(workerData);
}
