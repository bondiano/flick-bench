"""aoc2025-d11, idiomatic: dicts from names to outputs, incoming counts and
path counts; one topological order by Kahn's algorithm."""

import sys
from collections import deque

P = 1000003


def main():
    outputs = {}
    incoming = {}
    with open(sys.argv[1]) as f:
        for line in f:
            name, rest = line.rstrip("\n").split(": ")
            outs = rest.split(" ")
            outputs[name] = outs
            incoming.setdefault(name, 0)
            for o in outs:
                incoming[o] = incoming.get(o, 0) + 1
    queue = deque(name for name, n in incoming.items() if n == 0)
    order = []
    while queue:
        name = queue.popleft()
        order.append(name)
        for o in outputs.get(name, ()):
            incoming[o] -= 1
            if incoming[o] == 0:
                queue.append(o)
    # part 1: paths from you; part 2: paths from svr by visited set
    # (none, dac, fft, both)
    paths = {"you": 1}
    states = {"svr": [1, 0, 0, 0]}
    bits = {"dac": 1, "fft": 2}
    for name in order:
        here = paths.get(name, 0)
        came = states.get(name, [0, 0, 0, 0])
        for o in outputs.get(name, ()):
            paths[o] = (paths.get(o, 0) + here) % P
            bit = bits.get(o, 0)
            to = states.setdefault(o, [0, 0, 0, 0])
            for seen, count in enumerate(came):
                to[seen | bit] = (to[seen | bit] + count) % P
    print(paths.get("out", 0), states.get("out", [0, 0, 0, 0])[3])


main()
