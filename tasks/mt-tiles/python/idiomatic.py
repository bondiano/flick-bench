"""mt-tiles, idiomatic: an escape function per pixel, worker w takes rows
w, w + T, ... in a process pool; partial (S, N) combined after the pool
finishes."""

import sys
from concurrent.futures import ProcessPoolExecutor

P = 1_000_003


def escape(cx, cy, maxiter):
    """The escape count of the fixed-point point (cx, cy)."""
    x = y = 0
    for i in range(maxiter):
        x2, y2 = (x * x) >> 12, (y * y) >> 12
        if x2 + y2 > 16384:
            return i
        x, y = x2 - y2 + cx, ((2 * x * y) >> 12) + cy
    return maxiter


def work(width, height, maxiter, worker, threads):
    s = n = 0
    for py in range(worker, height, threads):
        cy = -6144 + py * 12288 // height
        for px in range(width):
            count = escape(-10240 + px * 14336 // width, cy, maxiter)
            s = (s + count) % P
            n += count == maxiter
    return s, n


def main():
    with open(sys.argv[1]) as f:
        width, height, maxiter = map(int, f.read().split())
    threads = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    if threads == 1:
        partials = [work(width, height, maxiter, 0, 1)]
    else:
        with ProcessPoolExecutor(max_workers=threads) as pool:
            futures = [
                pool.submit(work, width, height, maxiter, w, threads) for w in range(threads)
            ]
            partials = [f.result() for f in futures]
    s = sum(ps for ps, _ in partials) % P
    n = sum(pn for _, pn in partials)
    print(s, n)


if __name__ == "__main__":
    main()
