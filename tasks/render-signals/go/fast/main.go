// render-signals, fast: forward and reverse edges in flat CSR arrays, a
// hand-written binary min-heap of ids, and per-batch stamps for "written"
// and "queued" instead of clearing.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const p = 1000003

func main() {
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums []int
	for _, w := range strings.Fields(string(text)) {
		v, err := strconv.Atoi(w)
		if err != nil {
			log.Fatal(err)
		}
		nums = append(nums, v)
	}
	seed, n, batches, batch := nums[0], nums[1], nums[2], nums[3]
	sources := n / 8
	state := seed
	below := func(k int) int32 {
		state = state * 48271 % 2147483647
		return int32(state % k)
	}
	values := make([]int32, n)
	for i := range sources {
		values[i] = below(1000)
	}
	// Derived signal j (id sources+j) reads dep[start[j]:start[j+1]].
	m := n - sources
	start := make([]int32, 1, m+1)
	dep := make([]int32, 0, 2*m)
	op := make([]int8, m)
	revStart := make([]int32, n+1)
	for i := sources; i < n; i++ {
		k := 1 + below(3)
		for range k {
			d := below(i)
			dep = append(dep, d)
			revStart[d+1]++
		}
		start = append(start, int32(len(dep)))
		op[i-sources] = int8(below(3))
	}
	eval := func(i int32) int32 {
		j := i - int32(sources)
		lo, hi := start[j], start[j+1]
		switch op[j] {
		case 0:
			sum := int32(0)
			for _, d := range dep[lo:hi] {
				sum += values[d]
			}
			return sum % 1000
		case 1:
			best := int32(0)
			for _, d := range dep[lo:hi] {
				best = max(best, values[d])
			}
			return best
		default:
			return (3*values[dep[lo]] + values[dep[hi-1]]) % 1000
		}
	}
	for i := sources; i < n; i++ {
		values[i] = eval(int32(i))
	}
	for i := range n {
		revStart[i+1] += revStart[i]
	}
	// Dependents of i: rev[revStart[i]:revStart[i+1]].
	fill := make([]int32, n)
	copy(fill, revStart[:n])
	rev := make([]int32, len(dep))
	for j := range m {
		for _, d := range dep[start[j]:start[j+1]] {
			rev[fill[d]] = int32(sources + j)
			fill[d]++
		}
	}

	written := make([]int32, sources)
	before := make([]int32, sources)
	touched := make([]int32, 0, batch)
	queued := make([]int32, n)
	heap := make([]int32, 0, n)
	push := func(x int32) {
		i := len(heap)
		heap = append(heap, x)
		for i > 0 {
			up := (i - 1) / 2
			if heap[up] <= x {
				break
			}
			heap[i] = heap[up]
			i = up
		}
		heap[i] = x
	}
	pop := func() int32 {
		top := heap[0]
		last := heap[len(heap)-1]
		heap = heap[:len(heap)-1]
		size, i := len(heap), 0
		for {
			c := 2*i + 1
			if c >= size {
				break
			}
			if c+1 < size && heap[c+1] < heap[c] {
				c++
			}
			if heap[c] >= last {
				break
			}
			heap[i] = heap[c]
			i = c
		}
		if size > 0 {
			heap[i] = last
		}
		return top
	}
	recomputed, h := 0, 0
	for b := int32(1); b <= int32(batches); b++ {
		changed := func(i int32) {
			h = (h + int(i+1)*int(values[i]+1)) % p
			for _, d := range rev[revStart[i]:revStart[i+1]] {
				if queued[d] != b {
					queued[d] = b
					push(d)
				}
			}
		}
		touched = touched[:0]
		for range batch {
			s := below(sources)
			if written[s] != b {
				written[s] = b
				before[s] = values[s]
				touched = append(touched, s)
			}
			values[s] = below(1000)
		}
		for _, s := range touched {
			if values[s] != before[s] {
				changed(s)
			}
		}
		for len(heap) > 0 {
			i := pop()
			recomputed++
			if v := eval(i); v != values[i] {
				values[i] = v
				changed(i)
			}
		}
	}
	f := 0
	for i, v := range values {
		f = (f + (i+1)*int(v)) % p
	}
	fmt.Println(recomputed, h, f)
}
