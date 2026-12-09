"""mt-pipeline, fast: the pipeline of `idiomatic.py` across processes, with
`multiprocessing.Queue(maxsize=capacity)` channels carrying batches of 256
values per message, the minstd step inlined with constants in locals and a
mask for `mod 1024`. `None` closes a queue: T of them in A, one per finished
worker in B."""

import sys
from itertools import repeat
from multiprocessing import Process, Queue

M = 2_147_483_647
P = 1_000_003
BATCH = 256


def produce(seed, items, threads, a):
    m = M
    s = seed
    for start in range(0, items, BATCH):
        batch = []
        for _ in repeat(None, min(BATCH, items - start)):
            s = s * 48271 % m
            batch.append(s)
        a.put(batch)
    for _ in range(threads):
        a.put(None)


def work(a, b):
    m = M
    while (batch := a.get()) is not None:
        out = []
        for v in batch:
            for _ in repeat(None, 32):
                v = v * 48271 % m
            out.append(v)
        b.put(out)
    b.put(None)


def main():
    with open(sys.argv[1]) as f:
        seed, items, capacity = map(int, f.read().split())
    threads = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    a, b = Queue(maxsize=capacity), Queue(maxsize=capacity)
    stages = [Process(target=produce, args=(seed, items, threads, a))]
    stages += [Process(target=work, args=(a, b)) for _ in range(threads)]
    for proc in stages:
        proc.start()
    p = P
    hist = [0] * 1024
    acc = 0
    open_workers = threads
    while open_workers:
        batch = b.get()
        if batch is None:
            open_workers -= 1
            continue
        for w in batch:
            hist[w & 1023] += 1
            acc = (acc + w % p * (w % 1009)) % p
    for proc in stages:
        proc.join()
    h = 0
    for i in range(1024):
        h = (h + hist[i] % P * (i + 1)) % P
    print(h, acc)


if __name__ == "__main__":
    main()
