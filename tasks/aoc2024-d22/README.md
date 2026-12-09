# aoc2024-d22: pseudorandom prices

Modelled on [Advent of Code 2024, day 22](https://adventofcode.com/2024/day/22).
Inputs are generated (`flick-bench gen aoc2024-d22`); real puzzle inputs are
not part of this repository.

## Input

One line per buyer, each holding that buyer's initial secret, an integer in
`1 .. 2^24 - 1`. Every line ends with `\n`.

## Secrets

With `M = 2^24`, the next secret after `s` is computed in three steps:

1. `s = (s xor (s * 64)) mod M`
2. `s = (s xor floor(s / 32)) mod M`
3. `s = (s xor (s * 2048)) mod M`

Every buyer produces 2000 new secrets from their initial one.

All of this fits 32-bit arithmetic: the multiplications are left shifts by 6
and 11, the division a right shift by 5, and `mod M` a mask with `2^24 - 1`.
`s * 2048` can exceed 32 bits, but a wrapping multiply keeps its low 24 bits,
which are the only ones the mask keeps.

## Prices

A buyer's prices are their secrets `mod 10`, the initial secret included:
2001 prices and 2000 changes between consecutive prices, each in `-9 .. 9`.

A buyer is offered a sequence of four consecutive changes. They sell at the
price right after the **first** place where those four changes occur in their
changes; if the sequence never occurs, they do not sell.

## Answer

`<part1> <part2>`, with `P = 1000003`:

- **part1**: the sum over buyers of their 2000th new secret, reduced modulo
  `P` after every addition.
- **part2**: the largest total, over all sequences of four changes, of the
  prices the buyers sell at when offered that sequence. Each buyer adds at
  most `9`, so it fits 32 bits.

## Algorithm class

One pass per buyer over its 2000 secrets, keeping a running total per
sequence and a record of the sequences already seen for the current buyer, so
only their first occurrence counts. Part 2 is the largest total.

- `idiomatic/`: a hash map keyed by the four changes (a tuple, string or
  packed integer, as is natural in the language) and a set per buyer.
- `fast/`: flat arrays of `19^4` totals and per-buyer stamps, indexed by a
  rolling base-19 number of the last four changes. The secret step is
  computed every time; a lookup table of it is not allowed.
