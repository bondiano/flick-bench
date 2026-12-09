"""aoc2024-d16, fast: flat cost lists over states cell*4+facing and heapq (the
standard binary heap, in C) over packed int keys cost << shift | state."""

import heapq
import sys

UNSEEN = 1 << 62
WALL = ord("#")


def search(grid, seeds, steps):
    """The cheapest cost of every state from the seeds; a step moves cell c facing d to c + steps[d]."""
    states = len(grid) * 4
    shift = (states - 1).bit_length()
    mask = (1 << shift) - 1
    dist = [UNSEEN] * states
    for s in seeds:
        dist[s] = 0
    heap = sorted(seeds)
    push, pop = heapq.heappush, heapq.heappop
    while heap:
        key = pop(heap)
        cost = key >> shift
        s = key & mask
        if cost > dist[s]:
            continue
        d = s & 3
        base = s - d
        ahead = base + steps[d]
        if grid[ahead >> 2] != WALL:
            t = ahead + d
            if cost + 1 < dist[t]:
                dist[t] = cost + 1
                push(heap, (cost + 1) << shift | t)
        turn = cost + 1000
        for t in (base + ((d + 1) & 3), base + ((d + 3) & 3)):
            if turn < dist[t]:
                dist[t] = turn
                push(heap, turn << shift | t)
    return dist


def main():
    with open(sys.argv[1], "rb") as f:
        text = f.read().replace(b"\r", b"")
    width = text.index(b"\n")
    grid = text.replace(b"\n", b"")
    start, end = grid.index(b"S"), grid.index(b"E")
    # Steps in state units (cell offset * 4): east, south, west, north.
    forward = search(grid, [start * 4], (4, 4 * width, -4, -4 * width))
    ends = [end * 4 + d for d in range(4)]
    backward = search(grid, ends, (-4, -4 * width, 4, 4 * width))
    best = min(forward[s] for s in ends)
    tiles = 0
    for c in range(len(grid)):
        for s in range(c * 4, c * 4 + 4):
            if forward[s] + backward[s] == best:
                tiles += 1
                break
    print(best, tiles)


if __name__ == "__main__":
    main()
