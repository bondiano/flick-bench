# dist-gossip: push gossip simulation

A seeded, in-process simulation of epidemic (push) gossip: every node that
knows something forwards everything it knows to a few random peers each round,
some messages are lost, and new rumors start at different nodes in the first
rounds. The run ends when every node knows every rumor.

## Input

One line: `seed nodes fanout rumors`, with `nodes >= 1`, `fanout >= 1` and
`1 <= rumors <= 30`.

## Model

One [minstd](../../spec/prng.md) stream `rng` is seeded with `seed`; all draws
come from it, in exactly the order below.

Node `i` (for `i` in `0 .. nodes - 1`) holds `known[i]`, the set of rumors it
knows, as a bit mask (rumor `r` is bit `1 << r`), and `incoming[i]`, the rumors
delivered to it during the current round. Both start at 0; `messages = 0`.

Rounds are numbered `t = 0, 1, 2, …`. Round `t`:

1. **Inject.** If `t < rumors`, rumor `t` starts at node `(t * 7919) mod nodes`:
   `known[(t * 7919) mod nodes] |= 1 << t`.
2. **Send.** For `i = 0 .. nodes - 1` in order, let `m = known[i]` (deliveries
   of this round are not visible yet). If `m != 0`, repeat `fanout` times:
   draw `j = rng.below(nodes)`, then draw `lost = (rng.below(16) == 0)`;
   `messages += 1`; if not `lost`, `incoming[j] |= m`.
   A node may pick itself or the same peer twice; both draws happen for every
   message, lost or not.
3. **Deliver.** For every node: `known[i] |= incoming[i]`, then
   `incoming[i] = 0`.
4. **Stop?** If `t >= rumors - 1` and every `known[i] == 2^rumors - 1`, the run
   ends with `rounds = t + 1`.

Since every node that knows a rumor keeps forwarding it, the run ends with
probability 1; at the scales used it takes a few dozen rounds.

## Answer

`<rounds> <messages>`. Both fit in a signed 32-bit integer at every scale in
`task.toml` (`messages` is at most `nodes * fanout * rounds`, under 2^27), and
so does the full mask `2^30 - 1`.

## Algorithm class

A loop over rounds, each a pass over all nodes in order with double-buffered
state (`known` is read while `incoming` is written, then merged).

- `idiomatic/`: each node's knowledge as the language's set type holding
  rumor ids, incoming deliveries as a map or list of such sets; a message
  merges one set into another; the stop test compares every set's size with
  `rumors`.
- `fast/`: flat integer arrays of bit masks, preallocated once (no allocation
  per round), the minstd step inlined, and a running count of complete nodes
  updated during delivery and injection instead of a full scan. Skipping
  nodes or draws, or changing the order of draws, changes the answer and is
  not allowed.
