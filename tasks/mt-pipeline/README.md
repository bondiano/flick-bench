# mt-pipeline: bounded-channel pipeline

Three concurrent stages joined by two bounded channels, run on 1, 2 and all
cores. Unlike [mt-histogram](../mt-histogram/README.md), the stages hand
every value to each other while they run, so the cost of a blocking channel
is part of the work.

## Input

One line: `seed items capacity`. The second program argument is the number
of worker threads `T` (default 1).

## Work

With `M = 2147483647` and `P = 1000003`, two channels `A` and `B` each hold
at most `capacity` messages. Sending into a full channel waits for room;
taking from an empty one waits for a message, or ends once the channel is
closed and drained.

1. **Producer** (one): draws `items` values `v` from a
   [minstd](../../spec/prng.md) stream seeded with `seed`, sends them into
   `A` in draw order, then closes `A`.
2. **Workers** (`T`): each takes values `v` from `A` until `A` is closed and
   drained. For each it computes `w` = the state after 32 more minstd steps
   from `v` (`w ← w · 48271 mod M`, by Schrage's method or a 64-bit
   product) and sends `w` into `B`. `B` is closed once every worker is done.
3. **Consumer** (one): takes every `w` from `B` and updates
   - `hist[w mod 1024] += 1`
   - `acc = (acc + (w mod P) * (w mod 1009)) mod P`

Neither result depends on the order in which values arrive, so the answer is
the same for every `T` and every interleaving.

## Answer

`<H> <A>`, where `A` is `acc` and
`H = sum over b in 0 .. 1023 of ((hist[b] mod P) * (b + 1))`, reduced modulo `P`
after every addition (as in mt-histogram).

## Algorithm class

Real concurrent stages (one producer, `T` workers, one consumer) with
blocking bounded channels; no stage may be merged into another or skipped.

- `idiomatic/`: the language's standard channel or queue, one message per
  value: Rust `std::sync::mpsc::sync_channel` with the workers sharing `A`'s
  receiver behind a mutex, Go buffered channels, Java `ArrayBlockingQueue`,
  OCaml domains with a mutex/condition bounded queue, Erlang processes with
  credit-based flow control, Python `queue.Queue(maxsize)` with threads,
  JavaScript `worker_threads` message ports with credit-based flow control,
  Lua coroutines, Flick bounded `Queue`s and fibers.
- `fast/`: the same stages and channels, but values travel in batches of 256
  per message (the last batch of `A` may be shorter); a channel still holds
  at most `capacity` messages, so up to `capacity * 256` values. Arithmetic
  tricks of mt-histogram's `fast/` (the Mersenne reduction, a mask for
  `mod 1024`) are allowed. Python's `fast/` runs its stages as processes
  joined by `multiprocessing.Queue(maxsize)`.
- Credit-based flow control (Erlang, JavaScript) bounds a channel by the
  receivers granting the senders `capacity` credits in all, split among the
  `T` workers (at least one each); a credit comes back once its message has
  been passed on.
- A runtime without parallel execution runs the same program; its speedup is
  reported as measured. Lua runs only with `T = 1`; the Flick VM schedules
  fibers cooperatively on one thread.
