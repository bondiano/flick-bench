// render-table, fast: rows in flat column slices; one pass per query keeps the
// best k in a bounded max-heap of packed cost<<32|id keys, adds into 16
// per-category accumulators and sorts only the k kept keys at the end.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

const p = 1000003

// siftDown restores the max-heap order of h below index i.
func siftDown(h []uint64, i int) {
	for {
		l := 2*i + 1
		if l >= len(h) {
			return
		}
		if r := l + 1; r < len(h) && h[r] > h[l] {
			l = r
		}
		if h[l] <= h[i] {
			return
		}
		h[i], h[l] = h[l], h[i]
		i = l
	}
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums [3]int
	for i, field := range strings.Fields(string(data))[:3] {
		if nums[i], err = strconv.Atoi(field); err != nil {
			log.Fatal(err)
		}
	}
	state := uint64(nums[0])
	below := func(k uint32) uint32 {
		state = state * 48271 % 2147483647
		return uint32(state % uint64(k))
	}
	n := nums[1]
	category := make([]uint32, n)
	price := make([]uint32, n)
	qty := make([]uint32, n)
	day := make([]uint32, n)
	for i := range n {
		category[i] = below(16)
		price[i] = 1 + below(100000)
		qty[i] = below(100)
		day[i] = below(365)
	}
	// Sort costs, smaller first: descending price, descending qty, ascending day.
	costs := [3][]uint32{make([]uint32, n), make([]uint32, n), day}
	for i := range n {
		costs[0][i] = 100000 - price[i]
		costs[1][i] = 99 - qty[i]
	}
	heap := make([]uint64, 0, 64)
	a, b := uint64(0), uint64(0)
	for range nums[2] {
		mask := 1 + below(65535)
		lo := below(365)
		hi := lo + below(365-lo)
		k := int(1 + below(50))
		cost := costs[below(3)]
		var acc [16]uint64
		heap = heap[:0]
		for i, c := range category {
			d := day[i]
			if mask>>c&1 == 0 || d < lo || d > hi {
				continue
			}
			acc[c] += uint64(price[i]) * uint64(qty[i])
			x := uint64(cost[i])<<32 | uint64(i)
			if len(heap) < k {
				// Sift up.
				heap = append(heap, x)
				for j := len(heap) - 1; j > 0 && heap[(j-1)/2] < heap[j]; j = (j - 1) / 2 {
					heap[j], heap[(j-1)/2] = heap[(j-1)/2], heap[j]
				}
			} else if x < heap[0] {
				heap[0] = x
				siftDown(heap, 0)
			}
		}
		slices.Sort(heap)
		for j, x := range heap {
			a = (a + uint64(j+1)*(x&0xffffffff+1)) % p
		}
		for c, s := range acc {
			b = (b + uint64(c+1)*(s%p)) % p
		}
	}
	fmt.Println(a, b)
}
