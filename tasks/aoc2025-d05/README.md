# aoc2025-d05: fresh ingredient ranges

Modelled on [Advent of Code 2025, day 5](https://adventofcode.com/2025/day/5).
Inputs are generated (`flick-bench gen aoc2025-d05`); real puzzle inputs are
not part of this repository.

## Input

`R` lines `a-b`, each the inclusive range of ids `a ..= b` with
`1 <= a <= b < 2^47`, in no particular order; many of them overlap. Then one
empty line, then `N` lines holding one id each, in `1 .. 2^47 - 1`. Every
line ends with `\n`.

## Answer

`<part1> <part2>`:

- **part1**: how many of the `N` listed ids lie in at least one range. An id
  listed twice counts twice.
- **part2**: how many distinct integers lie in at least one range, that is
  the size of the union of the ranges.

Ids, range ends and part 2 exceed 32 bits, so this task uses 64-bit integers
for them. Every value stays below `2^47`, under `2^53`, so JavaScript numbers
hold them exactly. Flick, whose `Int` is 32-bit, uses `Int64` for them.

## Algorithm class

Sort the ranges by start, then merge them in one pass into disjoint ranges
in increasing order: a range that starts at or before the end of the last
merged one extends it, any other range starts a new one. Part 2 is the sum of
the merged lengths. Part 1 finds, for each id, the last merged range starting
at or before it by binary search and checks that the id does not lie past its
end. A linear scan of the ranges per id, or a per-id check of the unmerged
ranges, changes the algorithm and is not allowed.

- `idiomatic/`: ranges as pairs or records parsed by splitting the lines;
  the library sort (by start, or by the pair); the merged ranges in a growable
  list; the library's binary search where it has one (Rust `partition_point`,
  Go `sort.Search`, Python `bisect`), otherwise a plain loop.
- `fast/`: the bytes are parsed directly; starts and ends go into two flat
  integer arrays, each sorted in place with the library's sort for primitive
  numbers. Sorting them separately is allowed: the `k`-th smallest start
  never exceeds the `k`-th smallest end, so a merged range ends at end `k`
  exactly when start `k + 1` lies past it, which gives the same merged ranges
  as sorting the pairs. The merged ranges overwrite the front of the two
  arrays, and each id is parsed and searched without allocation. Flick, which
  has no mutable array, sorts two `List Int64` with the library sort and
  keeps the merged starts and ends in two lists.

## Scales

A real input has about 190 ranges and 1000 ids, which takes microseconds.
The generator places the ranges around `R / 4` cluster centres spread over
`2^47`. With 200 to 400 ranges they merge into 60 to 70 ranges covering half
to two thirds of that span, like a real input; with more ranges the clusters
fill the whole span and the merged list collapses (to 4 ranges at 2000), so
the scales keep `R` in that band and grow `N` instead. `bench` has 200
ranges, as real inputs do, and 50 times their ids, so its time is measurable;
`bench2` doubles both.
