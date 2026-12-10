"""aoc2025-d05, idiomatic: (start, end) tuples sorted with sorted(), merged
into disjoint ranges, and bisect per id."""

import sys
from bisect import bisect_right


def main():
    with open(sys.argv[1]) as f:
        head, tail = f.read().split("\n\n")
    ranges = sorted(tuple(map(int, line.split("-"))) for line in head.splitlines())
    merged = []
    for a, b in ranges:
        if merged and a <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], b)
        else:
            merged.append([a, b])
    starts = [a for a, _ in merged]
    fresh = 0
    for line in tail.split():
        id_ = int(line)
        i = bisect_right(starts, id_)
        if i > 0 and id_ <= merged[i - 1][1]:
            fresh += 1
    total = sum(b - a + 1 for a, b in merged)
    print(fresh, total)


if __name__ == "__main__":
    main()
