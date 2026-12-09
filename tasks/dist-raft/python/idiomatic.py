"""dist-raft, idiomatic: a dataclass per node with its log in a list of entry
tuples; replication replaces a follower's log after the common prefix with the
leader's suffix."""

import sys
from dataclasses import dataclass, field
from typing import NamedTuple

P = 1_000_003


class Entry(NamedTuple):
    term: int
    value: int


@dataclass
class Node:
    term: int = 0
    log: list = field(default_factory=list)
    commit: int = 0
    lead: bool = False
    side: int = 0

    def last_term(self):
        return self.log[-1].term if self.log else 0


class Rng:
    def __init__(self, seed):
        self.state = seed

    def below(self, k):
        self.state = self.state * 48271 % 2147483647
        return self.state % k


def elect(nodes, s):
    """Elects a leader on side s unless it has one with its highest term."""
    on_side = [nd for nd in nodes if nd.side == s]
    high = max(nd.term for nd in on_side)
    if any(nd.lead and nd.term == high for nd in on_side):
        return
    term = 1 + max(nd.term for nd in nodes)
    # max keeps the first of equal keys, so the lowest id wins ties
    candidate = max(on_side, key=lambda nd: (nd.last_term(), len(nd.log)))
    for nd in on_side:
        nd.term = term
        nd.lead = False
    candidate.lead = True


def replicate(nodes, leader):
    """The leader overwrites the logs of the nodes on its side: the number of
    entries truncated."""
    truncated = 0
    for f in nodes:
        if f is leader or f.side != leader.side:
            continue
        if f.term > leader.term:
            leader.lead = False
            break
        f.term = leader.term
        f.lead = False
        p = min(len(leader.log), len(f.log))
        while p > 0 and leader.log[p - 1].term != f.log[p - 1].term:
            p -= 1
        truncated += len(f.log) - p
        f.log[p:] = leader.log[p:]
    return truncated


def main():
    with open(sys.argv[1]) as f:
        seed, n, ticks, rate = map(int, f.read().split())
    rng = Rng(seed)
    nodes = [Node(lead=i == 0) for i in range(n)]
    truncated = 0
    for _ in range(ticks):
        if rng.below(rate) == 0:
            for nd in nodes:
                nd.side = rng.below(2)
        ones = sum(nd.side for nd in nodes)
        majority = 1 if ones > n // 2 else 0
        elect(nodes, majority)
        for nd in nodes:
            if nd.lead:
                nd.log.append(Entry(nd.term, rng.below(1_000_000)))
        for nd in nodes:
            if nd.lead:
                truncated += replicate(nodes, nd)
        leader = next(
            (nd for nd in nodes
             if nd.lead and nd.side == majority and nd.log and nd.last_term() == nd.term),
            None,
        )
        if leader:
            for nd in nodes:
                if nd.side == majority:
                    nd.commit = len(leader.log)
    c = max(nd.commit for nd in nodes)
    log = next(nd.log for nd in nodes if nd.commit == c)
    d = 0
    for k, e in enumerate(log[:c]):
        d = (d + (k + 1) * e.value) % P
    print(c, d, truncated)


if __name__ == "__main__":
    main()
