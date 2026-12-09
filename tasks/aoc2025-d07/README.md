# aoc2025-d07: beam splitters

Modelled on [Advent of Code 2025, day 7](https://adventofcode.com/2025/day/7).
Inputs are generated (`flick-bench gen aoc2025-d07`); real puzzle inputs are
not part of this repository.

## Input

`H` lines of `W` characters (`W` odd, `W >= H`), each `.` (empty), `^` (a
splitter) or `S` (the start). Every line ends with `\n`. `S` is the middle
cell of the top row. Splitters sit only on even rows (counting from 0) below
it, in a cone that widens by one cell every second row; two splitters are
never side by side, and none touches the left or right edge.

## Beams

One beam starts at `S` and moves straight down, one row at a time. When a
beam moves into a splitter's cell, it stops there and two new beams continue
down from the cells directly left and right of that splitter (on the
splitter's row). Beams that end up in the same cell merge into one. A beam
that moves past the bottom row leaves the grid.

## Answer

`<part1> <part2>`:

- **part1**: the number of splitters that at least one beam moves into
  (each splitter counts once).
- **part2**: the number of distinct paths from `S` out of the bottom of the
  grid, where a path goes down and, at every splitter it reaches, turns
  either left or right. The count grows exponentially, so it is reduced
  modulo `P = 1000003` after every addition.

## Algorithm class

One sweep from the top row to the bottom row. For each row it keeps the
columns that hold a beam and, per beam column, the number of paths that
reach it (mod `P`); the next row's beams and counts are built from the
current row's. Enumerating paths, or a recursion over (row, column) with a
memo, changes the algorithm and is not allowed.

- `idiomatic/`: the language's hash map from beam column to path count (its
  keys are the beam set), a new map per row. Flick uses its sorted
  `OrderedMap` while a `HashMap` operation on its VM is linear in the map's
  size ([flick-lang#1835](https://github.com/bondiano/flick-lang/issues/1835)).
  Both Flick levels map the input's bytes (`Bytes.from_string`) once to a
  list of splitter flags instead of using `String.lines` or
  `String.char_code_at`, because on its VM every string index copies the
  whole string ([flick-lang#1851](https://github.com/bondiano/flick-lang/issues/1851)),
  and they map it once because on Go a `List.get` on the list that
  `Bytes.from_string` returns converts the whole list on every call
  ([flick-lang#1852](https://github.com/bondiano/flick-lang/issues/1852)).
- `fast/`: two flat integer arrays of length `W` (this row's counts and the
  next row's), swapped after each row and cleared while they are read. A
  count is kept in `1..=P` (`P` standing for 0) so that `0` marks a column
  without a beam; every column of a row is scanned.

## Scales

The real puzzle input is 141 × 142 cells and is solved in microseconds, so
`bench` uses 1001 × 1000 cells (about 50 times as many, and about 7 times as
many rows of splitters, each up to 7 times as wide) to be measurable;
`bench2` has about twice the cells of `bench`.
