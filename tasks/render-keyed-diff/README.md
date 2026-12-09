# render-keyed-diff: keyed list reconciliation

The core of a UI renderer: a list of keyed rows changes, and the renderer
works out which rows to insert, remove, update and move. The operations follow
the spirit of the [js-framework-benchmark](https://github.com/krausest/js-framework-benchmark)
(create, update every tenth row, swap, remove, append, sort, replace, trim) on a
model of the list, without a DOM.

## Input

One line: `seed n rounds`.

## Model

A row is `(id, label)`. The list `L` starts empty, `next_id = 1`, and one
[minstd](../../spec/prng.md) stream is seeded with `seed`.

Word lists (in this order):

- `ADJ` = quick silent brave tiny bright calm eager fancy gentle happy jolly
  kind lively merry nimble odd proud quiet rapid witty (20 words)
- `COLOUR` = red amber green teal blue indigo violet white black grey (10)
- `NOUN` = table lamp river cloud piano garden rocket pencil window bridge
  candle harbor (12)

`new_row()`: draws `a = below(20)`, `c = below(10)`, `n = below(12)` in that
order, takes `id = next_id`, increments `next_id`, and returns
`(id, ADJ[a] + " " + COLOUR[c] + " " + NOUN[n])`.

Each round applies eight operations in order:

| k | Operation |
|-|-|
| 0 | create: `L = [new_row()` repeated `n` times`]` |
| 1 | update: for `i = 0, 10, 20, …` below `len(L)`, append `" !!!"` to `L[i].label` |
| 2 | swap: if `len(L) >= 4`, swap `L[1]` and `L[len(L) - 2]` |
| 3 | remove: if `L` is not empty, remove `L[below(len(L))]` |
| 4 | append: add `n` rows from `new_row()` at the end |
| 5 | sort: stable sort by label, comparing bytes (labels are ASCII; a locale-aware comparison gives wrong answers) |
| 6 | replace: drop rows whose `id mod 3 == 0`; then 10 times draw `i = below(len(L) + 1)` and insert `new_row()` at index `i` (position drawn before the row) |
| 7 | trim: if `len(L) > 2n`, keep only the last `n` rows |

## Diff

After every operation, compare the list before (`old`) and after (`new`) by id:

- `removed`: ids in `old` but not in `new`;
- `inserted`: ids in `new` but not in `old`;
- `updated`: ids in both whose label changed;
- `moved`: `kept - lis`, where `kept` is the number of ids in both and `lis` is
  the length of the longest strictly increasing subsequence of the old indices
  of the kept ids, taken in new order.

## Answer

`<inserted> <removed> <updated> <moved> <checksum>`: the four totals over all
operations of all rounds, and the hash of the final list with `P = 1000003`:
`h = 0`; for each row in order, `h = (h * 31 + id mod P) mod P`, then for each
byte `b` of its label, `h = (h * 31 + b) mod P`.

## Algorithm class

A map from id to old index, then an `O(k log k)` patience-sorting LIS.

- `idiomatic/`: hash maps, lists of row records, the language's sort.
- `fast/`: arrays indexed by id (ids are dense), reused buffers.
