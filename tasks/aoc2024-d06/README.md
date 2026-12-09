# aoc2024-d06: guard walk

Modelled on [Advent of Code 2024, day 6](https://adventofcode.com/2024/day/6).
Inputs are generated (`flick-bench gen aoc2024-d06`); real puzzle inputs are
not part of this repository.

## Input

`H` lines of `W` characters, each `.` (free), `#` (obstacle) or `^` (the
start, exactly one). Every line ends with `\n`.

## Walk

The walker starts on `^` facing up. Directions in turn order: up `(0, -1)`,
right `(1, 0)`, down `(0, 1)`, left `(-1, 0)`. Each step:

1. Let `next` be the cell in front.
2. If `next` is outside the grid, the walk ends.
3. If `next` is `#`, turn right and do not move.
4. Otherwise move to `next`.

The generator guarantees that this walk leaves the grid.

## Answer

`<part1> <part2>`:

- **part1**: the number of distinct cells the walker stands on, including the
  start.
- **part2**: the number of cells that, turned from `.` into `#` (never the
  start), make the walk never leave the grid: it reaches the same cell facing
  the same direction twice.

## Algorithm class

Simulation. Part 2 tries only the cells on the part-1 path (no other cell can
change the walk) and, for each, simulates the walk **from the start** with the
extra obstacle, detecting a loop with the set of visited (cell, direction)
states.

- `idiomatic/`: sets or maps of positions and states.
- `fast/`: flat arrays or bit sets indexed by `y * W + x` (and direction),
  generation stamps instead of clearing. Precomputed jump tables or resuming
  from the middle of the path change the algorithm and are not allowed.
