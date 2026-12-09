# aoc2024-d11: stone splitting

Modelled on [Advent of Code 2024, day 11](https://adventofcode.com/2024/day/11).
Inputs are generated (`flick-bench gen aoc2024-d11`); real puzzle inputs are
not part of this repository.

## Input

One line of numbers separated by single spaces: `K s1 s2 ... sn`. `K >= 25`
is the number of blinks for part 2; `s1 .. sn` are the initial stones. Every
scale uses the same eight stones and differs only in `K`.

## Blink

A row of stones, each engraved with a non-negative integer, changes all at
once on every blink. Each stone is replaced by the first rule that applies:

1. `0` becomes one stone `1`.
2. A number with an even count of decimal digits becomes two stones: the
   number formed by the left half of its digits and the number formed by the
   right half (leading zeros dropped, so `1000` gives `10` and `0`).
3. Any other number `n` becomes one stone `n * 2024`.

Only the number of stones matters, so their order can be ignored.

Stone values exceed 32 bits: programs use 64-bit integers for them (Flick
uses `Int64`). For these inputs every value stays below `2^53`, so a
JavaScript `number` holds them exactly.

## Answer

`<part1> <part2>`: the number of stones after 25 blinks and after `K`
blinks, each modulo `P = 1000003`. Counts are kept reduced modulo `P` while
they are summed, so they stay within 32 bits.

## Algorithm class

A map from stone value to the number of stones with that value, rebuilt
from the previous map on every blink. Simulating stones one by one, or a
recursion over (value, blinks left) with a memo, changes the algorithm and is
not allowed.

- `idiomatic/`: the language's hash map (a new one per blink); the digit
  count from the decimal string or a division loop. Flick uses its sorted
  `OrderedMap` while a `HashMap` operation on its VM is linear in the map's
  size ([flick-lang#1835](https://github.com/bondiano/flick-lang/issues/1835)).
- `fast/`: the digit count by comparison with a table of powers of ten;
  open-addressing tables or two maps reused across blinks, preallocated.
