"""aoc2024-d09, idiomatic: a block list with two pointers for part 1; file and
gap span lists with a linear search for part 2, empty gaps removed."""

import sys


def compact_blocks(digits):
    """The checksum after moving single blocks."""
    blocks = []
    for i, d in enumerate(digits):
        blocks.extend([i // 2 if i % 2 == 0 else None] * d)
    left, right = 0, len(blocks) - 1
    while True:
        while left < right and blocks[left] is not None:
            left += 1
        while left < right and blocks[right] is None:
            right -= 1
        if left >= right:
            break
        blocks[left], blocks[right] = blocks[right], None
    return sum(p * fid for p, fid in enumerate(blocks) if fid is not None)


def compact_files(digits):
    """The checksum after moving whole files."""
    files, gaps = [], []
    pos = 0
    for i, d in enumerate(digits):
        if i % 2 == 0:
            files.append([pos, d])
        elif d > 0:
            gaps.append([pos, d])
        pos += d
    for file in reversed(files):
        start, length = file
        for j, gap in enumerate(gaps):
            if gap[0] >= start:
                break
            if gap[1] >= length:
                file[0] = gap[0]
                gap[0] += length
                gap[1] -= length
                if gap[1] == 0:
                    del gaps[j]
                break
    return sum(fid * sum(range(start, start + length)) for fid, (start, length) in enumerate(files))


def main():
    with open(sys.argv[1]) as f:
        digits = [int(c) for c in f.read().strip()]
    print(compact_blocks(digits), compact_files(digits))


if __name__ == "__main__":
    main()
