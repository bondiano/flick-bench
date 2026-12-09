# dist-crdt: state-based CRDT replicas

Replicas of a grow-only counter and an observed-remove set take local updates
and, now and then, pull the full state of another replica and merge it, as
state-based (convergent) CRDTs do. In the end every replica's state is merged
into one, which is read out.

## Input

One line: `seed replicas ops elements`, with `replicas <= 1024` and
`ops < 2^20`.

## Model

Each replica `r` (for `r` in `0 .. replicas - 1`) holds:

- `counter_r`: `replicas` non-negative counts, all 0 at the start (a
  G-Counter: replica `r` only ever increases its own entry `counter_r[r]`);
- for each element `e` in `0 .. elements - 1`, a set of add tags `adds_r[e]`
  and a set of removed tags `removed_r[e]`, all empty at the start (an
  OR-Set);
- `seq[r] = 0`, the number of adds made at `r`.

A tag is the integer `origin * 2^20 + seq`, where `origin` is the replica
that made the add; tags are below `2^30`.

Merging replica `q` into replica `r` sets `counter_r[i]` to
`max(counter_r[i], counter_q[i])` for every `i`, and for every element `e`
adds every tag of `adds_q[e]` to `adds_r[e]` and every tag of `removed_q[e]`
to `removed_r[e]`. Replica `q` does not change.

## Operations

One [minstd](../../spec/prng.md) stream is seeded with `seed`. For
`s = 0 .. ops - 1`, draw `r = below(replicas)`, then `k = below(10)`:

| k | Operation at replica `r` |
|-|-|
| 0–3 | increment: `counter_r[r] += 1 + below(5)` |
| 4–6 | add: `e = below(elements)`; `seq[r] += 1`; put the tag `r * 2^20 + seq[r]` into `adds_r[e]` |
| 7–8 | remove: `e = below(elements)`; put every tag of `adds_r[e]` into `removed_r[e]` |
| 9 | sync: `q = below(replicas)`; if `q != r`, merge `q` into `r` |

Then merge replicas `1, 2, …, replicas - 1` into replica `0`, in that order.

## Answer

`<V> <C> <D>`, read from replica `0`, with `P = 1000003`. A tag of element
`e` is live when it is in `adds_0[e]` and not in `removed_0[e]`.

- `V`: the sum of `counter_0`, modulo `P`;
- `C`: the number of elements with at least one live tag;
- `D`: the sum over elements `e` of `(e + 1) * (number of live tags of e)`,
  modulo `P`.

## Algorithm class

Full-state merges: every sync visits the whole state of `q` (no deltas, no
dirty tracking). The tags are stored and merged as sets of tags: since a
replica only learns tags together with everything its source knew, the set
could be compressed into version vectors, which implementations do not do.

A replica only removes tags it holds, and merges union both sets, so
`removed_r[e]` is always a subset of `adds_r[e]`; implementations may rely on
that.

- `idiomatic/`: per replica a counter array and maps from element to the
  language's set type, merged by inserting every tag of `q` into `r`.
- `fast/`: per replica a preallocated counter array and, per element, one
  sorted array (or list, in a language without mutable arrays) of entries
  `tag * 2 + removed` (removed is 0 or 1); a merge is a linear merge of two
  sorted arrays that ORs the flags of equal tags, and a remove sets the flag
  of every entry.
