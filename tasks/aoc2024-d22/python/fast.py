"""aoc2024-d22, fast: flat lists of 19^4 totals and buyer stamps, indexed by a
rolling base-19 number of the last four changes."""

import sys

P = 1000003
MASK = (1 << 24) - 1
SEQS = 19 * 19 * 19 * 19


def main():
    with open(sys.argv[1], "rb") as f:
        initials = [int(line) for line in f if line.strip()]
    totals = [0] * SEQS
    # stamp[k] == buyer marks sequence k as already offered by this buyer.
    stamp = [0] * SEQS
    total = 0
    for buyer, s in enumerate(initials, 1):
        price = s % 10
        key = 0
        for i in range(2000):
            s = (s ^ (s << 6)) & MASK
            s ^= s >> 5
            s = (s ^ (s << 11)) & MASK
            q = s % 10
            key = (key * 19 + q + 9 - price) % SEQS
            price = q
            if i >= 3 and stamp[key] != buyer:
                stamp[key] = buyer
                totals[key] += q
        total = (total + s) % P
    print(total, max(totals))


if __name__ == "__main__":
    main()
