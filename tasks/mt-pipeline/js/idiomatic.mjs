// mt-pipeline, idiomatic: a producer worker thread, T worker threads and the
// main thread as the consumer, joined by MessageChannels; one message per
// value. Both channels are bounded by credits: the producer sends a worker
// one value per credit (the worker's share of `capacity`) and gets the credit
// back once the worker has passed the value on; a worker sends one value per
// credit granted by the consumer, which gives it back for every value taken.
// `null` closes a channel.
import { readFileSync } from "node:fs";
import { MessageChannel, Worker, isMainThread, workerData } from "node:worker_threads";

const M = 2147483647;
const P = 1000003;

const next = (s) => (s * 48271) % M;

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
      s = next(s);
      ports[turn].postMessage(s);
      credits[turn] -= 1;
      left -= 1;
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
      let w = held.shift();
      for (let k = 0; k < 32; k++) w = next(w);
      b.postMessage(w);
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
  a.on("message", (v) => {
    if (v === null) closed = true;
    else held.push(v);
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
  const hist = new Array(1024).fill(0);
  let acc = 0;
  let open = threads;
  bs.forEach(({ port1, port2 }, i) => {
    new Worker(url, {
      workerData: { role: "worker", a: as[i].port2, b: port2, credit: share(i, threads, capacity) },
      transferList: [as[i].port2, port2],
    });
    port1.on("message", (w) => {
      if (w === null) {
        port1.close();
        open -= 1;
        if (open === 0) {
          const h = hist.reduce((h, n, b) => (h + (n % P) * (b + 1)) % P, 0);
          console.log(`${h} ${acc}`);
        }
        return;
      }
      hist[w % 1024] += 1;
      acc = (acc + (w % P) * (w % 1009)) % P;
      port1.postMessage(1);
    });
  });
} else if (workerData.role === "producer") {
  producer(workerData);
} else {
  worker(workerData);
}
