# aoc2024-d12: garden regions

Modelled on [Advent of Code 2024, day 12](https://adventofcode.com/2024/day/12).
Inputs are generated (`flick-bench gen aoc2024-d12`); real puzzle inputs are
not part of this repository.

## Input

`N` lines of `N` uppercase letters `A`–`Z` (a square grid). Every line ends
with `\n`.

## Regions

Two cells are adjacent when they share an edge (up, down, left, right; never
diagonally). A region is a maximal set of cells with the same letter that are
connected through adjacent cells. Cells with the same letter that are not
connected belong to different regions, and a region may enclose others.

For a region:

- **area**: the number of its cells;
- **perimeter**: the number of cell edges between one of its cells and a cell
  outside it (another letter, or the outside of the grid);
- **sides**: the number of maximal straight runs of those edges, where a run
  is a sequence of perimeter edges on one line, all facing the same way and
  each touching the next. It equals the number of corners of the region's
  outline, holes included.

## Answer

`<part1> <part2>`:

- **part1**: the sum over all regions of `area * perimeter`;
- **part2**: the sum over all regions of `area * sides`.

Both fit in a signed 32-bit integer at every scale of this task.

## Algorithm class

Flood fill from every cell not yet in a region, with an explicit stack or
queue (no recursion). A cell adds `4 - (same-letter neighbours)` to the
perimeter. Sides are counted as corners, cell by cell: for each of the four
diagonal directions, the cell has an outer corner when both neighbours
towards it are outside the region, and an inner corner when both are inside
but the diagonal cell is not.

- `idiomatic/`: the grid as rows or a map of positions, a set (or map) of
  visited positions, a growable stack or queue per region.
- `fast/`: one flat array of cells indexed by `y * stride + x` (a border of
  sentinel cells, or the newline column of the input, is allowed so that
  neighbours need no bounds checks), a visited or region-id array of the
  same size or a visited mark in the cell itself, and one stack,
  preallocated where the language has mutable arrays. Counting sides by
  tracing outlines or by sorting edges changes the algorithm and is not
  allowed.
