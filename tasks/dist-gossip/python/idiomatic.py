"""dist-gossip, idiomatic: each node's knowledge is a set of rumor ids; the
deliveries of a round collect in a dict from node to set and are merged once the
round's sends are done."""

import sys
from collections import defaultdict


def main():
    with open(sys.argv[1]) as f:
        seed, nodes, fanout, rumors = map(int, f.read().split())
    state = seed

    def below(k):
        nonlocal state
        state = state * 48271 % 2147483647
        return state % k

    known = [set() for _ in range(nodes)]
    messages = 0
    t = 0
    while True:
        if t < rumors:
            known[t * 7919 % nodes].add(t)
        incoming = defaultdict(set)
        for m in known:
            if not m:
                continue
            for _ in range(fanout):
                j = below(nodes)
                lost = below(16) == 0
                messages += 1
                if not lost:
                    incoming[j] |= m
        for j, got in incoming.items():
            known[j] |= got
        t += 1
        if t >= rumors and all(len(m) == rumors for m in known):
            break
    print(t, messages)


if __name__ == "__main__":
    main()
