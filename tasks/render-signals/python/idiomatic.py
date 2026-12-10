"""render-signals, idiomatic: Derived named tuples with dependency lists, a
list of dependent lists, a dict of each batch's writes, a set of queued ids
and heapq as the priority queue."""

import heapq
import sys
from typing import NamedTuple

P = 1000003


class Derived(NamedTuple):
    deps: list[int]
    op: int

    def eval(self, values: list[int]) -> int:
        vals = [values[d] for d in self.deps]
        if self.op == 0:
            return sum(vals) % 1000
        if self.op == 1:
            return max(vals)
        return (3 * vals[0] + vals[-1]) % 1000


def main() -> None:
    with open(sys.argv[1]) as f:
        seed, n, batches, batch = map(int, f.read().split())
    state = seed

    def below(k: int) -> int:
        nonlocal state
        state = state * 48271 % 2147483647
        return state % k

    sources = n // 8
    values = [below(1000) for _ in range(sources)]
    derived: list[Derived] = []
    for i in range(sources, n):
        k = 1 + below(3)
        deps = [below(i) for _ in range(k)]
        derived.append(Derived(deps, below(3)))
    dependents: list[list[int]] = [[] for _ in range(n)]
    for j, d in enumerate(derived):
        values.append(d.eval(values))
        for dep in d.deps:
            dependents[dep].append(sources + j)

    recomputed = h = 0
    for _ in range(batches):
        writes: dict[int, int] = {}
        for _ in range(batch):
            s = below(sources)
            writes[s] = below(1000)
        queue: list[int] = []
        queued: set[int] = set()

        def changed(i: int) -> None:
            nonlocal h
            h = (h + (i + 1) * (values[i] + 1)) % P
            for d in dependents[i]:
                if d not in queued:
                    queued.add(d)
                    heapq.heappush(queue, d)

        for s, v in writes.items():
            if values[s] != v:
                values[s] = v
                changed(s)
        while queue:
            i = heapq.heappop(queue)
            recomputed += 1
            v = derived[i - sources].eval(values)
            if v != values[i]:
                values[i] = v
                changed(i)
    f = 0
    for i, v in enumerate(values):
        f = (f + (i + 1) * v) % P
    print(recomputed, h, f)


if __name__ == "__main__":
    main()
