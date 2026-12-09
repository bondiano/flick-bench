# aoc2025-d08: junction box circuits

Modelled on [Advent of Code 2025, day 8](https://adventofcode.com/2025/day/8).
Inputs are generated (`flick-bench gen aoc2025-d08`); real puzzle inputs are
not part of this repository.

## Input

`N` lines `x,y,z`, the positions of `N` junction boxes: three non-negative
decimal integers below `100000`, separated by commas. No two lines are equal.
Every line ends with `\n`. Box `i` is the one on line `i` (counting from 0).

## Pairs

Every pair of boxes `i < j` has the squared straight-line distance
`(xi - xj)² + (yi - yj)² + (zi - zj)²`. It can reach `3 · 99999²`, about
`3 · 10^10`, so it needs 64-bit arithmetic. The `N (N - 1) / 2` pairs are
ordered by that distance, and pairs at the same distance by `i`, then by `j`.

## Circuits

At first every box is a circuit of its own. Connecting a pair joins the
circuits of its two boxes into one; if both boxes are already in the same
circuit, nothing changes. Pairs are connected in the order above.

## Answer

`<part1> <part2>`:

- **part1**: after connecting the first `K = N` pairs (a pair whose boxes
  were already in one circuit still counts as one of the `K`), the product of
  the sizes of the three largest circuits. It fits 32 bits.
- **part2**: keep connecting pairs in order until all boxes are in one
  circuit. The answer is the product of the `x` coordinates of the two boxes
  of the pair that joined the last two circuits; it can reach `99999²`, so it
  needs 64 bits.

The generated inputs leave at least three circuits after the first `K` pairs,
so the last join always comes after them.

## Algorithm class

All `N (N - 1) / 2` pairs are built and sorted with the language's library
sort; then one pass connects them in order with a union-find (path
compression and union by size), counting the circuits. Part 1 reads the
circuit sizes after `K` pairs; the pass stops at the join that leaves one
circuit. Spatial indexes, partial sorts, selection of the smallest pairs or a
minimum spanning tree algorithm that avoids sorting all pairs change the
algorithm and are not allowed.

- `idiomatic/`: points and pairs as the language's tuples or records, sorted
  with the library sort by (distance, `i`, `j`); the union-find in arrays or
  maps as is natural. Flick keeps its union-find in two sorted `OrderedMap`s,
  as a `HashMap` operation on its VM is linear in the map's size
  ([flick-lang#1835](https://github.com/bondiano/flick-lang/issues/1835)).
- `fast/`: each pair packed into one 64-bit integer key (the distance shifted
  left by 22 bits, then `i` and `j` in 11 bits each, so `N <= 2048`) in a flat
  array sorted in place; flat parent and size arrays. Flick has no mutable
  array to sort in place, so it sorts a list of `Int64` keys with `List.sort`
  and keeps parents and sizes in lists of mutable cells. Its pass is a `for`
  over the sorted keys that idles after the last join, because on Go a
  `List.get` on that `List Int64` does not compile
  ([flick-lang#1843](https://github.com/bondiano/flick-lang/issues/1843)).

On JS, Flick's `Int64` is a `BigInt`, so both Flick levels pay for it there.

## Scales

`bench` is the size of the real puzzle: 1000 boxes, about 500 000 pairs.
`bench2` has 1414 boxes, about twice the pairs.

`small` (150 boxes, 11 175 pairs) and `small2` (210 boxes, about twice the
pairs) are far below the usual size: the Flick VM has no native sort
([flick-lang#1837](https://github.com/bondiano/flick-lang/issues/1837)), and
its fallback merge sort takes about 22 s for the 31 125 pairs of 250 boxes
in the interpreter. With native regions (`vm-native`) the sort of `Int64`
keys is quadratic: its comparisons bail out of regions
([flick-lang#1842](https://github.com/bondiano/flick-lang/issues/1842)) whose
entries take whole lists
([flick-lang#1836](https://github.com/bondiano/flick-lang/issues/1836)), so
that variant does not finish `small` in time.
