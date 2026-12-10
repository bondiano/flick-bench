"""aoc2025-d05, fast: starts and ends in two int lists, each sorted in place;
a sweep writes the merged ranges over their fronts; ids are converted with
map(int, ...) over the split bytes and searched with bisect."""

import sys
from bisect import bisect_right


def main():
    with open(sys.argv[1], "rb") as f:
        head, tail = f.read().split(b"\n\n")
    numbers = list(map(int, head.replace(b"-", b"\n").split()))
    starts = numbers[0::2]
    ends = numbers[1::2]
    starts.sort()
    ends.sort()
    # The k-th smallest start never exceeds the k-th smallest end, so a
    # merged range ends at end k - 1 exactly when start k lies past it.
    m = 0
    for k in range(1, len(starts)):
        if starts[k] > ends[k - 1]:
            ends[m] = ends[k - 1]
            m += 1
            starts[m] = starts[k]
    ends[m] = ends[-1]
    m += 1
    del starts[m:], ends[m:]
    fresh = 0
    for id_ in map(int, tail.split()):
        i = bisect_right(starts, id_)
        if i and id_ <= ends[i - 1]:
            fresh += 1
    print(fresh, sum(ends) - sum(starts) + m)


if __name__ == "__main__":
    main()
