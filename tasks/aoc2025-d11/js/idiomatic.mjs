// aoc2025-d11, idiomatic: maps from names to outputs, incoming counts and
// path counts; one topological order by Kahn's algorithm.
import { readFileSync } from "node:fs";

const P = 1000003;

const outputs = new Map();
const incoming = new Map();
for (const line of readFileSync(process.argv[2], "utf8").trimEnd().split("\n")) {
  const [name, rest] = line.split(": ");
  const outs = rest.split(" ");
  outputs.set(name, outs);
  if (!incoming.has(name)) incoming.set(name, 0);
  for (const o of outs) incoming.set(o, (incoming.get(o) ?? 0) + 1);
}
const queue = [...incoming].filter(([, n]) => n === 0).map(([name]) => name);
// the queue keeps every device; `head` is the next one to take
for (let head = 0; head < queue.length; head++) {
  for (const o of outputs.get(queue[head]) ?? []) {
    const n = incoming.get(o) - 1;
    incoming.set(o, n);
    if (n === 0) queue.push(o);
  }
}
// part 1: paths from you; part 2: paths from svr by visited set (none, dac, fft, both)
const paths = new Map([["you", 1]]);
const states = new Map([["svr", [1, 0, 0, 0]]]);
for (const name of queue) {
  const here = paths.get(name) ?? 0;
  const from = states.get(name) ?? [0, 0, 0, 0];
  for (const o of outputs.get(name) ?? []) {
    paths.set(o, ((paths.get(o) ?? 0) + here) % P);
    const bit = o === "dac" ? 1 : o === "fft" ? 2 : 0;
    const to = states.get(o) ?? [0, 0, 0, 0];
    from.forEach((count, seen) => {
      to[seen | bit] = (to[seen | bit] + count) % P;
    });
    states.set(o, to);
  }
}
console.log(`${paths.get("out") ?? 0} ${(states.get("out") ?? [0, 0, 0, 0])[3]}`);
