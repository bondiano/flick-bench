"""render-table, idiomatic: a list of row dataclasses; per query a filtering
comprehension, a full sort of the selected rows by a key, the first k, and a
group-by into a dict from category to its sum."""

import sys
from collections import defaultdict
from dataclasses import dataclass

P = 1_000_003


@dataclass(frozen=True)
class Row:
    id: int
    category: int
    price: int
    qty: int
    day: int


ORDERS = (
    lambda r: (-r.price, r.id),
    lambda r: (-r.qty, r.id),
    lambda r: (r.day, r.id),
)


def main():
    with open(sys.argv[1]) as f:
        seed, n, queries = map(int, f.read().split())
    state = seed

    def below(k):
        nonlocal state
        state = state * 48271 % 2147483647
        return state % k

    rows = []
    for i in range(n):
        category = below(16)
        price = 1 + below(100000)
        qty = below(100)
        day = below(365)
        rows.append(Row(i, category, price, qty, day))

    a = b = 0
    for _ in range(queries):
        mask = 1 + below(65535)
        lo = below(365)
        hi = lo + below(365 - lo)
        k = 1 + below(50)
        key = below(3)
        selected = [r for r in rows if mask >> r.category & 1 and lo <= r.day <= hi]
        page = sorted(selected, key=ORDERS[key])[:k]
        a = (a + sum((j + 1) * (r.id + 1) for j, r in enumerate(page))) % P
        sums = defaultdict(int)
        for r in selected:
            sums[r.category] += r.price * r.qty
        b = (b + sum((c + 1) * (s % P) for c, s in sums.items())) % P
    print(a, b)


if __name__ == "__main__":
    main()
