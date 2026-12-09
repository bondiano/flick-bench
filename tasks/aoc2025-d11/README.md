# aoc2025-d11: device paths

Modelled on [Advent of Code 2025, day 11](https://adventofcode.com/2025/day/11).
Inputs are generated (`flick-bench gen aoc2025-d11`); real puzzle inputs are
not part of this repository.

## Input

One line per device that has outputs, written `name: a b c`: the device's
name, a colon, then the names of the devices its outputs feed, separated by
single spaces. Every name is three lowercase letters. Lines come in no
particular order and every line ends with `\n`.

Data flows only along outputs, and the graph they form has no cycle. The
device `out` has no line of its own; it only appears as an output. The
devices `svr`, `you`, `fft` and `dac` always have a line.

The generator (`dag`: `seed`, `layers`, `width`, `degree`) builds a layered
graph: `svr` alone in the first layer, `width` devices in each further
layer, every device linked to `degree` distinct devices of the next two
layers (at least one in the very next), and every device of the last layer
linked to `out` only. `you`, `fft` and `dac` sit in layers `layers / 4`,
`layers / 3` and `2 * layers / 3`. A real puzzle input has about 580
devices; the `bench` scale has 553.

## Answer

`<part1> <part2>`, each modulo `P = 1000003`:

- **part1**: the number of distinct paths from `you` to `out` along
  outputs.
- **part2**: the number of distinct paths from `svr` to `out` that visit
  both `dac` and `fft`, in either order.

Counts are reduced modulo `P` every time they are added, so they stay within
32 bits.

## Algorithm class

Dynamic programming over one topological order of all devices (including
`out`), computed once with Kahn's algorithm: count the incoming links of
every device, start from the devices with none, and release a device when
its last incoming link has been taken (a FIFO queue or a stack). Both parts
then walk that order once, pushing each device's counts along its outputs:

- part1: one count per device, 1 at `you`.
- part2: four counts per device, by which of `dac` and `fft` the path has
  visited (neither, only `dac`, only `fft`, both), 1 at `svr` in the first;
  arriving at `dac` or `fft` moves a count to the matching state. The
  answer is the "both" count of `out`.

No recursive search over the graph (such as a memoized depth-first
search), and part 2 is not split into products of segment counts. Loops
written as tail calls are fine.

Levels:

- `idiomatic/`: names as strings (binaries in Erlang); a hash map (Flick
  `OrderedMap`, OCaml `Hashtbl`, Erlang `maps`) from each name to the list
  of its outputs, another for incoming counts, and maps from names to path
  counts. Flick uses `OrderedMap` because a `HashMap` operation on its VM is
  linear in the map's size
  ([flick-lang#1835](https://github.com/bondiano/flick-lang/issues/1835)).
  Flick and Erlang keep Kahn's ready devices on a list used as a stack.
- `fast/`: each name packed into an integer `676 * a + 26 * b + c` of its
  letters (`0 .. 17575`), the outputs in compressed sparse rows (an offsets
  array over all codes and one flat array of targets), incoming counts, the
  queue and the path counts in flat arrays indexed by code (part 2: four
  slots per code). Erlang uses `atomics` arrays; Flick, which has no mutable
  array, lists of `Ref Int` cells (four lists for part 2) and reads the
  names from the input's bytes in one loop per pass.
