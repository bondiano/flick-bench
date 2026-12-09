"""aoc2025-d04, idiomatic: a set of roll positions, a dict of neighbour
counts and a deque as the queue."""

import sys
from collections import deque

OFFSETS = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]


def main():
    with open(sys.argv[1]) as f:
        rows = f.read().splitlines()
    rolls = {(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == "@"}

    def near(x, y):
        """The rolls around (x, y)."""
        return [(x + dx, y + dy) for dx, dy in OFFSETS if (x + dx, y + dy) in rolls]

    counts = {p: len(near(*p)) for p in rolls}
    queue = deque(p for p, c in counts.items() if c < 4)
    accessible = len(queue)
    removed = 0
    while queue:
        p = queue.popleft()
        rolls.remove(p)
        removed += 1
        for n in near(*p):
            counts[n] -= 1
            if counts[n] == 3:
                queue.append(n)
    print(accessible, removed)


if __name__ == "__main__":
    main()
