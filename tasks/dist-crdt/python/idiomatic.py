"""dist-crdt, idiomatic: a replica is a counter list and two dicts from element
to a set of tags; a merge unions them."""

import sys
from collections import defaultdict
from dataclasses import dataclass, field

P = 1_000_003


@dataclass
class Replica:
    counter: list
    adds: defaultdict = field(default_factory=lambda: defaultdict(set))
    removed: defaultdict = field(default_factory=lambda: defaultdict(set))
    seq: int = 0

    def merge(self, other):
        self.counter = [max(a, b) for a, b in zip(self.counter, other.counter)]
        for e, tags in other.adds.items():
            self.adds[e] |= tags
        for e, tags in other.removed.items():
            self.removed[e] |= tags


def main():
    with open(sys.argv[1]) as f:
        seed, n, ops, elements = map(int, f.read().split())
    state = seed

    def below(k):
        nonlocal state
        state = state * 48271 % 2147483647
        return state % k

    replicas = [Replica([0] * n) for _ in range(n)]
    for _ in range(ops):
        r = below(n)
        rep = replicas[r]
        k = below(10)
        if k <= 3:
            rep.counter[r] += 1 + below(5)
        elif k <= 6:
            e = below(elements)
            rep.seq += 1
            rep.adds[e].add(r << 20 | rep.seq)
        elif k <= 8:
            e = below(elements)
            if e in rep.adds:
                rep.removed[e] |= rep.adds[e]
        else:
            q = below(n)
            if q != r:
                rep.merge(replicas[q])
    first = replicas[0]
    for q in replicas[1:]:
        first.merge(q)
    c = d = 0
    for e in range(elements):
        live = len(first.adds.get(e, set()) - first.removed.get(e, set()))
        if live:
            c += 1
            d = (d + (e + 1) * live) % P
    print(sum(first.counter) % P, c, d)


main()
