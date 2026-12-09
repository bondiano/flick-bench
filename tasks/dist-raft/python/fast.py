"""dist-raft, fast: node fields in parallel lists, all logs in one flat
preallocated list of packed entries (ticks slots per node) with explicit
lengths; replication copies only the suffix after the common prefix, with a
slice assignment."""

import sys

P = 1_000_003


def main():
    with open(sys.argv[1]) as f:
        seed, n, ticks, rate = map(int, f.read().split())
    cap = ticks
    state = seed
    term = [0] * n
    lead = [False] * n
    lead[0] = True
    side = [0] * n
    length = [0] * n
    commit = [0] * n
    # an entry is term << 32 | value
    log = [0] * (n * cap)
    half = n // 2
    nodes = range(n)
    truncated = 0
    for _ in range(ticks):
        state = state * 48271 % 2147483647
        if state % rate == 0:
            for i in nodes:
                state = state * 48271 % 2147483647
                side[i] = state % 2
        maj = 1 if sum(side) > half else 0

        top = max(term)
        high = max([term[i] for i in nodes if side[i] == maj])
        for i in nodes:
            if side[i] == maj and lead[i] and term[i] == high:
                break
        else:
            cand = -1
            best = (-1, -1)
            for i in nodes:
                if side[i] == maj:
                    li = length[i]
                    key = (log[i * cap + li - 1] >> 32 if li else 0, li)
                    if key > best:
                        cand, best = i, key
                    term[i] = top + 1
                    lead[i] = False
            lead[cand] = True

        for i in nodes:
            if lead[i]:
                state = state * 48271 % 2147483647
                log[i * cap + length[i]] = term[i] << 32 | state % 1_000_000
                length[i] += 1

        for i in nodes:
            if not lead[i]:
                continue
            bi, li, ti, si = i * cap, length[i], term[i], side[i]
            for j in nodes:
                if j == i or side[j] != si:
                    continue
                if term[j] > ti:
                    lead[i] = False
                    break
                term[j] = ti
                lead[j] = False
                bj, lj = j * cap, length[j]
                p = li if li < lj else lj
                while p and log[bi + p - 1] >> 32 != log[bj + p - 1] >> 32:
                    p -= 1
                truncated += lj - p
                if li - p == 1:
                    log[bj + p] = log[bi + p]
                else:
                    log[bj + p:bj + li] = log[bi + p:bi + li]
                length[j] = li

        for i in nodes:
            ln = length[i]
            if lead[i] and side[i] == maj and ln and log[i * cap + ln - 1] >> 32 == term[i]:
                for j in nodes:
                    if side[j] == maj:
                        commit[j] = ln

    c = max(commit)
    base = commit.index(c) * cap
    d = 0
    for k in range(c):
        d = (d + (k + 1) * (log[base + k] & 0xFFFFFFFF)) % P
    print(c, d, truncated)


if __name__ == "__main__":
    main()
