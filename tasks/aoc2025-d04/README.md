# aoc2025-d04: paper roll removal

Modelled on [Advent of Code 2025, day 4](https://adventofcode.com/2025/day/4).
Inputs are generated (`flick-bench gen aoc2025-d04`); real puzzle inputs are
not part of this repository.

## Input

`N` lines of `N` characters (a square grid), each `@` (a roll) or `.` (an
empty cell). Every line ends with `\n`.

## Rolls

The neighbours of a cell are the up to eight cells that touch it, diagonals
included; cells outside the grid do not exist and hold no roll. A roll is
**accessible** when fewer than 4 of its neighbours hold rolls.

Removing a roll empties its cell, which may make some of its neighbours
accessible. Repeat: remove a roll that is accessible among the rolls still in
the grid, until none is. Neighbour counts only fall as rolls go, so a roll
that becomes accessible stays accessible, and the set of removed rolls is the
same whatever order the removals take.

## Answer

`<part1> <part2>`:

- **part1**: the number of accessible rolls in the input grid;
- **part2**: the number of rolls removed before no remaining roll is
  accessible.

## Algorithm class

Neighbour counts and a worklist. Count each roll's neighbouring rolls once.
Every accessible roll goes on the worklist (part 1 is how many). Popping a
roll removes it and lowers the count of each remaining neighbouring roll by
one; a roll goes on the worklist when its count drops below 4, so each roll
enters it at most once. Part 2 is the number of rolls popped. The worklist
may be a queue or a stack; the order does not change the answer. Rescanning
the whole grid until nothing changes is a different algorithm and is not
allowed.

- `idiomatic/`: a set (or map) of roll positions, a map from position to its
  count, a growable queue or stack.
- `fast/`: flat arrays indexed by `y * stride + x` with a border of empty
  cells (`stride = W + 2`; the newline column of the input, `stride = W + 1`,
  with reads outside the array giving an empty cell, is allowed instead), so
  neighbours need no bounds checks; a count array of the same size, or the
  count kept in the cell itself; one worklist, preallocated where the
  language has mutable arrays.
