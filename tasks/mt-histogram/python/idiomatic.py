"""mt-histogram, idiomatic: a minstd generator per chunk, worker w takes chunks
w, w + T, ... in a process pool; partial results merged after the pool finishes."""

import sys
from concurrent.futures import ProcessPoolExecutor
from itertools import islice

M = 2_147_483_647
P = 1_000_003


def minstd(seed):
    state = seed
    while True:
        state = state * 48271 % M
        yield state


def work(seed, chunks, per_chunk, worker, threads):
    hist = [0] * 1024
    acc = 0
    for c in range(worker, chunks, threads):
        for v in islice(minstd(1 + (seed + c * 7919) % (M - 1)), per_chunk):
            hist[v % 1024] += 1
            acc = (acc + (v % P) * (v % 1009)) % P
    return hist, acc


def main():
    with open(sys.argv[1]) as f:
        seed, chunks, per_chunk = map(int, f.read().split())
    threads = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    if threads == 1:
        partials = [work(seed, chunks, per_chunk, 0, 1)]
    else:
        with ProcessPoolExecutor(max_workers=threads) as pool:
            futures = [
                pool.submit(work, seed, chunks, per_chunk, w, threads) for w in range(threads)
            ]
            partials = [f.result() for f in futures]
    hist = [sum(counts) for counts in zip(*(h for h, _ in partials))]
    acc = sum(a for _, a in partials) % P
    h = 0
    for b, count in enumerate(hist):
        h = (h + (count % P) * (b + 1)) % P
    print(h, acc)


if __name__ == "__main__":
    main()
