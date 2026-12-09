"""aoc2024-d12, fast: a flat bytes grid with a border of zero bytes (stride
W + 2), so neighbours need no bounds checks; a visited bytearray and one
list as the stack."""

import sys


def main():
    with open(sys.argv[1], "rb") as f:
        text = f.read()
    w = text.index(b"\n")
    h = len(text) // (w + 1)
    stride = w + 2
    border = bytes(stride)
    grid = border + b"".join(b"\0" + text[y * (w + 1) : y * (w + 1) + w] + b"\0" for y in range(h)) + border
    seen = bytearray(len(grid))
    stack = []
    price = discounted = 0
    for start in range(stride + 1, stride * (h + 1) - 1):
        c = grid[start]
        if c == 0 or seen[start]:
            continue
        seen[start] = 1
        stack.append(start)
        area = perimeter = corners = 0
        while stack:
            i = stack.pop()
            area += 1
            n = i - stride
            s = i + stride
            bn = grid[n] == c
            be = grid[i + 1] == c
            bs = grid[s] == c
            bw = grid[i - 1] == c
            perimeter += 4 - bn - be - bs - bw
            # A corner on each diagonal: outer when both sides towards it
            # leave the region, inner when both stay and the diagonal leaves.
            if bn == be and (not bn or grid[n + 1] != c):
                corners += 1
            if be == bs and (not be or grid[s + 1] != c):
                corners += 1
            if bs == bw and (not bs or grid[s - 1] != c):
                corners += 1
            if bw == bn and (not bw or grid[n - 1] != c):
                corners += 1
            if bn and not seen[n]:
                seen[n] = 1
                stack.append(n)
            if be and not seen[i + 1]:
                seen[i + 1] = 1
                stack.append(i + 1)
            if bs and not seen[s]:
                seen[s] = 1
                stack.append(s)
            if bw and not seen[i - 1]:
                seen[i - 1] = 1
                stack.append(i - 1)
        price += area * perimeter
        discounted += area * corners
    print(price, discounted)


if __name__ == "__main__":
    main()
