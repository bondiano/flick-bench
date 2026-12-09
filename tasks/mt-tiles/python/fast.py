"""mt-tiles, fast: the escape loop inlined as a `for` over a shared range with
`else` for a pixel that never stops, `(2xy) >> 12` as `xy >> 11`, the real
parts precomputed once, one worker process per worker over interleaved
rows."""

import sys
from concurrent.futures import ProcessPoolExecutor

P = 1_000_003


def work(width, height, maxiter, worker, threads):
    p = P
    its = range(maxiter)
    cxs = [-10240 + px * 14336 // width for px in range(width)]
    s = n = 0
    for py in range(worker, height, threads):
        cy = -6144 + py * 12288 // height
        for cx in cxs:
            x = y = 0
            for i in its:
                x2 = x * x >> 12
                y2 = y * y >> 12
                if x2 + y2 > 16384:
                    break
                y = (x * y >> 11) + cy
                x = x2 - y2 + cx
            else:
                i = maxiter
                n += 1
            s = (s + i) % p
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
    s = n = 0
    for ps, pn in partials:
        s = (s + ps) % P
        n += pn
    print(s, n)


if __name__ == "__main__":
    main()
