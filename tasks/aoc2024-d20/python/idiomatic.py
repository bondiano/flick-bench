"""aoc2024-d20, idiomatic: a dict from (x, y) track cells to their distance from the start,
and a scan of the diamond around every track cell."""

import sys

MIN_SAVING = 100


def distances(rows):
    """The distance of every track cell, by one walk from S to E."""
    cells = {(x, y): c for y, row in enumerate(rows) for x, c in enumerate(row)}
    start = next(p for p, c in cells.items() if c == "S")
    end = next(p for p, c in cells.items() if c == "E")
    dist = {start: 0}
    prev, cur = start, start
    while cur != end:
        x, y = cur
        nxt = next(
            p
            for p in ((x + 1, y), (x, y + 1), (x - 1, y), (x, y - 1))
            if p != prev and cells[p] != "#"
        )
        dist[nxt] = dist[cur] + 1
        prev, cur = cur, nxt
    return dist


def shortcuts(dist, radius):
    """The number of shortcuts of at most radius steps that save at least MIN_SAVING."""
    count = 0
    for (x, y), here in dist.items():
        for dy in range(-radius, radius + 1):
            rest = radius - abs(dy)
            for dx in range(-rest, rest + 1):
                there = dist.get((x + dx, y + dy))
                if there is not None and there - here - abs(dx) - abs(dy) >= MIN_SAVING:
                    count += 1
    return count


def main():
    with open(sys.argv[1]) as f:
        rows = f.read().split()
    dist = distances(rows)
    print(shortcuts(dist, 2), shortcuts(dist, 20))


if __name__ == "__main__":
    main()
