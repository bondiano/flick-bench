"""render-layout, idiomatic: node objects linked by references, each with its
own list of children, and a list of all nodes by id."""

import sys
from dataclasses import dataclass, field

P = 1_000_003


@dataclass
class Node:
    parent: "Node | None"
    row: bool
    w: int
    h: int
    pad: int
    gap: int
    children: list["Node"] = field(default_factory=list)
    width: int = 0
    height: int = 0
    x: int = 0
    y: int = 0

    def measure(self):
        """Sets the size from the children's current sizes."""
        if not self.children:
            self.width, self.height = self.w, self.h
            return
        gaps = self.gap * (len(self.children) - 1)
        edge = 2 * self.pad
        widths = [c.width for c in self.children]
        heights = [c.height for c in self.children]
        if self.row:
            self.width = edge + sum(widths) + gaps
            self.height = edge + max(heights)
        else:
            self.width = edge + max(widths)
            self.height = edge + sum(heights) + gaps

    def place_children(self):
        x, y = self.x + self.pad, self.y + self.pad
        for c in self.children:
            c.x, c.y = x, y
            if self.row:
                x += c.width + self.gap
            else:
                y += c.height + self.gap


class Rng:
    def __init__(self, seed):
        self.state = seed

    def below(self, k):
        self.state = self.state * 48271 % 2147483647
        return self.state % k


def main():
    with open(sys.argv[1]) as f:
        seed, n, edits = map(int, f.read().split())
    rng = Rng(seed)
    nodes = []
    for i in range(n):
        parent = nodes[rng.below(i)] if i > 0 else None
        row = rng.below(2) == 0
        w = 1 + rng.below(100)
        h = 1 + rng.below(30)
        pad = rng.below(5)
        gap = rng.below(4)
        node = Node(parent, row, w, h, pad, gap)
        nodes.append(node)
        if parent is not None:
            parent.children.append(node)
    # A parent's id is below its children's: decreasing ids is bottom-up.
    for node in reversed(nodes):
        node.measure()
    root = nodes[0]
    s = 0
    for _ in range(edits):
        v = nodes[rng.below(n)]
        if not v.children:
            v.w = 1 + rng.below(100)
            v.h = 1 + rng.below(30)
        else:
            v.gap = rng.below(4)
        u = v
        while u is not None:
            u.measure()
            u = u.parent
        s = (s + root.width * 31 + root.height) % P
    # Increasing ids is top-down.
    for node in nodes:
        node.place_children()
    d = 0
    for v in nodes:
        d = (d + v.x * 31 + v.y * 17 + v.width * 7 + v.height) % P
    print(s, d)


if __name__ == "__main__":
    main()
