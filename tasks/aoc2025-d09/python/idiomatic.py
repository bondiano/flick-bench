"""aoc2025-d09, idiomatic: compressed coordinates with a dict from coordinate
to index, cell flags and prefix sums as lists of rows, and every pair of red
tiles."""

import sys


def compress(coords):
    """The sorted distinct values c and c + 1 of the coordinates c, and the
    index of each: compressed cell i is the tile range values[i] ..
    values[i + 1] - 1."""
    values = sorted({v for c in coords for v in (c, c + 1)})
    return values, {c: i for i, c in enumerate(values)}


def main():
    with open(sys.argv[1]) as f:
        red = [tuple(map(int, line.split(","))) for line in f if line.strip()]
    n = len(red)
    xs, x_index = compress(x for x, _ in red)
    ys, y_index = compress(y for _, y in red)
    edges = [
        (a[0], min(a[1], b[1]), max(a[1], b[1]))
        for a, b in zip(red, red[1:] + red[:1])
        if a[0] == b[0]
    ]

    # A tile of row y is in the polygon when it is in the closure of an
    # inside run of the line just above the row or of the line just below it.
    inside = []
    for y in ys:
        row = [False] * len(xs)
        for above in (True, False):
            cuts = sorted(
                x for x, lo, hi in edges if (lo <= y < hi if above else lo < y <= hi)
            )
            for a, b in zip(cuts[::2], cuts[1::2]):
                for i in range(x_index[a], x_index[b] + 1):
                    row[i] = True
        inside.append(row)

    # sums[j][i]: the inside cells in rows ..j - 1 and columns ..i - 1.
    sums = [[0] * (len(xs) + 1)]
    for row in inside:
        prev, nxt = sums[-1], [0]
        for i, cell in enumerate(row):
            nxt.append(prev[i + 1] + nxt[i] - prev[i] + cell)
        sums.append(nxt)

    cells = [(x_index[x], y_index[y]) for x, y in red]
    part1 = part2 = 0
    for a in range(n):
        (ax, ay), (ac, ar) = red[a], cells[a]
        for b in range(a + 1, n):
            (bx, by), (bc, br) = red[b], cells[b]
            area = (abs(ax - bx) + 1) * (abs(ay - by) + 1)
            part1 = max(part1, area)
            x0, x1 = min(ac, bc), max(ac, bc) + 1
            y0, y1 = min(ar, br), max(ar, br) + 1
            count = sums[y1][x1] - sums[y0][x1] - sums[y1][x0] + sums[y0][x0]
            if count == (x1 - x0) * (y1 - y0):
                part2 = max(part2, area)
    print(part1, part2)


main()
