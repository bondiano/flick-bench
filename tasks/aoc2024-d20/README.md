# aoc2024-d20: race track shortcuts

Modelled on [Advent of Code 2024, day 20](https://adventofcode.com/2024/day/20).
Inputs are generated (`flick-bench gen aoc2024-d20`); real puzzle inputs are
not part of this repository.

## Input

`N` lines of `N` characters (`N` odd), each `#` (wall), `.` (track), `S` (the
start) or `E` (the end). There is exactly one `S`, in the bottom-left inner
corner, and one `E`, in the top-right inner corner; the whole border is wall.
Every line ends with `\n`. The cells that are not `#` form one path from `S`
to `E` without branches: `S` and `E` have one track neighbour (up, down, left
or right) each, every other track cell has two.

## Racing

A racer moves one cell per step, up, down, left or right, along the track.
Let `dist(c)` be the number of steps from `S` to track cell `c` along the
track (`dist(S) = 0`).

A shortcut leaves the track once: from a track cell `a` the racer goes
straight through anything, walls included, to a track cell `b` at Manhattan
distance `d = |ax - bx| + |ay - by|` from `a`, with `d <= R`, and that takes
`d` steps. A shortcut is identified by the pair `(a, b)`; its saving is
`dist(b) - dist(a) - d`.

## Answer

`<part1> <part2>`:

- **part1**: the number of shortcuts with `R = 2` that save at least 100
  steps.
- **part2**: the same with `R = 20`.

Both answers fit in a signed 32-bit integer.

## Algorithm class

One walk along the track from `S` to `E` gives `dist` of every track cell.
Then, for each part, every track cell `a` scans every cell within Manhattan
distance `R` of it (the diamond of `2R² + 2R + 1` cells) and counts the track
cells `b` with enough saving. No comparison of all pairs of path positions, no
prefix sums or other tricks over the path order, no symmetry halving of the
diamond.

- `idiomatic/`: a hash or ordered map from position (a pair, a record, or one
  Int `y * N + x`) to `dist`; the diamond is walked with two nested loops
  over `dy` and `dx`, each cell looked up in the map.
- `fast/`: `dist` in a flat array indexed `y * W + x` with `-1` for walls,
  where the grid is surrounded by a margin of 20 wall cells (`W = N + 40`),
  so no cell of a diamond is out of bounds; the diamond is a precomputed list
  of index offsets `dy * W + dx` with their distances `|dx| + |dy|`.
