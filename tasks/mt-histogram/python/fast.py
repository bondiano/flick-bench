"""mt-histogram, fast: the minstd step inlined into the loop with constants in
locals, a mask for `mod 1024`, one preallocated histogram per worker process."""

import sys
from concurrent.futures import ProcessPoolExecutor
from itertools import repeat

M = 2_147_483_647
P = 1_000_003


def work(seed, chunks, per_chunk, worker, threads):
    m, p = M, P
    hist = [0] * 1024
    acc = 0
    for c in range(worker, chunks, threads):
        s = 1 + (seed + c * 7919) % (m - 1)
        for _ in repeat(None, per_chunk):
            s = s * 48271 % m
            hist[s & 1023] += 1
            acc = (acc + s % p * (s % 1009)) % p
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
    hist = [0] * 1024
    acc = 0
    for part, a in partials:
        for b in range(1024):
            hist[b] += part[b]
        acc = (acc + a) % P
    h = 0
    for b in range(1024):
        h = (h + hist[b] % P * (b + 1)) % P
    print(h, acc)


if __name__ == "__main__":
    main()
