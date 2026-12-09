// mt-histogram, fast: preallocated per-worker fixed arrays, Mersenne reduction
// for the minstd step and a mask for mod 1024.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
	"sync"
)

const (
	m = 2147483647
	p = 1000003
)

type partial struct {
	hist [1024]uint64
	acc  uint64
}

func step(s uint64) uint64 {
	x := s * 48271
	r := (x & m) + (x >> 31)
	if r >= m {
		r -= m
	}
	return r
}

func work(part *partial, seed uint64, first, chunks, stride, perChunk int) {
	hist := &part.hist
	acc := uint64(0)
	for c := first; c < chunks; c += stride {
		s := 1 + (seed+uint64(c)*7919)%(m-1)
		for range perChunk {
			s = step(s)
			hist[s&1023]++
			acc = (acc + (s%p)*(s%1009)) % p
		}
	}
	part.acc = acc
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	threads := 1
	if len(os.Args) > 2 {
		if threads, err = strconv.Atoi(os.Args[2]); err != nil {
			log.Fatal(err)
		}
	}
	var nums [3]int
	for i, field := range strings.Fields(string(data))[:3] {
		if nums[i], err = strconv.Atoi(field); err != nil {
			log.Fatal(err)
		}
	}
	seed, chunks, perChunk := uint64(nums[0]), nums[1], nums[2]

	partials := make([]partial, threads)
	var wg sync.WaitGroup
	for w := range partials {
		wg.Go(func() { work(&partials[w], seed, w, chunks, threads, perChunk) })
	}
	wg.Wait()

	var hist [1024]uint64
	acc := uint64(0)
	for i := range partials {
		for b, n := range partials[i].hist {
			hist[b] += n
		}
		acc = (acc + partials[i].acc) % p
	}
	h := uint64(0)
	for b, n := range hist {
		h = (h + (n%p)*uint64(b+1)) % p
	}
	fmt.Println(h, acc)
}
