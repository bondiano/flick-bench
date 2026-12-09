"""aoc2025-d09, fast: sorted coordinate lists searched by bisection, the
vertical edges sorted by column once, one flat list of prefix sums."""

import sys
from bisect import bisect_left
from itertools import accumulate
from operator import add


def main():
    with open(sys.argv[1], "rb") as f:
        lines = f.read().split()
    px = [0] * len(lines)
    py = [0] * len(lines)
    for k, line in enumerate(lines):
        x, y = line.split(b",")
        px[k], py[k] = int(x), int(y)
    n = len(px)
    xs = sorted(set(px) | {c + 1 for c in px})
    ys = sorted(set(py) | {c + 1 for c in py})
    edges = sorted(
        (bisect_left(xs, px[i]), min(py[i], py[i - 1]), max(py[i], py[i - 1]))
        for i in range(n)
        if px[i] == px[i - 1]
    )

    # sums[j * stride + i]: the inside cells in rows ..j - 1 and columns
    # ..i - 1. A tile of row y is inside when it is in the closure of an
    # inside run of the line just above the row or of the line just below it.
    w = len(xs)
    stride = w + 1
    sums = [0] * ((len(ys) + 1) * stride)
    for j, y in enumerate(ys):
        row = bytearray(w)
        for t in (y, y - 1):
            start = -1
            for col, lo, hi in edges:
                if lo <= t < hi:
                    if start < 0:
                        start = col
                    else:
                        row[start : col + 1] = b"\x01" * (col + 1 - start)
                        start = -1
        prev, base = j * stride + 1, (j + 1) * stride + 1
        sums[base : base + w] = map(add, sums[prev : prev + w], accumulate(row))

    cols = [bisect_left(xs, x) for x in px]
    # rows are kept multiplied by the stride, as offsets into sums
    rows = [bisect_left(ys, y) * stride for y in py]
    part1 = part2 = 0
    for a in range(n):
        ax, ay, ac, ar = px[a], py[a], cols[a], rows[a]
        for b in range(a + 1, n):
            area = (abs(ax - px[b]) + 1) * (abs(ay - py[b]) + 1)
            if area > part1:
                part1 = area
            bc, br = cols[b], rows[b]
            c0, c1 = (ac, bc + 1) if ac < bc else (bc, ac + 1)
            lo, hi = (ar, br + stride) if ar < br else (br, ar + stride)
            count = sums[hi + c1] - sums[lo + c1] - sums[hi + c0] + sums[lo + c0]
            if count * stride == (c1 - c0) * (hi - lo) and area > part2:
                part2 = area
    print(part1, part2)


main()
