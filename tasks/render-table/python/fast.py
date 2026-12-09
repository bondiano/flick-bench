"""render-table, fast: rows in flat column lists; per query one comprehension
selects the row ids, heapq.nsmallest keeps the best k in a bounded heap (it
breaks ties by input order, which is ascending id), and 16 per-category
accumulators sum the weights."""

import sys
from heapq import nsmallest

P = 1_000_003


def main():
    with open(sys.argv[1]) as f:
        seed, n, queries = map(int, f.read().split())
    state = seed

    def below(k):
        nonlocal state
        state = state * 48271 % 2147483647
        return state % k

    category, price, qty, day = [], [], [], []
    for _ in range(n):
        category.append(below(16))
        price.append(1 + below(100000))
        qty.append(below(100))
        day.append(below(365))
    weight = [p * q for p, q in zip(price, qty)]
    # Sort costs, smaller first: descending price, descending qty, ascending day.
    costs = ([-p for p in price], [-q for q in qty], day)
    ids = range(n)

    a = b = 0
    for _ in range(queries):
        mask = 1 + below(65535)
        lo = below(365)
        hi = lo + below(365 - lo)
        k = 1 + below(50)
        cost = costs[below(3)]
        selected = [i for i, c, d in zip(ids, category, day) if mask >> c & 1 and lo <= d <= hi]
        acc = [0] * 16
        for i in selected:
            acc[category[i]] += weight[i]
        page = nsmallest(k, selected, key=cost.__getitem__)
        a = (a + sum((j + 1) * (i + 1) for j, i in enumerate(page))) % P
        b = (b + sum((c + 1) * (s % P) for c, s in enumerate(acc))) % P
    print(a, b)


if __name__ == "__main__":
    main()
