"""aoc2025-d08, fast: every pair packed into one integer key
(distance << 22 | i << 11 | j) in a flat list sorted in place; flat parent and
size lists."""

import sys

BITS = 11
MASK = (1 << BITS) - 1


def find(parent, i):
    root = i
    while parent[root] != root:
        root = parent[root]
    while parent[i] != root:
        parent[i], i = root, parent[i]
    return root


def main():
    with open(sys.argv[1], "rb") as f:
        coords = list(map(int, f.read().replace(b",", b" ").split()))
    xs, ys, zs = coords[0::3], coords[1::3], coords[2::3]
    n = len(xs)
    assert n <= 1 << BITS, "at most 2048 boxes"
    keys = []
    for i in range(n):
        x, y, z, tag = xs[i], ys[i], zs[i], i << BITS
        keys.extend(
            ((x - xs[j]) ** 2 + (y - ys[j]) ** 2 + (z - zs[j]) ** 2) << 2 * BITS | tag | j
            for j in range(i + 1, n)
        )
    keys.sort()
    parent = list(range(n))
    size = [1] * n
    circuits = n
    part1 = part2 = 0
    for k, key in enumerate(keys):
        if k == n:
            t1 = t2 = t3 = 0
            for r in range(n):
                if parent[r] == r:
                    s = size[r]
                    if s > t1:
                        t1, t2, t3 = s, t1, t2
                    elif s > t2:
                        t2, t3 = s, t2
                    elif s > t3:
                        t3 = s
            part1 = t1 * t2 * t3
        i, j = key >> BITS & MASK, key & MASK
        a, b = find(parent, i), find(parent, j)
        if a == b:
            continue
        if size[a] < size[b]:
            a, b = b, a
        parent[b] = a
        size[a] += size[b]
        circuits -= 1
        if circuits == 1:
            part2 = xs[i] * xs[j]
            break
    print(part1, part2)


if __name__ == "__main__":
    main()
