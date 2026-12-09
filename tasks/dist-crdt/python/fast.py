"""dist-crdt, fast: a replica keeps one sorted list per element whose entries are
tag * 2 + removed, so a merge is one linear merge per element and a remove sets
the flag bits."""

import sys
from bisect import insort

P = 1_000_003


def merge_set(a, b):
    """The union of sorted entry lists a and b; equal tags OR their flags."""
    out = []
    push = out.append
    i = j = 0
    na, nb = len(a), len(b)
    while i < na and j < nb:
        x = a[i]
        y = b[j]
        if x >> 1 < y >> 1:
            push(x)
            i += 1
        elif y >> 1 < x >> 1:
            push(y)
            j += 1
        else:
            push(x | y)
            i += 1
            j += 1
    out += a[i:]
    out += b[j:]
    return out


def main():
    with open(sys.argv[1]) as f:
        seed, n, ops, elements = map(int, f.read().split())
    state = seed
    counters = [[0] * n for _ in range(n)]
    sets = [[[] for _ in range(elements)] for _ in range(n)]
    seq = [0] * n

    def merge(r, q):
        rc, qc = counters[r], counters[q]
        for i in range(n):
            if qc[i] > rc[i]:
                rc[i] = qc[i]
        rs = sets[r]
        for e, b in enumerate(sets[q]):
            if b:
                a = rs[e]
                rs[e] = merge_set(a, b) if a else b[:]

    for _ in range(ops):
        state = state * 48271 % 2147483647
        r = state % n
        state = state * 48271 % 2147483647
        k = state % 10
        if k <= 3:
            state = state * 48271 % 2147483647
            counters[r][r] += 1 + state % 5
        elif k <= 6:
            state = state * 48271 % 2147483647
            seq[r] += 1
            insort(sets[r][state % elements], (r << 20 | seq[r]) << 1)
        elif k <= 8:
            state = state * 48271 % 2147483647
            s = sets[r][state % elements]
            s[:] = [x | 1 for x in s]
        else:
            state = state * 48271 % 2147483647
            q = state % n
            if q != r:
                merge(r, q)
    for q in range(1, n):
        merge(0, q)
    c = d = 0
    for e, s in enumerate(sets[0]):
        live = sum(1 for x in s if not x & 1)
        if live:
            c += 1
            d = (d + (e + 1) * live) % P
    print(sum(counters[0]) % P, c, d)


main()
