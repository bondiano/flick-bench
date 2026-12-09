// aoc2024-d16, fast: flat cost arrays over states cell*4+facing and a
// hand-written binary heap of packed keys cost<<shift | state.
package main

import (
	"bytes"
	"fmt"
	"log"
	"math"
	"math/bits"
	"os"
)

const unseen = math.MaxInt32

// heap is a binary min-heap of packed keys.
type heap []uint64

func (h *heap) push(key uint64) {
	a := append(*h, key)
	i := len(a) - 1
	for i > 0 {
		parent := (i - 1) / 2
		if a[parent] <= key {
			break
		}
		a[i] = a[parent]
		i = parent
	}
	a[i] = key
	*h = a
}

func (h *heap) pop() uint64 {
	a := *h
	top, last := a[0], a[len(a)-1]
	a = a[:len(a)-1]
	n := len(a)
	i := 0
	for {
		child := 2*i + 1
		if child >= n {
			break
		}
		if child+1 < n && a[child+1] < a[child] {
			child++
		}
		if a[child] >= last {
			break
		}
		a[i] = a[child]
		i = child
	}
	if n > 0 {
		a[i] = last
	}
	*h = a
	return top
}

// search returns the cheapest cost of every state from the seeds, where a
// step moves from cell c facing d to c + steps[d].
func search(grid []byte, seeds []int, steps [4]int, h *heap) []int32 {
	states := len(grid) * 4
	shift := uint(bits.Len(uint(states - 1)))
	mask := uint64(1)<<shift - 1
	dist := make([]int32, states)
	for i := range dist {
		dist[i] = unseen
	}
	for _, s := range seeds {
		dist[s] = 0
		h.push(uint64(s))
	}
	relax := func(t int, next int32) {
		if next < dist[t] {
			dist[t] = next
			h.push(uint64(next)<<shift | uint64(t))
		}
	}
	for len(*h) > 0 {
		key := h.pop()
		cost, s := int32(key>>shift), int(key&mask)
		if cost > dist[s] {
			continue
		}
		c, d := s>>2, s&3
		if ahead := c + steps[d]; grid[ahead] != '#' {
			relax(ahead*4+d, cost+1)
		}
		relax(c*4+(d+1)&3, cost+1000)
		relax(c*4+(d+3)&3, cost+1000)
	}
	return dist
}

func main() {
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	width := bytes.IndexByte(text, '\n')
	grid := make([]byte, 0, len(text))
	for _, b := range text {
		if b != '\n' && b != '\r' {
			grid = append(grid, b)
		}
	}
	start, end := bytes.IndexByte(grid, 'S'), bytes.IndexByte(grid, 'E')
	steps := [4]int{1, width, -1, -width}
	h := &heap{}
	forward := search(grid, []int{start * 4}, steps, h)
	ends := []int{end * 4, end*4 + 1, end*4 + 2, end*4 + 3}
	backward := search(grid, ends, [4]int{-1, -width, 1, width}, h)
	best := int32(unseen)
	for _, s := range ends {
		best = min(best, forward[s])
	}
	tiles := 0
	for c := range len(grid) {
		for d := range 4 {
			f, b := forward[c*4+d], backward[c*4+d]
			if f != unseen && b != unseen && f+b == best {
				tiles++
				break
			}
		}
	}
	fmt.Println(best, tiles)
}
