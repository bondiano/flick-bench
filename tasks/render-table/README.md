# render-table: table query

The data side of a UI table view: a table of rows is shown through a stream
of queries, each one filtering the rows, sorting them by a column, cutting
out the first page and computing a per-category summary for the footer.

## Input

One line: `seed rows queries`.

## Model

One [minstd](../../spec/prng.md) stream is seeded with `seed`; every value
below is drawn from it in exactly the order given.

Rows `r = 0 .. rows - 1` are drawn first. Row `r` has id `r` and four
columns, drawn in this order:

- `category = below(16)`
- `price = 1 + below(100000)`
- `qty = below(100)`
- `day = below(365)`

Then queries `q = 0 .. queries - 1`, each drawn in this order:

- `mask = 1 + below(65535)`: a set of categories, category `c` being in it
  when bit `c` of `mask` is set;
- `lo = below(365)`, then `hi = lo + below(365 - lo)`;
- `k = 1 + below(50)`: the page size;
- `key = below(3)`: the sort column.

A query **selects** the rows whose category is in `mask` and whose day lies
in `lo ..= hi`. It orders the selected rows by its key, breaking ties by
ascending id:

| key | order |
|-|-|
| 0 | price, descending |
| 1 | qty, descending |
| 2 | day, ascending |

Its **page** is the first `k` rows of that order, or all of them when fewer
than `k` rows are selected.

With `P = 1000003`, a query has two results:

- `digest = Σ (j + 1) · (id_j + 1) mod P` over page positions
  `j = 0 .. len(page) - 1`, where `id_j` is the id of the row at position `j`;
- `agg = Σ (c + 1) · S_c mod P` over the categories `c` in `mask`, where
  `S_c` is the sum of `price · qty` over the selected rows of category `c`,
  reduced modulo `P` (a category without selected rows adds 0).

## Answer

`<A> <B>`, where `A` is the sum of every query's `digest` and `B` the sum of
every query's `agg`, both modulo `P`. All intermediate values fit in a signed
32-bit integer when reduced modulo `P` after every addition.

## Algorithm class

One scan over the rows per query. The two levels differ in algorithm on
purpose: the idiomatic level is the way a UI table is usually written (sort
everything that matched, then slice), the fast one is the top-k that
performance-minded code uses.

- `idiomatic/`: rows as records; the library filter, a full sort of the
  selected rows with a comparator, take the first `k`, and a group-by of the
  selected rows into a map from category to its sum.
- `fast/`: rows in flat column arrays; one pass per query that tests each
  row, keeps the best `k` in a bounded heap (ordering only those `k` at the
  end) and adds into 16 per-category accumulators.
