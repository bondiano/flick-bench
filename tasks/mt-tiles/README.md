# mt-tiles: fixed-point Mandelbrot

Escape-time counts over a pixel grid, rows split across 1, 2 and all cores.
Work per row is uneven (rows through the set cost far more than rows outside
it), so the split must balance load.

## Input

One line: `width height maxiter`. The second program argument is the number
of worker threads `T` (default 1).

## Work

Numbers are fixed point with scale `4096`: the integer `v` stands for
`v / 4096`. `a >> 12` below is division by `4096` rounded toward minus
infinity (an arithmetic shift; languages whose `/` truncates or whose `>>` is
logical use their floor division or arithmetic shift instead, e.g. `//` in
Lua, `bsr` in Erlang).

Pixel `(px, py)`, for `px` in `0 .. width - 1` and `py` in `0 .. height - 1`,
is the point

- `cx = -10240 + ⌊px · 14336 / width⌋` (real part in `[-2.5, 1)`),
- `cy = -6144 + ⌊py · 12288 / height⌋` (imaginary part in `[-1.5, 1.5)`).

Its count: start with `x = y = 0`; for `i = 0 .. maxiter - 1`:

1. `x2 = (x · x) >> 12`, `y2 = (y · y) >> 12`.
2. If `x2 + y2 > 16384` (that is, `|z|² > 4`), the count is `i`; stop.
3. Otherwise `y = ((2 · x · y) >> 12) + cy` and `x = x2 - y2 + cx`, both
   from the old `x` and `y`.

A pixel that never stops counts `maxiter`.

### Every product fits in 32 bits

The loop only multiplies values that passed the test, so `x2 + y2 ≤ 16384`
held for the previous `x, y` (or they are the starting zeros). Then
`|x| ≤ |x2 - y2| + |cx| ≤ 16384 + 10240 = 26624`. Since
`x² + y² < 4096 · (x2 + y2 + 2)`, `|2xy| ≤ x² + y² < 4096 · 16386`, so
`|(2xy) >> 12| ≤ 16386` and `|y| ≤ 16386 + 6144 = 22530`. Hence
`x · x ≤ 26624² < 7.1 · 10⁸`, `y · y < 5.1 · 10⁸` and
`|2 · x · y| ≤ 53248 · 22530 < 1.2 · 10⁹`, all below `2³¹`: 32-bit signed
arithmetic is exact, in any evaluation order of `2 · x · y`.
`px · 14336` and `py · 12288` stay below `2³¹` for any width and height under
`149796`.

## Answer

`<S> <N>`, where `S` is the sum of all pixel counts modulo `P = 1000003`
(reduced while summing, so it stays within 32 bits) and `N` is the number of
pixels whose count is `maxiter`. Partial `(S, N)` pairs combine by adding
modulo `P` and adding, so any assignment of rows to workers gives the same
answer. `T` is at least 1; workers left without a row contribute `(0, 0)`.

## Algorithm class

Work is split by whole rows: worker `w` takes rows `w, w + T, …`, which
spreads the expensive middle rows evenly (or a pool of `T` workers takes one
row task at a time). Each worker or row task sums into a private `(S, N)`;
partials are combined once at the end. Every pixel runs the escape loop
above; no symmetry, period detection or cardioid test.

- `idiomatic/`: the language's usual parallel tool (threads with join, a
  thread pool, goroutines, `Domain`s, processes, `parallel_all`) and a
  per-pixel escape function.
- `fast/`: the same with the escape loop inlined into tight integer loops and
  per-worker accumulators, with no allocation per pixel or row. Rewrites that
  give the same floor (`(2xy) >> 12` as `xy >> 11`, a precomputed table of
  `cx`) are allowed.
- A runtime without parallel execution runs the same program; its speedup is
  reported as measured. Lua runs only with `T = 1`; Python may use processes;
  Flick VM tasks are cooperative fibers, so its curve is flat.
