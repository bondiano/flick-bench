# render-signals: batched signal-graph propagation

The update step of a fine-grained reactive UI (signals and computed values):
a batch of writes lands on source signals, then every derived signal that
depends on a changed value is recomputed exactly once, dependencies first.

## Input

One line: `seed signals batches batch`.

## Graph

One [minstd](../../spec/prng.md) stream is seeded with `seed`; every draw
below comes from it, in the order given. Signals are numbered
`0 .. signals - 1`, and `S = signals / 8` (integer division) of them are
sources.

- Sources: for `i = 0 .. S - 1`, `value[i] = below(1000)`.
- Derived signals: for `i = S .. signals - 1`, draw `k = 1 + below(3)`, then
  `k` dependencies `d_1 .. d_k`, each `below(i)` (so a dependency always has a
  smaller id; repeats are allowed), then `op = below(3)`.

A derived signal's value, from the current values of its dependencies:

| op | value |
|-|-|
| 0 | `(value[d_1] + … + value[d_k]) mod 1000` |
| 1 | `max(value[d_1], …, value[d_k])` |
| 2 | `(3 · value[d_1] + value[d_k]) mod 1000` |

The initial values of the derived signals are computed in id order.

## Batches

With `P = 1000003`, `R = 0` and `H = 0`, for each batch `b = 0 .. batches - 1`:

1. Draw `batch` writes, each `s = below(S)` then `v = below(1000)`, and set
   source `s` to `v`. When a batch writes a source more than once, the last
   write wins.
2. A source is *changed* when its value differs from its value before the
   batch.
3. In increasing id order (a topological order), recompute every derived
   signal that has at least one changed dependency, adding 1 to `R` for each
   recomputation. It is changed when its new value differs from its value
   before the batch. A derived signal without a changed dependency is neither
   recomputed nor changed.
4. `H = (H + sum of (i + 1) · (value[i] + 1)) mod P` over the signals `i`
   changed in this batch, with their new values.

## Answer

`<R> <H> <F>`, where `F` is the sum of `(i + 1) · value[i]` over all signals
after the last batch, modulo `P`. `R` fits in a signed 32-bit integer at
every scale used here, and so does each term `(i + 1) · (value[i] + 1)`; `H`
and `F` are reduced modulo `P` after every addition.

## Algorithm class

Push-based propagation over reverse edges (each signal's dependents): a
changed signal queues its dependents in a priority queue ordered by id, and
signals are popped in increasing id order, so each affected signal is
recomputed once per batch, after all of its dependencies. Rescanning all
signals per batch is not allowed.

- `idiomatic/`: a list of dependency lists and a list of dependent lists,
  a map of the batch's writes, a set of queued ids and the language's
  priority queue (or a sorted set).
- `fast/`: forward and reverse edges in flat CSR arrays, a binary heap of ids
  in a flat array, and per-batch stamp arrays for "written" (with the value
  before the batch) and "queued" instead of clearing.
