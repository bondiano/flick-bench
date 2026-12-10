# render-layout: incremental box-tree layout

The layout pass of a UI renderer, reduced to its core: a tree of boxes stacked
in rows and columns (a small subset of flexbox), a stream of edits that each
change one box, and after every edit a re-measure of the boxes whose size can
have changed. At the end every box gets its position.

## Input

One line: `seed nodes edits`.

## Tree

One [minstd](../../spec/prng.md) stream is seeded with `seed`; every draw
below comes from it, in exactly this order.

For `i = 0 .. nodes - 1`:

1. if `i > 0`: `parent[i] = below(i)` (node 0 is the root);
2. `axis[i] = below(2)`: 0 is a row, 1 is a column;
3. `w[i] = 1 + below(100)`;
4. `h[i] = 1 + below(30)`;
5. `pad[i] = below(5)`;
6. `gap[i] = below(4)`.

The children of a node are ordered by id. A node with children is a
container; its `w` and `h` are drawn but never used. A node without children
is a leaf.

## Layout

Size of a node:

- a leaf is `(w, h)`;
- a row with children `c1 .. ck` has width
  `2·pad + width(c1) + … + width(ck) + gap·(k − 1)` and height
  `2·pad + max height(c)`;
- a column is the same with the axes swapped: width `2·pad + max width(c)`,
  height `2·pad + height(c1) + … + height(ck) + gap·(k − 1)`.

Position of a node: the root is at `(0, 0)`. In a row at `(x, y)` the child
`c_m` is at `x + pad + width(c1) + … + width(c_{m−1}) + gap·(m − 1)`,
`y + pad`. A column swaps the axes: `x + pad`,
`y + pad + height(c1) + … + height(c_{m−1}) + gap·(m − 1)`.

## Edits

Lay out every size once, then `S = 0` and for `e = 0 .. edits − 1`:

1. `v = below(nodes)`;
2. if `v` is a leaf: `w[v] = 1 + below(100)`, then `h[v] = 1 + below(30)`;
   otherwise `gap[v] = below(4)`;
3. recompute the size of `v`, then of its parent, and so on up to the root,
   each from its children's current sizes;
4. `S = (S + width(root)·31 + height(root)) mod P` with `P = 1000003`.

## Answer

`<S> <D>`: after all edits compute every position, then `D = 0` and for each
node `D = (D + x·31 + y·17 + width·7 + height) mod P`.

All values fit signed 32 bits. A leaf adds at most 100 to a width and 30 to
a height, a container at most `2·4` to both, and every child after the first
at most a gap of 3, so with `n` nodes every width is at most `103·n` and every
height at most `33·n`. A box lies inside its parent's padding, so
`x + width ≤ 103·n` and `y + height ≤ 33·n`. One term of `D` is then at most
`31·(x + width) + 17·(y + height) ≤ 3754·n`, and one term of `S` at most
`3226·n`. At the largest scale (`n = 200000`) that is 750 800 000, so `D` or
`S` (below `P`) plus one term stays under 752 000 000 `< 2^31 − 1`.

## Algorithm class

One bottom-up size pass over the whole tree, then per edit a recomputation
along the path from `v` to the root that sums each ancestor's children again
(no delta updates, no caching of partial sums), then one top-down position
pass at the end.

Every parent has a smaller id than its children, so a pass in decreasing id
order is bottom-up and one in increasing id order is top-down. The tree is a
random recursive tree: its depth is `O(log n)` (about `ln n` on average, 29
at most at the largest scale), so recursion along the tree is safe. Loops
in id order are preferred where nodes are reachable by id.

- `idiomatic/`: node objects or records, each with its own list of children,
  reached by id through a list of all nodes. Flick and Erlang keep a
  persistent tree of node records instead: an edit rebuilds the path from
  the root to the edited node (copying each child list on it, which is
  linear in its length like the re-measure), and positions come from one
  recursive walk.
- `fast/`: flat arrays per field (structure of arrays) with the children in
  CSR form (`start[v] .. start[v + 1]` into one array of child ids).
