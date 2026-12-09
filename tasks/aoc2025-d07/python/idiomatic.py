"""aoc2025-d07, idiomatic: a dict from beam column to its number of paths, one per row."""

import sys
from collections import defaultdict

P = 1000003


def main():
    with open(sys.argv[1]) as f:
        rows = f.read().splitlines()
    beams = {rows[0].index("S"): 1}
    hit = 0
    for row in rows[1:]:
        nxt = defaultdict(int)
        for x, paths in beams.items():
            if row[x] == "^":
                hit += 1
                nxt[x - 1] = (nxt[x - 1] + paths) % P
                nxt[x + 1] = (nxt[x + 1] + paths) % P
            else:
                nxt[x] = (nxt[x] + paths) % P
        beams = nxt
    total = 0
    for paths in beams.values():
        total = (total + paths) % P
    print(hit, total)


if __name__ == "__main__":
    main()
