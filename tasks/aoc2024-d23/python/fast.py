"""aoc2024-d23, fast: names as codes 26*a + b (0..676), the neighbours of each
code as one int used as a bit set; Bron-Kerbosch over int bit sets."""

import sys

# Names starting with t have codes 494 .. 519.
T_MASK = ((1 << 26) - 1) << 494


def members(s):
    """The codes in bit set s, lowest first."""
    while s:
        low = s & -s
        yield low.bit_length() - 1
        s ^= low


def bron_kerbosch(adj, r, p, x, best):
    """The larger of best and the largest maximal clique that extends r with
    members of p and none of x."""
    if not p:
        return r if not x and len(r) > len(best) else best
    pivot = max(members(p | x), key=lambda u: (p & adj[u]).bit_count())
    for v in members(p & ~adj[pivot]):
        best = bron_kerbosch(adj, r + [v], p & adj[v], x & adj[v], best)
        p &= ~(1 << v)
        x |= 1 << v
    return best


def main():
    data = open(sys.argv[1], "rb").read()
    adj = [0] * 676
    links = []
    everyone = 0
    for i in range(0, len(data) - 4, 6):
        a = 26 * (data[i] - 97) + data[i + 1] - 97
        b = 26 * (data[i + 3] - 97) + data[i + 4] - 97
        adj[a] |= 1 << b
        adj[b] |= 1 << a
        everyone |= 1 << a | 1 << b
        links.append((a, b) if a < b else (b, a))
    triangles = 0
    for a, b in links:
        above = adj[a] & adj[b] & ~((2 << b) - 1)
        if not (T_MASK >> a & 1 or T_MASK >> b & 1):
            above &= T_MASK
        triangles += above.bit_count()
    best = sorted(bron_kerbosch(adj, [], everyone, 0, []))
    checksum = sum(i * c for i, c in enumerate(best, 1))
    print(triangles, len(best), checksum)


if __name__ == "__main__":
    main()
