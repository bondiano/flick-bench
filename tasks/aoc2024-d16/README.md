# aoc2024-d16: weighted maze

Modelled on [Advent of Code 2024, day 16](https://adventofcode.com/2024/day/16).
Inputs are generated (`flick-bench gen aoc2024-d16`); real puzzle inputs are
not part of this repository.

## Input

`N` lines of `N` characters (`N` odd), each `#` (wall), `.` (floor), `S` (the
start) or `E` (the end). There is exactly one `S`, in the bottom-left inner
corner, and one `E`, in the top-right inner corner; the whole border is wall.
Every line ends with `\n`. The maze has loops, so `E` can often be reached in
several ways at the same lowest cost.

## Moves

A state is a cell and a facing. Facings in turn order: east `(1, 0)`, south
`(0, 1)`, west `(-1, 0)`, north `(0, -1)`. The walker starts on `S` facing
east. From a state it can:

- step one cell forward, if that cell is not `#`: cost 1;
- turn 90 degrees left or right without moving: cost 1000.

The generator guarantees that `E` is reachable.

## Answer

`<part1> <part2>`:

- **part1**: the lowest total cost of a sequence of moves from the start
  state to any state on `E` (the final facing does not matter).
- **part2**: the number of distinct cells, `S` and `E` included, that lie on
  at least one sequence of moves of cost `part1`.

Both answers and all costs fit in a signed 32-bit integer.

## Algorithm class

Dijkstra over the `4·W·H` states (cell, facing) with a binary heap and lazy
deletion: a state may be pushed again when its cost improves, and an entry
whose cost is above the state's current best is skipped when popped. No
decrease-key, A*, bucket or radix queue, dead-end filling or contraction of
corridors to junctions. Each search runs until its heap is empty.

- part1: the forward search from (`S`, east) gives `f(state)`; the answer is
  the least `f` over the four states on `E`.
- part2: a second search over reversed moves (a step goes one cell
  backward, turns are unchanged), seeded with all four states on `E` at cost
  0, gives `b(state)`, the cheapest cost from a state to any state on `E`. A
  cell counts when `f + b == part1` for at least one of its facings.
  Predecessor lists and a backtracking walk are not used.

Levels:

- `idiomatic/`: the language's priority queue (Rust `BinaryHeap`, Go
  `container/heap`, Java `PriorityQueue`, Python `heapq`, Flick
  `PriorityQueue`). Where the standard library has none, an ordered set of
  (cost, state) pairs (OCaml `Set`, Erlang `gb_sets`) or a short hand-written
  binary heap (JavaScript, Lua). Costs live in a hash or ordered map keyed by
  states (tuples, records, strings, or one Int `cell * 4 + facing` in Flick);
  the grid is a list of rows, a map of cells or (Flick) a list of wall flags.
- `fast/`: the grid as a flat byte array, costs in flat arrays of `4·W·H`
  entries indexed by `cell * 4 + facing`, and a hand-written binary heap over
  a flat array of packed integer keys `cost * K + state`, with `K` the least
  power of two `>= 4·W·H`. These keys need more than 32 bits (JavaScript
  keeps them as exact doubles). Flick, whose `Int` is 32-bit, keeps cost and
  state in two parallel arrays of the heap instead. Python uses `heapq` on a
  list of packed keys: it is the same binary heap, and one written in Python
  would be slower than the standard one in C.
