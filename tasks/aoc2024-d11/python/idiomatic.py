"""aoc2024-d11, idiomatic: a Counter from stone value to count, rebuilt every blink."""

import sys
from collections import Counter

P = 1000003


def blink_one(n):
    """The stones that n becomes after one blink."""
    if n == 0:
        return (1,)
    digits = str(n)
    if len(digits) % 2 == 0:
        half = len(digits) // 2
        return int(digits[:half]), int(digits[half:])
    return (n * 2024,)


def blink(stones):
    nxt = Counter()
    for n, count in stones.items():
        for m in blink_one(n):
            nxt[m] = (nxt[m] + count) % P
    return nxt


def total(stones):
    return sum(stones.values()) % P


def main():
    with open(sys.argv[1]) as f:
        blinks, *initial = map(int, f.read().split())
    stones = Counter(initial)
    part1 = 0
    for i in range(1, blinks + 1):
        stones = blink(stones)
        if i == 25:
            part1 = total(stones)
    print(part1, total(stones))


main()
