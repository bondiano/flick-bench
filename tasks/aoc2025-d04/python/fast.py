"""aoc2025-d04, fast: flat bytearrays with a border of empty cells (stride
W + 2), so neighbours need no bounds checks; a count array and one
preallocated queue."""

import sys


def main():
    with open(sys.argv[1], "rb") as f:
        text = f.read()
    w = text.index(b"\n")
    h = len(text) // (w + 1)
    stride = w + 2
    to_roll = bytes.maketrans(b"@.", b"\1\0")
    roll = bytearray(stride * (h + 2))
    for y in range(h):
        row = (y + 1) * stride + 1
        roll[row : row + w] = text[y * (w + 1) : y * (w + 1) + w].translate(to_roll)
    offsets = (-stride - 1, -stride, -stride + 1, -1, 1, stride - 1, stride, stride + 1)
    count = bytearray(len(roll))
    queue = [0] * (w * h)
    tail = 0
    for y in range(1, h + 1):
        for i in range(y * stride + 1, y * stride + w + 1):
            if roll[i]:
                c = sum(roll[i + d] for d in offsets)
                count[i] = c
                if c < 4:
                    queue[tail] = i
                    tail += 1
    accessible = tail
    head = 0
    while head < tail:
        i = queue[head]
        head += 1
        roll[i] = 0
        for d in offsets:
            j = i + d
            if roll[j]:
                count[j] -= 1
                if count[j] == 3:
                    queue[tail] = j
                    tail += 1
    print(accessible, head)


if __name__ == "__main__":
    main()
