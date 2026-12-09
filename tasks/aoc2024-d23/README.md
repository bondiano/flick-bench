# aoc2024-d23: LAN party

Modelled on [Advent of Code 2024, day 23](https://adventofcode.com/2024/day/23).
Inputs are generated (`flick-bench gen aoc2024-d23`); real puzzle inputs are
not part of this repository.

## Input

One undirected link between two computers per line, written `ab-cd`: two
names joined by `-`. Every name is two lowercase letters, every link appears
once (in either orientation) and every line ends with `\n`.

The generator (`lan`: `seed`, `nodes` up to 676, `degree`, `clique`) names
`nodes` computers, links a planted group of `clique` of them pairwise, then
adds random links until there are `nodes * degree / 2`. The planted group
makes the largest set of pairwise linked computers unique. A real puzzle
input has 520 computers of degree 13 and a largest such set of 13, which is
the `bench` scale.

## Answer

`<part1> <K> <H>`:

- **part1**: the number of sets of three computers that are pairwise linked
  and where at least one name starts with `t`.
- **K**: the size of the largest set of pairwise linked computers (a
  maximum clique).
- **H**: a checksum of that set's names. Sort them alphabetically and give
  each name the code `26 * (first letter - 'a') + (second letter - 'a')`;
  `H` is the sum over positions `i = 1 .. K` of `i * code`.

## Algorithm class

- part1: for every link `{a, b}` with `a < b`, intersect the neighbour sets
  of `a` and `b` and count each common neighbour `c > b` when `a`, `b` or `c`
  starts with `t`, so every triangle is counted once. Names compare
  alphabetically, which is the order of their codes.
- K and H: Bron–Kerbosch with pivoting enumerates every maximal clique,
  starting from `R = {}`, `P` = all computers, `X = {}`. At each call the
  pivot is a `u` in `P ∪ X` with the most neighbours in `P` (ties broken in
  any way); the call branches on each `v` in `P` minus the neighbours of `u`,
  recursing on `R + v`, `P ∩ N(v)`, `X ∩ N(v)` and then moving `v` from `P`
  to `X`. The largest clique reported (`P` and `X` both empty) is the
  answer. No pruning by size bounds, vertex ordering at the top level,
  greedy search or other shortcut: every maximal clique is visited.

Levels:

- `idiomatic/`: a map from each name (a string; a binary in Erlang) to the
  set of its neighbours' names, and `P` and `X` as sets of names: Rust, Go
  and Java hash sets, OCaml `Set`, Erlang `sets`, Python `set`, JavaScript
  `Set`, Lua tables keyed by name, Flick `OrderedMap`/`OrderedSet`. An
  intersection walks the smaller set, as the standard set operations do;
  Lua, whose tables do not know their size, walks the neighbour set.
- `fast/`: names as their codes `0 .. 675`, the neighbours of each code as
  a bit set over all 676 codes, an array of machine words: 64-bit in Rust,
  Go, Java and Lua, 32-bit in JavaScript and Flick (whose `Int` is 32-bit),
  62 bits of an OCaml `int`. `P` and `X` are bit sets of the same shape:
  an intersection is a word-wise `and`, the pivot count a population count,
  and members are visited by their lowest set bit. Python and Erlang keep
  each bit set in one native big integer, which is how fast code in those
  languages writes bit sets; Python counts the common neighbours of a link
  with a mask and `int.bit_count` instead of visiting them.
