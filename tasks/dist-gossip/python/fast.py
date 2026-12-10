"""dist-gossip, fast: flat lists of bit masks allocated once, the minstd step
inlined into the send loop with locals, a mask for below(16), and a running count
of complete nodes kept by injection and delivery."""

import sys


def main():
    with open(sys.argv[1]) as f:
        s, nodes, fanout, rumors = map(int, f.read().split())
    full = (1 << rumors) - 1
    known = [0] * nodes
    incoming = [0] * nodes
    complete = messages = t = 0
    fan = range(fanout)
    while True:
        if t < rumors:
            i = t * 7919 % nodes
            was = known[i]
            known[i] = was | 1 << t
            if was != full and known[i] == full:
                complete += 1
        for m in known:
            if m:
                for _ in fan:
                    s = s * 48271 % 2147483647
                    j = s % nodes
                    s = s * 48271 % 2147483647
                    if s & 15:
                        incoming[j] |= m
                messages += fanout
        for i, inc in enumerate(incoming):
            if inc:
                was = known[i]
                known[i] = was | inc
                incoming[i] = 0
                if was != full and was | inc == full:
                    complete += 1
        t += 1
        if t >= rumors and complete == nodes:
            break
    print(t, messages)


if __name__ == "__main__":
    main()
