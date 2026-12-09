"""aoc2024-d09, fast: two pointers over a flat block list for part 1; for
part 2, nine heapq min-heaps of gap starts, heap k holding the gaps of length
exactly k."""

import sys
from heapq import heappop, heappush


def main():
    with open(sys.argv[1], "rb") as f:
        digits = list(f.read().strip())
    n = len(digits)
    starts = [0] * n
    total = 0
    for i in range(n):
        digits[i] -= 48
        starts[i] = total
        total += digits[i]

    # Part 1: blocks[p] is the file at p or -1; positions >= right are consumed.
    blocks = [-1] * total
    for i in range(0, n, 2):
        blocks[starts[i] : starts[i] + digits[i]] = [i // 2] * digits[i]
    part1 = 0
    left, right = 0, total
    while left < right:
        fid = blocks[left]
        if fid >= 0:
            part1 += left * fid
        else:
            right -= 1
            while right > left and blocks[right] < 0:
                right -= 1
            if right == left:
                break
            part1 += left * blocks[right]
        left += 1

    # Part 2.
    heaps = [[] for _ in range(10)]
    for i in range(1, n, 2):
        if digits[i]:
            heappush(heaps[digits[i]], starts[i])
    part2 = 0
    for i in range((n - 1) // 2 * 2, -1, -2):
        length, start = digits[i], starts[i]
        best, best_k = start, 0
        for k in range(length, 10):
            heap = heaps[k]
            if heap and heap[0] < best:
                best, best_k = heap[0], k
        if best_k:
            heappop(heaps[best_k])
            if best_k > length:
                heappush(heaps[best_k - length], best + length)
            start = best
        part2 += i // 2 * (length * start + length * (length - 1) // 2)
    print(part1, part2)


if __name__ == "__main__":
    main()
