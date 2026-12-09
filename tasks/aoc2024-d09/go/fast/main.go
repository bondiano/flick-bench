// aoc2024-d09, fast: two pointers over a flat block array for part 1; for
// part 2, nine hand-written binary min-heaps of gap starts, heap k holding
// the gaps of length exactly k.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
)

type minHeap []int32

func (h *minHeap) push(v int32) {
	a := append(*h, v)
	j := len(a) - 1
	for j > 0 {
		p := (j - 1) / 2
		if a[p] <= v {
			break
		}
		a[j] = a[p]
		j = p
	}
	a[j] = v
	*h = a
}

// pop removes the smallest start; the heap is not empty.
func (h *minHeap) pop() {
	a := *h
	n := len(a) - 1
	v := a[n]
	a = a[:n]
	j := 0
	for {
		c := 2*j + 1
		if c >= n {
			break
		}
		if c+1 < n && a[c+1] < a[c] {
			c++
		}
		if a[c] >= v {
			break
		}
		a[j] = a[c]
		j = c
	}
	if n > 0 {
		a[j] = v
	}
	*h = a
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	if n := bytes.IndexByte(data, '\n'); n >= 0 {
		data = data[:n]
	}
	n := len(data)
	digits := make([]int, n)
	starts := make([]int, n)
	total := 0
	for i, b := range data {
		digits[i] = int(b - '0')
		starts[i] = total
		total += digits[i]
	}

	// Part 1: blocks[p] is the file at p or -1; positions >= right are consumed.
	blocks := make([]int32, total)
	for i, d := range digits {
		id := int32(-1)
		if i%2 == 0 {
			id = int32(i / 2)
		}
		for p := starts[i]; p < starts[i]+d; p++ {
			blocks[p] = id
		}
	}
	var part1 int64
	left, right := 0, total
	for left < right {
		if id := blocks[left]; id >= 0 {
			part1 += int64(left) * int64(id)
		} else {
			right--
			for right > left && blocks[right] < 0 {
				right--
			}
			if right == left {
				break
			}
			part1 += int64(left) * int64(blocks[right])
		}
		left++
	}

	// Part 2: gaps are pushed in increasing start order.
	var heaps [10]minHeap
	for i := 1; i < n; i += 2 {
		if digits[i] > 0 {
			heaps[digits[i]].push(int32(starts[i]))
		}
	}
	var part2 int64
	for i := (n - 1) &^ 1; i >= 0; i -= 2 {
		length, start := digits[i], starts[i]
		best, bestK := start, 0
		for k := length; k <= 9; k++ {
			if h := heaps[k]; len(h) > 0 && int(h[0]) < best {
				best, bestK = int(h[0]), k
			}
		}
		if bestK > 0 {
			heaps[bestK].pop()
			if bestK > length {
				heaps[bestK-length].push(int32(best + length))
			}
			start = best
		}
		part2 += int64(i/2) * int64(length*start+length*(length-1)/2)
	}
	fmt.Println(part1, part2)
}
