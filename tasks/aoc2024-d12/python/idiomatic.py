"""aoc2024-d12, idiomatic: the grid as rows, a set of visited (x, y) positions
and a flood fill with a list as the stack."""

import sys

NEIGHBOURS = [(0, -1), (1, 0), (0, 1), (-1, 0)]
DIAGONALS = [(1, -1), (1, 1), (-1, 1), (-1, -1)]


def main():
    with open(sys.argv[1]) as f:
        grid = f.read().splitlines()
    height, width = len(grid), len(grid[0])

    def at(x, y):
        return grid[y][x] if 0 <= x < width and 0 <= y < height else None

    def corners(x, y):
        """Corners of the region on cell (x, y): outer when both sides towards a
        diagonal leave the region, inner when both stay in it but the diagonal
        cell does not."""
        letter = at(x, y)
        n = 0
        for dx, dy in DIAGONALS:
            side = at(x + dx, y) == letter
            other = at(x, y + dy) == letter
            diagonal = at(x + dx, y + dy) == letter
            if (not side and not other) or (side and other and not diagonal):
                n += 1
        return n

    visited = set()
    price = discounted = 0
    for y in range(height):
        for x in range(width):
            if (x, y) in visited:
                continue
            visited.add((x, y))
            letter = grid[y][x]
            stack = [(x, y)]
            area = perimeter = sides = 0
            while stack:
                cx, cy = stack.pop()
                area += 1
                sides += corners(cx, cy)
                for dx, dy in NEIGHBOURS:
                    nxt = (cx + dx, cy + dy)
                    if at(*nxt) != letter:
                        perimeter += 1
                    elif nxt not in visited:
                        visited.add(nxt)
                        stack.append(nxt)
            price += area * perimeter
            discounted += area * sides
    print(price, discounted)


if __name__ == "__main__":
    main()
