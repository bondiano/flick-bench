"""aoc2024-d06, idiomatic: sets of (x, y) positions and (x, y, dir) states."""

import sys

DIRS = [(0, -1), (1, 0), (0, 1), (-1, 0)]


def walk(grid, start, extra=None):
    """Cells visited by the walk, or None when the walk loops."""
    height, width = len(grid), len(grid[0])
    x, y = start
    d = 0
    visited = set()
    states = set()
    while True:
        visited.add((x, y))
        state = (x, y, d)
        if state in states:
            return None
        states.add(state)
        dx, dy = DIRS[d]
        nx, ny = x + dx, y + dy
        if not (0 <= nx < width and 0 <= ny < height):
            return visited
        if (nx, ny) == extra or grid[ny][nx] == "#":
            d = (d + 1) % 4
        else:
            x, y = nx, ny


def main():
    with open(sys.argv[1]) as f:
        grid = f.read().splitlines()
    start = next(
        (x, y) for y, row in enumerate(grid) for x, ch in enumerate(row) if ch == "^"
    )
    path = walk(grid, start)
    loops = sum(1 for cell in path if cell != start and walk(grid, start, cell) is None)
    print(len(path), loops)


if __name__ == "__main__":
    main()
