"""render-signals, fast: forward and reverse edges in flat CSR lists, heapq
over a flat list of ids, and per-batch stamps for "written" and "queued"
instead of clearing; the hot loop keeps everything in locals."""

import sys
from heapq import heappop, heappush

P = 1000003


def main() -> None:
    with open(sys.argv[1]) as f:
        seed, n, batches, batch = map(int, f.read().split())
    state = seed
    sources = n // 8
    m = n - sources
    values = [0] * n
    for i in range(sources):
        state = state * 48271 % 2147483647
        values[i] = state % 1000
    # Derived signal j (id sources + j) reads dep[start[j]:start[j + 1]].
    start = [0] * (m + 1)
    dep: list[int] = []
    op = [0] * m
    rev_start = [0] * (n + 1)
    for i in range(sources, n):
        state = state * 48271 % 2147483647
        for _ in range(1 + state % 3):
            state = state * 48271 % 2147483647
            d = state % i
            dep.append(d)
            rev_start[d + 1] += 1
        start[i - sources + 1] = len(dep)
        state = state * 48271 % 2147483647
        op[i - sources] = state % 3

    def evaluate(i: int) -> int:
        j = i - sources
        lo, hi = start[j], start[j + 1]
        o = op[j]
        if o == 0:
            total = 0
            for e in range(lo, hi):
                total += values[dep[e]]
            return total % 1000
        if o == 1:
            best = 0
            for e in range(lo, hi):
                v = values[dep[e]]
                if v > best:
                    best = v
            return best
        return (3 * values[dep[lo]] + values[dep[hi - 1]]) % 1000

    for i in range(sources, n):
        values[i] = evaluate(i)
    for i in range(n):
        rev_start[i + 1] += rev_start[i]
    # Dependents of i: rev[rev_start[i]:rev_start[i + 1]].
    fill = rev_start[:n]
    rev = [0] * len(dep)
    for j in range(m):
        for e in range(start[j], start[j + 1]):
            d = dep[e]
            rev[fill[d]] = sources + j
            fill[d] += 1

    written = [0] * sources
    before = [0] * sources
    queued = [0] * n
    heap: list[int] = []
    recomputed = h = 0
    for b in range(1, batches + 1):
        touched = []
        for _ in range(batch):
            state = state * 48271 % 2147483647
            s = state % sources
            if written[s] != b:
                written[s] = b
                before[s] = values[s]
                touched.append(s)
            state = state * 48271 % 2147483647
            values[s] = state % 1000
        for s in touched:
            if values[s] != before[s]:
                h = (h + (s + 1) * (values[s] + 1)) % P
                for e in range(rev_start[s], rev_start[s + 1]):
                    d = rev[e]
                    if queued[d] != b:
                        queued[d] = b
                        heappush(heap, d)
        while heap:
            i = heappop(heap)
            recomputed += 1
            v = evaluate(i)
            if v != values[i]:
                values[i] = v
                h = (h + (i + 1) * (v + 1)) % P
                for e in range(rev_start[i], rev_start[i + 1]):
                    d = rev[e]
                    if queued[d] != b:
                        queued[d] = b
                        heappush(heap, d)
    f = 0
    for i in range(n):
        f = (f + (i + 1) * values[i]) % P
    print(recomputed, h, f)


if __name__ == "__main__":
    main()
