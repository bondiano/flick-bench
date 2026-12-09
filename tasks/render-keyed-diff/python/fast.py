"""render-keyed-diff, fast: rows are dense ids; labels, versions and old positions
live in lists indexed by id with generation stamps, buffers are reused, and an
update bumps a version instead of comparing strings."""

import sys
from bisect import bisect_left

ADJ = (
    "quick silent brave tiny bright calm eager fancy gentle happy "
    "jolly kind lively merry nimble odd proud quiet rapid witty"
).split()
COLOUR = "red amber green teal blue indigo violet white black grey".split()
NOUN = "table lamp river cloud piano garden rocket pencil window bridge candle harbor".split()
P = 1_000_003


def main():
    with open(sys.argv[1]) as f:
        seed, n, rounds = map(int, f.read().split())
    state = seed
    # Ids start at 1: slot 0 is a placeholder.
    labels = [""]
    version = [0]
    # old_stamp[id] == generation marks id as present before the operation, new_stamp after it.
    old_stamp, new_stamp, old_pos, old_version = [], [], [], []
    generation = 0
    lst, old, tails = [], [], []
    inserted = removed = updated = moved = 0

    def below(k):
        nonlocal state
        state = state * 48271 % 2147483647
        return state % k

    def new_row():
        a = below(20)
        c = below(10)
        m = below(12)
        labels.append(f"{ADJ[a]} {COLOUR[c]} {NOUN[m]}")
        version.append(0)
        return len(labels) - 1

    for _ in range(rounds):
        for k in range(8):
            old[:] = lst
            generation += 1
            g = generation
            # One operation creates at most n + 10 rows.
            size = len(labels) + n + 10
            if len(old_stamp) < size:
                grow = [0] * (max(size, 2 * len(old_stamp)) - len(old_stamp))
                for arr in (old_stamp, new_stamp, old_pos, old_version):
                    arr.extend(grow)
            for i, rid in enumerate(old):
                old_stamp[rid] = g
                old_pos[rid] = i
                old_version[rid] = version[rid]

            if k == 0:
                lst[:] = [new_row() for _ in range(n)]
            elif k == 1:
                for i in range(0, len(lst), 10):
                    rid = lst[i]
                    labels[rid] += " !!!"
                    version[rid] += 1
            elif k == 2:
                if len(lst) >= 4:
                    lst[1], lst[-2] = lst[-2], lst[1]
            elif k == 3:
                if lst:
                    del lst[below(len(lst))]
            elif k == 4:
                lst.extend([new_row() for _ in range(n)])
            elif k == 5:
                lst.sort(key=labels.__getitem__)
            elif k == 6:
                lst[:] = [rid for rid in lst if rid % 3]
                for _ in range(10):
                    i = below(len(lst) + 1)
                    lst.insert(i, new_row())
            elif len(lst) > 2 * n:
                del lst[: len(lst) - n]

            for rid in lst:
                new_stamp[rid] = g
            for rid in old:
                if new_stamp[rid] != g:
                    removed += 1
            tails.clear()
            kept = 0
            for rid in lst:
                if old_stamp[rid] != g:
                    inserted += 1
                    continue
                if old_version[rid] != version[rid]:
                    updated += 1
                kept += 1
                v = old_pos[rid]
                pos = bisect_left(tails, v)
                if pos == len(tails):
                    tails.append(v)
                else:
                    tails[pos] = v
            moved += kept - len(tails)

    h = 0
    for rid in lst:
        h = (h * 31 + rid % P) % P
        for b in labels[rid].encode():
            h = (h * 31 + b) % P
    print(inserted, removed, updated, moved, h)


if __name__ == "__main__":
    main()
