"""mt-pipeline, idiomatic: `queue.Queue(maxsize=capacity)` channels between
threads, one thread per stage and per worker; one message per value. A
queue cannot be closed, so `None` closes it: T of them in A, one per finished
worker in B."""

import sys
import threading
from queue import Queue

M = 2_147_483_647
P = 1_000_003


def produce(seed, items, threads, a):
    s = seed
    for _ in range(items):
        s = s * 48271 % M
        a.put(s)
    for _ in range(threads):
        a.put(None)


def work(a, b):
    while (v := a.get()) is not None:
        for _ in range(32):
            v = v * 48271 % M
        b.put(v)
    b.put(None)


def main():
    with open(sys.argv[1]) as f:
        seed, items, capacity = map(int, f.read().split())
    threads = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    a, b = Queue(maxsize=capacity), Queue(maxsize=capacity)
    stages = [threading.Thread(target=produce, args=(seed, items, threads, a))]
    stages += [threading.Thread(target=work, args=(a, b)) for _ in range(threads)]
    for t in stages:
        t.start()
    hist = [0] * 1024
    acc = 0
    open_workers = threads
    while open_workers:
        w = b.get()
        if w is None:
            open_workers -= 1
            continue
        hist[w % 1024] += 1
        acc = (acc + (w % P) * (w % 1009)) % P
    for t in stages:
        t.join()
    h = 0
    for i, count in enumerate(hist):
        h = (h + (count % P) * (i + 1)) % P
    print(h, acc)


if __name__ == "__main__":
    main()
