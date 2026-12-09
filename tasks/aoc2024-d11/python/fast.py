"""aoc2024-d11, fast: two dicts reused across blinks (cleared, not rebuilt),
digit counts by a table of powers of ten."""

import sys

P = 1000003
POW10 = [10**i for i in range(20)]


def main():
    with open(sys.argv[1]) as f:
        blinks, *initial = map(int, f.read().split())
    cur, nxt = {}, {}
    for n in initial:
        cur[n] = cur.get(n, 0) + 1
    part1 = 0
    for i in range(1, blinks + 1):
        nxt.clear()
        get = nxt.get
        for n, count in cur.items():
            if n == 0:
                c = get(1, 0) + count
                nxt[1] = c - P if c >= P else c
                continue
            digits = 1
            while n >= POW10[digits]:
                digits += 1
            if digits & 1:
                m = n * 2024
                c = get(m, 0) + count
                nxt[m] = c - P if c >= P else c
            else:
                left, right = divmod(n, POW10[digits >> 1])
                c = get(left, 0) + count
                nxt[left] = c - P if c >= P else c
                c = get(right, 0) + count
                nxt[right] = c - P if c >= P else c
        cur, nxt = nxt, cur
        if i == 25:
            part1 = sum(cur.values()) % P
    print(part1, sum(cur.values()) % P)


main()
