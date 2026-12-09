# aoc2024-d09: disk compaction

Modelled on [Advent of Code 2024, day 9](https://adventofcode.com/2024/day/9).
Inputs are generated (`flick-bench gen aoc2024-d09`); real puzzle inputs are
not part of this repository.

## Input

One line of `N` decimal digits, ending with `\n` (`N` is odd, so the line
starts and ends with a file). The digits describe a disk of blocks from left
to right, alternating between a file and a gap of free blocks: the digit at
even position `2k` is the length of file `k` (1 to 9 blocks), the digit at
odd position `2k + 1` is the length of the gap after it (0 to 9 blocks).
Files are numbered `0, 1, 2, …` in the order they appear.

## Compaction

- **Part 1** moves single blocks: while some free block lies left of some file
  block, the rightmost file block moves into the leftmost free block. In the
  end all file blocks are contiguous from position 0, and files may be split.
- **Part 2** moves whole files: every file, once, in decreasing number order,
  moves into the leftmost run of consecutive free blocks that lies entirely
  left of the file and is at least as long as the file. When there is no such
  run the file stays. Blocks a moved file leaves behind become free (no later
  file can use them, as every later file lies further left).

The checksum of a disk is the sum, over every block position `p` (from 0)
holding a file block, of `p ×` that file's number.

## Answer

`<part1> <part2>`: the checksums after part 1 and after part 2.

They exceed 32 bits, so this task allows 64-bit integer arithmetic. Positions,
lengths and file numbers fit in 32 bits; only the checksum products and sums
need 64. Every checksum stays below 2^53, so JavaScript numbers hold it
exactly. Flick, whose `Int` is 32-bit, uses `Int64` for the checksum
arithmetic only.

## Algorithm class

Part 1: two pointers, one moving right over free blocks and one moving left
over file blocks. Part 2: for each file, the leftmost free run that fits; the
free runs are the gaps of the input, each shrinking from its left end as files
move in (runs never merge, because the space a file frees lies right of every
file still to move).

- `idiomatic/`: part 1 expands the disk into a list of blocks (file number
  or free) and runs the two pointers over it (in place, or in a persistent
  language as a merge of the left-to-right blocks with the right-to-left file
  blocks). Part 2 keeps the files as (start, length) spans and the non-empty
  gaps, in disk order, in a list of spans (or a persistent ordered map from
  start to length) and finds each file's gap by a linear search from the left
  that stops at the first gap starting at or after the file. The gap shrinks
  from its left end and leaves the list when it becomes empty.
- `fast/`: part 1 runs the two pointers over a flat integer array of block
  file numbers. Part 2 keeps nine binary min-heaps of gap starts, heap `k`
  holding the gaps of length exactly `k`: a file of length `L` takes the
  smallest start among the minima of heaps `L..9` if it lies left of the
  file, and the rest of that gap (length `k - L`, if any) is pushed into heap
  `k - L`. The heaps are the standard library's binary heap where it has an
  efficient one for integers (Rust `BinaryHeap`, Python `heapq`), otherwise
  hand-written over a flat array (`atomics` in Erlang, a list of `Ref` cells
  in Flick). A linear search, a segment tree or a different gap structure is
  not allowed.
