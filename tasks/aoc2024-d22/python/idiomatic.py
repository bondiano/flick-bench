"""aoc2024-d22, idiomatic: a dict of totals keyed by a tuple of the four changes
and a set of the sequences each buyer has already offered."""

import sys
from collections import defaultdict

P = 1000003
MASK = (1 << 24) - 1


def next_secret(s):
    s = (s ^ (s << 6)) & MASK
    s = (s ^ (s >> 5)) & MASK
    return (s ^ (s << 11)) & MASK


def main():
    with open(sys.argv[1]) as f:
        initials = [int(line) for line in f if line.strip()]
    total = 0
    totals = defaultdict(int)
    for s in initials:
        prices = [s % 10]
        for _ in range(2000):
            s = next_secret(s)
            prices.append(s % 10)
        total = (total + s) % P
        changes = [b - a for a, b in zip(prices, prices[1:])]
        seen = set()
        for i in range(4, len(prices)):
            key = tuple(changes[i - 4 : i])
            if key not in seen:
                seen.add(key)
                totals[key] += prices[i]
    print(total, max(totals.values(), default=0))


if __name__ == "__main__":
    main()
