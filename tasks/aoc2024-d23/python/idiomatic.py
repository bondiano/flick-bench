"""aoc2024-d23, idiomatic: a dict from each name to the set of its neighbours'
names; Bron-Kerbosch over sets of names."""

import sys
from collections import defaultdict


def bron_kerbosch(graph, r, p, x, best):
    """The larger of best and the largest maximal clique that extends r with
    members of p and none of x."""
    if not p:
        return r if not x and len(r) > len(best) else best
    pivot = max(p | x, key=lambda u: len(p & graph[u]))
    for v in p - graph[pivot]:
        best = bron_kerbosch(graph, r + [v], p & graph[v], x & graph[v], best)
        p.remove(v)
        x.add(v)
    return best


def code(name):
    return 26 * (ord(name[0]) - ord("a")) + ord(name[1]) - ord("a")


def main():
    graph = defaultdict(set)
    links = []
    with open(sys.argv[1]) as f:
        for line in f.read().split():
            a, b = line.split("-")
            graph[a].add(b)
            graph[b].add(a)
            links.append((min(a, b), max(a, b)))
    triangles = sum(
        1
        for a, b in links
        for c in graph[a] & graph[b]
        if c > b and "t" in (a[0], b[0], c[0])
    )
    best = sorted(bron_kerbosch(graph, [], set(graph), set(), []))
    checksum = sum(i * code(name) for i, name in enumerate(best, 1))
    print(triangles, len(best), checksum)


if __name__ == "__main__":
    main()
