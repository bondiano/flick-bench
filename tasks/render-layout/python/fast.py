"""render-layout, fast: structure of flat lists with the children in CSR form
(start, kids), ordered by id. Hot loops are inlined with locals, and child
sizes are summed with map over the bound list getters."""

import sys

P = 1_000_003


def main():
    with open(sys.argv[1]) as f:
        state, n, edits = map(int, f.read().split())

    parent = [-1] * n
    column = [False] * n
    pad = [0] * n
    gap = [0] * n
    w = [0] * n
    h = [0] * n
    for i in range(n):
        if i:
            state = state * 48271 % 2147483647
            parent[i] = state % i
        state = state * 48271 % 2147483647
        column[i] = state % 2 == 1
        state = state * 48271 % 2147483647
        w[i] = 1 + state % 100
        state = state * 48271 % 2147483647
        h[i] = 1 + state % 30
        state = state * 48271 % 2147483647
        pad[i] = state % 5
        state = state * 48271 % 2147483647
        gap[i] = state % 4
    # CSR: count, prefix-sum, then fill in id order so children stay sorted.
    start = [0] * (n + 1)
    for i in range(1, n):
        start[parent[i] + 1] += 1
    for v in range(n):
        start[v + 1] += start[v]
    fill = start[:n]
    kids = [0] * max(n - 1, 0)
    for i in range(1, n):
        q = parent[i]
        kids[fill[q]] = i
        fill[q] += 1
    width = w[:]
    height = h[:]
    wget = width.__getitem__
    hget = height.__getitem__

    def measure(v):
        """Sets the size of v from its children's current sizes."""
        s, e = start[v], start[v + 1]
        if s == e:
            width[v] = w[v]
            height[v] = h[v]
            return
        ks = kids[s:e]
        p2 = 2 * pad[v]
        gaps = gap[v] * (e - s - 1)
        if column[v]:
            width[v] = p2 + max(map(wget, ks))
            height[v] = p2 + sum(map(hget, ks)) + gaps
        else:
            width[v] = p2 + sum(map(wget, ks)) + gaps
            height[v] = p2 + max(map(hget, ks))

    # Parents have smaller ids than their children: decreasing ids is bottom-up.
    for v in range(n - 1, -1, -1):
        measure(v)
    s = 0
    for _ in range(edits):
        state = state * 48271 % 2147483647
        v = state % n
        if start[v] == start[v + 1]:
            state = state * 48271 % 2147483647
            w[v] = 1 + state % 100
            state = state * 48271 % 2147483647
            h[v] = 1 + state % 30
        else:
            state = state * 48271 % 2147483647
            gap[v] = state % 4
        measure(v)
        v = parent[v]
        # The ancestors are containers: measure inlined.
        while v >= 0:
            a, b = start[v], start[v + 1]
            ks = kids[a:b]
            p2 = 2 * pad[v]
            if column[v]:
                width[v] = p2 + max(map(wget, ks))
                height[v] = p2 + sum(map(hget, ks)) + gap[v] * (b - a - 1)
            else:
                width[v] = p2 + sum(map(wget, ks)) + gap[v] * (b - a - 1)
                height[v] = p2 + max(map(hget, ks))
            v = parent[v]
        s = (s + width[0] * 31 + height[0]) % P
    # Increasing ids is top-down.
    xs = [0] * n
    ys = [0] * n
    for v in range(n):
        x = xs[v] + pad[v]
        y = ys[v] + pad[v]
        g = gap[v]
        if column[v]:
            for c in kids[start[v] : start[v + 1]]:
                xs[c] = x
                ys[c] = y
                y += height[c] + g
        else:
            for c in kids[start[v] : start[v + 1]]:
                xs[c] = x
                ys[c] = y
                x += width[c] + g
    d = 0
    for v in range(n):
        d = (d + xs[v] * 31 + ys[v] * 17 + width[v] * 7 + height[v]) % P
    print(s, d)


if __name__ == "__main__":
    main()
