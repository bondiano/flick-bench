"""render-keyed-diff, idiomatic: Row named tuples in a list, a dict from id to old
index, the built-in stable sort and a bisect-based patience LIS."""

import sys
from bisect import bisect_left
from dataclasses import dataclass
from typing import NamedTuple

ADJ = (
    "quick silent brave tiny bright calm eager fancy gentle happy "
    "jolly kind lively merry nimble odd proud quiet rapid witty"
).split()
COLOUR = "red amber green teal blue indigo violet white black grey".split()
NOUN = "table lamp river cloud piano garden rocket pencil window bridge candle harbor".split()
P = 1_000_003


class Row(NamedTuple):
    id: int
    label: str


class Model:
    def __init__(self, seed):
        self.state = seed
        self.next_id = 1

    def below(self, k):
        self.state = self.state * 48271 % 2147483647
        return self.state % k

    def new_row(self):
        a = self.below(20)
        c = self.below(10)
        n = self.below(12)
        row = Row(self.next_id, f"{ADJ[a]} {COLOUR[c]} {NOUN[n]}")
        self.next_id += 1
        return row


@dataclass
class Totals:
    inserted: int = 0
    removed: int = 0
    updated: int = 0
    moved: int = 0


def lis(seq):
    tails = []
    for v in seq:
        pos = bisect_left(tails, v)
        if pos == len(tails):
            tails.append(v)
        else:
            tails[pos] = v
    return len(tails)


def diff(old, new, totals):
    old_index = {row.id: i for i, row in enumerate(old)}
    new_ids = {row.id for row in new}
    totals.removed += sum(1 for row in old if row.id not in new_ids)
    kept = []
    for row in new:
        i = old_index.get(row.id)
        if i is None:
            totals.inserted += 1
        else:
            if old[i].label != row.label:
                totals.updated += 1
            kept.append(i)
    totals.moved += len(kept) - lis(kept)


def main():
    with open(sys.argv[1]) as f:
        seed, n, rounds = map(int, f.read().split())
    model = Model(seed)
    rows = []
    totals = Totals()
    for _ in range(rounds):
        for k in range(8):
            old = list(rows)
            match k:
                case 0:
                    rows = [model.new_row() for _ in range(n)]
                case 1:
                    for i in range(0, len(rows), 10):
                        rows[i] = rows[i]._replace(label=rows[i].label + " !!!")
                case 2:
                    if len(rows) >= 4:
                        rows[1], rows[-2] = rows[-2], rows[1]
                case 3:
                    if rows:
                        del rows[model.below(len(rows))]
                case 4:
                    rows.extend(model.new_row() for _ in range(n))
                case 5:
                    rows.sort(key=lambda row: row.label)
                case 6:
                    rows = [row for row in rows if row.id % 3 != 0]
                    for _ in range(10):
                        i = model.below(len(rows) + 1)
                        rows.insert(i, model.new_row())
                case 7:
                    if len(rows) > 2 * n:
                        rows = rows[len(rows) - n :]
            diff(old, rows, totals)
    h = 0
    for row in rows:
        h = (h * 31 + row.id % P) % P
        for b in row.label.encode():
            h = (h * 31 + b) % P
    print(totals.inserted, totals.removed, totals.updated, totals.moved, h)


if __name__ == "__main__":
    main()
