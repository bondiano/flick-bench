"""aoc2024-d20, fast: distances in a flat list with a margin of wall cells around the grid,
scanned with precomputed diamond offsets."""

import sys

MIN_SAVING = 100
MARGIN = 20  # the largest shortcut radius: no diamond leaves the list
WALL = -1
UNSEEN = 2**31 - 1


def diamond(radius, width):
    """The index offsets dy * width + dx of the diamond of radius, with their distances."""
    return [
        (dy * width + dx, abs(dx) + abs(dy))
        for dy in range(-radius, radius + 1)
        for dx in range(abs(dy) - radius, radius - abs(dy) + 1)
    ]


def shortcuts(dist, track, radius, width):
    """The number of shortcuts of at most radius steps that save at least MIN_SAVING;
    walls hold -1, so they never save enough."""
    offsets = diamond(radius, width)
    count = 0
    for a in track:
        least = dist[a] + MIN_SAVING
        for o, d in offsets:
            if dist[a + o] - d >= least:
                count += 1
    return count


def main():
    with open(sys.argv[1], "rb") as f:
        text = f.read()
    n = text.index(b"\n")
    rows = len(text) // (n + 1)
    width = n + 2 * MARGIN
    dist = [WALL] * (width * (rows + 2 * MARGIN))
    start = end = 0
    for y in range(rows):
        base = (y + MARGIN) * width + MARGIN
        for x in range(n):
            c = text[y * (n + 1) + x]
            if c != 35:
                dist[base + x] = UNSEEN
                if c == 83:
                    start = base + x
                elif c == 69:
                    end = base + x
    steps = (1, width, -1, -width)
    track = [start]
    cur = start
    dist[cur] = 0
    while cur != end:
        for s in steps:
            if dist[cur + s] == UNSEEN:
                dist[cur + s] = dist[cur] + 1
                cur += s
                break
        track.append(cur)
    print(shortcuts(dist, track, 2, width), shortcuts(dist, track, 20, width))


if __name__ == "__main__":
    main()
