"""aoc2024-d06, fast: flat bytearray grid, direction bit sets with generation stamps."""

import sys

DX = (0, 1, 0, -1)
DY = (-1, 0, 1, 0)
WALL = ord("#")


def run(grid, width, height, start, stamp, dirs, generation, path):
    """Walks from the start; False when it loops. Appends first visits to path unless it is None."""
    x, y, d = start % width, start // width, 0
    i = start
    while True:
        if stamp[i] != generation:
            stamp[i] = generation
            dirs[i] = 0
            if path is not None:
                path.append(i)
        bit = 1 << d
        if dirs[i] & bit:
            return False
        dirs[i] |= bit
        nx = x + DX[d]
        ny = y + DY[d]
        if nx < 0 or ny < 0 or nx >= width or ny >= height:
            return True
        ni = ny * width + nx
        if grid[ni] == WALL:
            d = (d + 1) & 3
        else:
            x, y, i = nx, ny, ni


def main():
    with open(sys.argv[1], "rb") as f:
        text = f.read().replace(b"\r", b"")
    width = text.index(b"\n")
    grid = bytearray(text.replace(b"\n", b""))
    height = len(grid) // width
    start = grid.index(b"^")
    # stamp[i] == generation marks cell i as seen in this walk; dirs[i] holds its direction bits.
    stamp = [0] * len(grid)
    dirs = bytearray(len(grid))
    path = []
    run(grid, width, height, start, stamp, dirs, 1, path)
    loops = 0
    generation = 1
    for c in path:
        if c == start:
            continue
        generation += 1
        grid[c] = WALL
        if not run(grid, width, height, start, stamp, dirs, generation, None):
            loops += 1
        grid[c] = ord(".")
    print(len(path), loops)


if __name__ == "__main__":
    main()
