"""aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
rows, Kahn's queue and path counts in flat lists."""

import sys

P = 1000003
CODES = 26 * 26 * 26


def code(s):
    return ((s[0] - 97) * 26 + s[1] - 97) * 26 + s[2] - 97


def main():
    with open(sys.argv[1], "rb") as f:
        lines = [(code(line), [code(t) for t in line[5:].split()]) for line in f]
    start = [0] * (CODES + 1)
    indeg = [0] * CODES
    for frm, outs in lines:
        start[frm + 1] = len(outs)
        for t in outs:
            indeg[t] += 1
    for c in range(CODES):
        start[c + 1] += start[c]
    targets = [0] * start[CODES]
    for frm, outs in lines:
        targets[start[frm] : start[frm] + len(outs)] = outs
    # Kahn: every device with a line or as a target; out has no line but is a target
    order = [frm for frm, _ in lines if indeg[frm] == 0]
    head = 0
    while head < len(order):
        u = order[head]
        head += 1
        for v in targets[start[u] : start[u + 1]]:
            indeg[v] -= 1
            if indeg[v] == 0:
                order.append(v)
    dac, fft = code(b"dac"), code(b"fft")
    paths = [0] * CODES
    states = [0] * (CODES * 4)
    paths[code(b"you")] = 1
    states[code(b"svr") * 4] = 1
    for u in order:
        here = paths[u]
        a0, a1, a2, a3 = states[u * 4 : u * 4 + 4]
        for v in targets[start[u] : start[u + 1]]:
            paths[v] = (paths[v] + here) % P
            s = v * 4
            if v == dac:
                states[s + 1] = (states[s + 1] + a0 + a1) % P
                states[s + 3] = (states[s + 3] + a2 + a3) % P
            elif v == fft:
                states[s + 2] = (states[s + 2] + a0 + a2) % P
                states[s + 3] = (states[s + 3] + a1 + a3) % P
            else:
                states[s] = (states[s] + a0) % P
                states[s + 1] = (states[s + 1] + a1) % P
                states[s + 2] = (states[s + 2] + a2) % P
                states[s + 3] = (states[s + 3] + a3) % P
    out = code(b"out")
    print(paths[out], states[out * 4 + 3])


main()
