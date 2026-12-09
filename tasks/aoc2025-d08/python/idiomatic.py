"""aoc2025-d08, idiomatic: pairs as (distance, i, j) tuples sorted by the
library sort, then a union-find with path compression and union by size."""

import sys
from itertools import combinations
from math import prod


class Circuits:
    def __init__(self, n):
        self.parent = list(range(n))
        self.size = [1] * n
        self.count = n

    def find(self, i):
        root = i
        while self.parent[root] != root:
            root = self.parent[root]
        while self.parent[i] != root:
            self.parent[i], i = root, self.parent[i]
        return root

    def union(self, a, b):
        """Joins the circuits of a and b; whether they were different."""
        a, b = self.find(a), self.find(b)
        if a == b:
            return False
        if self.size[a] < self.size[b]:
            a, b = b, a
        self.parent[b] = a
        self.size[a] += self.size[b]
        self.count -= 1
        return True

    def top3(self):
        """The product of the sizes of the three largest circuits."""
        sizes = sorted((s for i, s in enumerate(self.size) if self.parent[i] == i), reverse=True)
        return prod(sizes[:3])


def main():
    with open(sys.argv[1]) as f:
        boxes = [tuple(map(int, line.split(","))) for line in f.read().split()]
    n = len(boxes)
    pairs = sorted(
        (sum((p - q) ** 2 for p, q in zip(a, b)), i, j)
        for (i, a), (j, b) in combinations(enumerate(boxes), 2)
    )
    circuits = Circuits(n)
    part1 = part2 = 0
    for k, (_, i, j) in enumerate(pairs):
        if k == n:
            part1 = circuits.top3()
        if circuits.union(i, j) and circuits.count == 1:
            part2 = boxes[i][0] * boxes[j][0]
            break
    print(part1, part2)


if __name__ == "__main__":
    main()
