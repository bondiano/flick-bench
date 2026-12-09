# aoc2025-d09: largest tile rectangle

Modelled on [Advent of Code 2025, day 9](https://adventofcode.com/2025/day/9).
Inputs are generated (`flick-bench gen aoc2025-d09`); real puzzle inputs are
not part of this repository.

## Input

`N` lines `x,y` (`N = 8 * steps + 4`), each the column and row of a red tile,
two non-negative decimal integers below 2^31. Every line ends with `\n`.
The red tiles are the corners of a simple rectilinear polygon, listed in
order around it: each tile shares a row or a column with the next one (and
the last with the first), and the path turns at every red tile, so no three
consecutive tiles are in one line. Its edges never touch except where
consecutive edges meet.

The tiles on the polygon's edges and inside it are green, apart from the red
corners. A tile is a lattice point; it is *in the polygon* when it is red or
green (inside or on the boundary).

## Answer

`<part1> <part2>`, both over the axis-aligned rectangles that have two red
tiles as opposite corners. The area of such a rectangle with corners
`(x1, y1)` and `(x2, y2)` is the number of tiles in it,
`(|x1 - x2| + 1) * (|y1 - y2| + 1)`, which needs 64 bits.

- **part1**: the largest area of such a rectangle.
- **part2**: the largest area of such a rectangle whose tiles are all in the
  polygon.

## Algorithm class

Part 1 tries every pair of red tiles. Part 2 compresses the coordinates: the
sorted distinct values `c` and `c + 1` of every red tile's column `c` split
the columns into ranges (every corner column is a range of its own), and the
same for the rows. Each compressed cell (a column range by a row range) is
entirely in the polygon or entirely out. A cell of row `y` is in the polygon
when it lies in the closure of an inside run of the horizontal line just
above `y` or of the line just below it, where the inside runs of a line lie
between the 1st and 2nd, 3rd and 4th, … vertical edges that cross it,
sorted by column (an edge from row `lo` to row `hi` crosses the line above
`y` when `lo <= y < hi`, the line below when `lo < y <= hi`). A 2D prefix
sum over the cells then tells in O(1) whether a pair's rectangle has all its
cells in the polygon; every pair is tested, without pruning by area. A flood
fill from outside, or testing pairs against the edges, changes the algorithm
and is not allowed.

- `idiomatic/`: the language's map from coordinate to compressed index, the
  crossing columns of each line collected and sorted, and the cell flags and
  prefix sums as lists of rows. Flick uses its sorted `OrderedMap` while a
  `HashMap` operation on its VM is linear in the map's size
  ([flick-lang#1835](https://github.com/bondiano/flick-lang/issues/1835)).
- `fast/`: sorted coordinate arrays searched by bisection, the vertical
  edges sorted by column once (so every line's crossings come in order),
  and flat arrays of flags and prefix sums. Flick has no mutable array: it
  builds each row of sums as an immutable `List Int` from one pass over the
  row's cells, each tested against the few crossing columns of the two
  lines, and joins the rows into one flat list. Setting a list of mutable
  cells run by run, as `aoc2024-d06` does, made it twice as slow on Go and
  JS, where such a list boxes every read.

## Scales

The real puzzle input has about 500 red tiles with coordinates below 100 000:
`bench` is that size (`steps = 62`, `radius = 48000`), and `bench2` has
`steps = 88`, about twice the pairs and twice the compressed cells. Rust
solves every scale in about a millisecond, mostly process start-up. `small`
(`steps = 31`) and `small2` (`steps = 44`, twice the work) keep the Flick VM
interpreter at a few seconds; `check` (`steps = 6`, `radius = 300`) is small
enough to verify against a brute force that tests every tile.
