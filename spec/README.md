# Benchmark rules

Every implementation of a task follows the same rules, so the numbers compare
runtimes and compilers rather than algorithms.

## Program contract

- A program is invoked as `<program> <input-path> [threads]` and prints
  exactly one line to stdout: the answer defined by the task. Nothing else goes
  to stdout. Diagnostics may go to stderr.
- The input path is always a file; no program reads stdin.
- `threads` is given only to tasks of class `mt` and defaults to 1.
- A program exits with status 0 on success.

## Two levels

- `idiomatic/` is how a typical developer writes the task in that language:
  standard collections, clear code, no tuning.
- `fast/` is how fast published solutions write it: arrays instead of maps,
  preallocation, bit sets, stamps instead of clearing. It keeps the
  algorithm and data-structure class stated in the task's `README.md`.
- When both would be the same code, the task's `task.toml` lists the language
  under `fast-same-as-idiomatic` and no `fast/` directory exists.

## Fairness

- Standard library only. A hand-written heap, union-find or hash table is
  fine; third-party packages are not.
- No `unsafe`, SIMD intrinsics, custom allocators or arenas. Default release
  flags of each toolchain (no `-march=native`, no PGO).
- Nothing may depend on hash-map iteration order (Go randomizes it, Rust seeds
  it per process).
- Answers are integers. Arithmetic stays within the signed 32-bit range unless
  a task says otherwise, or is reduced modulo `P = 1000003` as the task states.
  Floating point is not used in answers (fused multiply-add differs between
  CPUs); geometry uses fixed point.
- Random data comes from `minstd` ([prng.md](prng.md)) with the draw order the
  task defines.
- Multi-threaded tasks combine partial results with commutative operations,
  so the answer is the same for every thread count.

## Pinned toolchains

Rust stable, Go 1.25+, Node 24, Java 21 (Temurin), OCaml 5.3, Erlang/OTP 28+,
Python 3.13, Lua 5.4, and Flick (the latest release and `main`). CI records the
exact version of each in every result file.

## Measurement

See the README's "Method" section.
