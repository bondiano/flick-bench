// aoc2024-d12, fast: a flat byte grid with a border of zero bytes (stride
// W + 2), so neighbours need no bounds checks; a visited array and one
// preallocated stack.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
)

func b2i(b bool) int {
	if b {
		return 1
	}
	return 0
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	w := bytes.IndexByte(data, '\n')
	h := len(data) / (w + 1)
	stride := w + 2
	grid := make([]byte, stride*(h+2))
	for y := range h {
		copy(grid[(y+1)*stride+1:], data[y*(w+1):y*(w+1)+w])
	}
	seen := make([]bool, len(grid))
	stack := make([]int32, 0, w*h)
	price, discounted := 0, 0
	for y := 1; y <= h; y++ {
		for x := 1; x <= w; x++ {
			start := y*stride + x
			if seen[start] {
				continue
			}
			c := grid[start]
			seen[start] = true
			stack = append(stack, int32(start))
			area, perimeter, corners := 0, 0, 0
			for len(stack) > 0 {
				i := int(stack[len(stack)-1])
				stack = stack[:len(stack)-1]
				area++
				n, e, s, wst := i-stride, i+1, i+stride, i-1
				bn, be, bs, bw := grid[n] == c, grid[e] == c, grid[s] == c, grid[wst] == c
				perimeter += 4 - b2i(bn) - b2i(be) - b2i(bs) - b2i(bw)
				// A corner on each diagonal: outer when both sides towards it
				// leave the region, inner when both stay and the diagonal leaves.
				corners += b2i((!bn && !be) || (bn && be && grid[n+1] != c)) +
					b2i((!be && !bs) || (be && bs && grid[s+1] != c)) +
					b2i((!bs && !bw) || (bs && bw && grid[s-1] != c)) +
					b2i((!bw && !bn) || (bw && bn && grid[n-1] != c))
				if bn && !seen[n] {
					seen[n] = true
					stack = append(stack, int32(n))
				}
				if be && !seen[e] {
					seen[e] = true
					stack = append(stack, int32(e))
				}
				if bs && !seen[s] {
					seen[s] = true
					stack = append(stack, int32(s))
				}
				if bw && !seen[wst] {
					seen[wst] = true
					stack = append(stack, int32(wst))
				}
			}
			price += area * perimeter
			discounted += area * corners
		}
	}
	fmt.Println(price, discounted)
}
