# flick-bench

A benchmark corpus for the [Flick](https://github.com/bondiano/flick-lang)
language and its runtimes, with hand-written baselines in Rust, Go,
JavaScript, Java, OCaml, Erlang, Python and Lua.

It answers two questions for Flick's VM and backends:

- **How far from native are we?** Every task has a Rust implementation; Flick
  is reported as a ratio to Rust of the same level.
- **What does an interpreted instruction cost?** The Flick VM reports the
  instructions it dispatches, so the corpus yields nanoseconds per bytecode
  instruction.

## Tasks

| Class | What it stresses |
|-|-|
| `aoc` | Advent of Code style puzzles: grids, graphs, maps, parsing |
| `mt` | multi-threaded map/reduce and pipelines, on 1, 2 and all cores |
| `dist` | distributed-system protocols simulated in one process |
| `render` | UI and rendering recomputation: keyed diffs, layout, signals, tables |

Each task lives in `tasks/<id>/` with a `README.md` that specifies input,
answer and the algorithm class every implementation must follow, a
`task.toml` (class, scales, generator) and `expected.toml` (answers per
scale). Implementations sit next to them, two levels per language:
`<lang>/idiomatic` and `<lang>/fast` (see [spec/README.md](spec/README.md)).

## Running

Needs Rust; every other toolchain is optional and skipped when missing.

```sh
cargo run --release -p flick-bench -- check            # every program once at check scale
cargo run --release -p flick-bench -- run --scale bench --lang rust,flick
cargo run --release -p flick-bench -- toolchains        # what was detected
cargo run --release -p flick-bench -- check --shard 1/3 # every third task from the second
```

Flick comes from `FLICK` and `FLICK_VM` (default: `flick` and `flick-vm` on
`PATH`). Results go to `results/local.json` and `results/local.md`.

### Your own Advent of Code inputs

Advent of Code asks that puzzle texts and inputs are not redistributed, so this
repository only has generators that produce inputs in the same format. Put your
own inputs in `inputs/local/<task-id>.txt` (ignored by Git) and run
`flick-bench run --scale local`.

## Method

- **One process per run.** The runner spawns the final program directly (no
  `cargo run`, `go run` or `flick run` wrappers) and reads its own resource
  usage with `wait4`: user + system CPU time and peak RSS of that child only.
  On Windows it uses `GetProcessTimes`, whose 15.6 ms ticks are too coarse
  for short runs; those samples are marked `cpu_coarse` and their rows use
  minimum wall time as the headline instead.
- **Headline number.** Minimum CPU time for single-threaded tasks, minimum
  wall time for multi-threaded ones (JIT and GC threads count). BEAM runs with
  busy-waiting disabled (`+sbwt none +sbwtdcpu none +sbwtdio none`).
- **Interleaving and run count.** Implementations of a task run round-robin,
  at least 3 and at most 10 times each, stopping after about 20 s per program.
  Each row reports min, median and spread `(median - min) / min`.
- **Same machine.** Ratios are only computed within one job; across days,
  compare ratios, not milliseconds (hosted runners change CPU models).
- **Startup is not subtracted.** Startup differs between a hello-world and a
  real program; where Rust finishes in a few milliseconds, its row is mostly
  startup, which the ns-per-instruction slope below cancels for the VM.
- **Scales.** `check` is tiny (correctness on every push). `bench` is the size
  of a real puzzle input and `bench2` about twice its work. `small`/`small2`
  are sized so the Flick VM interpreter, still thousands of times slower than
  Rust, finishes the fast level in seconds.
- **Timeouts.** A run that exceeds the timeout (300 s by default) is recorded
  as `timeout`, a result rather than an error, and that implementation is not
  run at the larger scales of the same invocation (scales run in the order
  given). Only `check` fails on a timeout.
- **ns per instruction.** For the Flick VM interpreter,
  `(CPU(small2) - CPU(small)) / (dispatched(small2) - dispatched(small))`
  (and the same for `bench`/`bench2`).
  The slope between two scales cancels startup, image loading and std
  initialization. Instructions that call into the runtime (a map insert, a
  sort) count once, so this is "VM plus std", not pure dispatch.
- **Threads.** `mt` tasks run with `T` in {1, 2, all cores}; each runtime's
  knob is set to `T` (`GOMAXPROCS`, `+S T:T`, `-XX:ActiveProcessorCount`).
- **Answers.** Every run's stdout is compared with `expected.toml`; a mismatch
  is `wrong` and is left out of comparisons.

## Results

`bench.yml` measures on GitHub-hosted runners (Linux x64 and arm64, macOS
arm64, Windows x64), for the latest Flick release and for Flick `main`, and
commits the JSON to the `results` branch. The dashboard on GitHub Pages
renders it. OCaml is not measured on Windows: `setup-ocaml` puts Cygwin first
on `PATH`, which breaks the other toolchains there.

## License

MIT. See [THIRD_PARTY.md](THIRD_PARTY.md) for adapted code.
