# mt-histogram: chunked map-reduce

An embarrassingly parallel map with a reduction, run on 1, 2 and all cores.

## Input

One line: `seed chunks per_chunk`. The second program argument is the number
of worker threads `T` (default 1).

## Work

With `M = 2147483647` and `P = 1000003`, chunk `c` (for `c` in
`0 .. chunks - 1`) seeds its own [minstd](../../spec/prng.md) stream with
`1 + ((seed + c * 7919) mod (M - 1))` and draws `per_chunk` values `v`. For each
`v` it updates its partial results:

- `hist[v mod 1024] += 1`
- `acc = (acc + (v mod P) * (v mod 1009)) mod P`

Partial results are combined by adding histograms bucket by bucket and adding
accumulators modulo `P`. Any assignment of chunks to the `T` workers gives the
same answer. `T` is at least 1; workers left without a chunk (when `T` exceeds
`chunks`) contribute empty partials.

## Answer

`<H> <A>`, where `A` is the combined accumulator and
`H = sum over b in 0 .. 1023 of ((hist[b] mod P) * (b + 1))`, reduced modulo `P`
after every addition.

## Algorithm class

Each worker processes whole chunks into private partial results; partials are
merged once at the end.

- `idiomatic/`: the language's usual parallel tool (threads with join, a
  thread pool, goroutines, `Domain`s, processes, `parallel_all`).
- `fast/`: the same with preallocated per-worker buffers and arithmetic
  tricks such as the Mersenne reduction for the minstd step and a mask for
  `mod 1024`.
- A runtime without parallel execution runs the same program; its speedup is
  reported as measured. Lua runs only with `T = 1`; Python may use processes.
