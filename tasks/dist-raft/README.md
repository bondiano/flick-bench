# dist-raft: log replication under partitions

A deterministic, simplified model of log replication in
[Raft](https://raft.github.io/raft.pdf). Random network partitions split a
cluster in two; the side with a majority elects a leader when it has no
current one, leaders append entries and overwrite the logs of the followers
they can reach, and a leader on the majority side commits its log. The whole
cluster runs in one process in lockstep ticks: no messages, timers or
threads.

## Input

One line: `seed nodes ticks rate`, with `nodes` odd and at most 31, `ticks`
at most 1000000 and `rate` at least 1.

## State

Nodes are numbered `0 .. nodes - 1`. Node `i` has

- `term[i]`, an integer;
- `log[i]`, a list of entries `(term, value)`, indexed from 0;
- `commit[i]`, a number of entries;
- `lead[i]`, whether it acts as a leader;
- `side[i]`, 0 or 1: the side of the partition it is on.

Initially every term is 0, every log is empty, every commit is 0, `lead[0]` is
true and every other `lead[i]` false, and every node is on side 0. One
[minstd](../../spec/prng.md) stream `rng` is seeded with `seed`; it is drawn
only where the steps below say, in that order.

`len(i)` is the length of `log[i]` and `last(i)` the term of its last entry,
or 0 when it is empty. A side is a *majority* when more than `nodes / 2`
(integer division) nodes are on it. As `nodes` is odd, exactly one side is.

## A tick

Each tick `t = 0 .. ticks - 1` runs five steps in order.

1. **Partition.** Draw `rng.below(rate)`. If it is 0, then for
   `i = 0 .. nodes - 1` in order set `side[i] = rng.below(2)`.
2. **Election.** Let `s` be the majority side and `H` the highest term among
   the nodes on `s`. If some node on `s` has `lead` true and term `H`, nothing
   happens. Otherwise:
   - the new term `T` is 1 + the highest term of all nodes (on either side);
   - the candidate is the node on `s` with the greatest pair
     `(last(i), len(i))`, compared first by `last(i)` and then by `len(i)`;
     among equal pairs the lowest id wins;
   - every node on `s` sets `term = T` and `lead = false`;
   - then the candidate sets `lead = true`.

   This step draws nothing.
3. **Append.** For each `i` in increasing order with `lead[i]` true, append
   `(term[i], rng.below(1000000))` to `log[i]`.
4. **Replicate.** For each `i` in increasing order whose `lead[i]` is true
   *when its turn comes* (a leader overwritten or stepped down earlier in this
   step is skipped), and for each `j != i` with `side[j] == side[i]` in
   increasing order:
   - if `term[j] > term[i]`: set `lead[i] = false` and stop: `i` replicates to
     no further node this tick;
   - otherwise set `term[j] = term[i]` and `lead[j] = false`. Let `p` be the
     largest `k <= min(len(i), len(j))` such that `k = 0` or
     `log[i][k-1].term == log[j][k-1].term`. Add `len(j) - p` to the
     truncated total. Then `log[j]` becomes a copy of `log[i]`: it keeps its
     first `p` entries and gets `log[i][p ..]` appended.
5. **Commit.** For each `i` with `lead[i]` true: if `side[i]` is the
   majority side, `log[i]` is not empty and `last(i) == term[i]`, every node
   on `side[i]` sets `commit = len(i)`.

The logs have Raft's *log matching* property: two logs whose entries at the
same index have the same term are equal up to and including that index (a
term has at most one leader, which appends only at the end of its own log,
and a follower only ever receives a whole copy of a leader's log). So the
first `p` entries of the two logs already agree, `p` is the length of their
longest common prefix, and scanning down from `min(len(i), len(j))` finds it
after at most `len(j) - p + 1` comparisons. Each log has at most `ticks`
entries.

After step 4 each side has at most one leader left, so step 5 commits at most
once per tick. As in Raft, a committed entry is never truncated later.

## Answer

`<C> <D> <X>`:

- `C`: the largest commit of any node. Every tick the majority side's leader
  appends one entry and commits, so `C` equals `ticks`; it checks the
  simulation, `D` and `X` carry the information.
- `D`: with `v_k` the value of entry `k` in the log of the lowest-id node
  whose commit is `C` and `P = 1000003`: `D = 0`, then for `k = 0 .. C - 1`,
  `D = (D + (k + 1) * v_k) mod P`. The product is below `10^12`, so it needs
  64-bit arithmetic (or a split into two products below `2^31`).
- `X`: the truncated total over the whole run.

## Algorithm class

Direct simulation: `O(nodes)` work per tick plus the entries that replication
truncates and copies. Each log is a growable array or a persistent list, and
replication touches only the suffix after `p`, never the common prefix.

- `idiomatic/`: a record or object per node holding its term, flags and log
  in the language's list type: a vector truncated to `p` and extended with the
  leader's suffix, or a persistent list (newest entry first) that the
  follower shares with its leader once `p` is found by walking both lists.
- `fast/`: node fields in parallel arrays (or a record of mutable cells per
  node), each log a flat array of entries (term and value, packed into one
  integer where the language has 64-bit integers) with an explicit length,
  preallocated for `ticks` entries where the language allows it; replication
  overwrites only the suffix.
