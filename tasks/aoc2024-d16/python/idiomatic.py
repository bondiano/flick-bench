"""aoc2024-d16, idiomatic: heapq of (cost, state) and dicts of (x, y, dir) states to costs."""

import heapq
import math
import sys

# East, south, west, north: turning right adds 1.
DIRS = [(1, 0), (0, 1), (-1, 0), (0, -1)]


def search(grid, seeds, sign):
    """The cheapest cost of every reachable state from the seeds; sign is 1 forward, -1 backward."""
    dist = {s: 0 for s in seeds}
    queue = [(0, s) for s in seeds]
    heapq.heapify(queue)
    while queue:
        cost, (x, y, d) = heapq.heappop(queue)
        if cost > dist[(x, y, d)]:
            continue
        dx, dy = DIRS[d]
        nx, ny = x + sign * dx, y + sign * dy
        moves = [((x, y, (d + 1) % 4), cost + 1000), ((x, y, (d + 3) % 4), cost + 1000)]
        if grid[ny][nx] != "#":
            moves.append(((nx, ny, d), cost + 1))
        for s, c in moves:
            if c < dist.get(s, math.inf):
                dist[s] = c
                heapq.heappush(queue, (c, s))
    return dist


def find(grid, ch):
    return next((x, y) for y, row in enumerate(grid) for x, c in enumerate(row) if c == ch)


def main():
    with open(sys.argv[1]) as f:
        grid = f.read().splitlines()
    sx, sy = find(grid, "S")
    ex, ey = find(grid, "E")
    forward = search(grid, [(sx, sy, 0)], 1)
    ends = [(ex, ey, d) for d in range(4)]
    backward = search(grid, ends, -1)
    best = min(forward.get(s, math.inf) for s in ends)
    tiles = {(x, y) for (x, y, d), f in forward.items() if f + backward.get((x, y, d), math.inf) == best}
    print(best, len(tiles))


if __name__ == "__main__":
    main()
