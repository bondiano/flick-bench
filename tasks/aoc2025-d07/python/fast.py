"""aoc2025-d07, fast: two flat lists of path counts, swapped between rows.

A count is kept in 1..P (P standing for 0), so 0 marks a column without a beam.
"""

import sys

P = 1000003
SPLITTER = ord("^")


def main():
    with open(sys.argv[1], "rb") as f:
        text = f.read()
    width = text.index(b"\n")
    height = len(text) // (width + 1)
    cur = [0] * width
    nxt = [0] * width
    cur[text.index(b"S")] = 1
    hit = 0
    for y in range(1, height):
        row = text[y * (width + 1) : y * (width + 1) + width]
        for x, n in enumerate(cur):
            if n == 0:
                continue
            cur[x] = 0
            if row[x] == SPLITTER:
                hit += 1
                s = nxt[x - 1] + n
                nxt[x - 1] = s - P if s > P else s
                s = nxt[x + 1] + n
                nxt[x + 1] = s - P if s > P else s
            else:
                s = nxt[x] + n
                nxt[x] = s - P if s > P else s
        cur, nxt = nxt, cur
    total = 0
    for n in cur:
        total = (total + n) % P
    print(hit, total)


if __name__ == "__main__":
    main()
