// mt-pipeline, fast: the idiomatic pipeline with batches of 256 values per
// message (workers rewrite a batch in place and pass it on), the Mersenne
// reduction for the minstd step and a mask for mod 1024.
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
	m     = 2147483647
	p     = 1000003
	batch = 256
)

func step(s uint64) uint64 {
	x := s * 48271
	r := (x & m) + (x >> 31)
	if r >= m {
		r -= m
	}
	return r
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
	var nums []int
	for _, field := range strings.Fields(string(data)) {
		n, err := strconv.Atoi(field)
		if err != nil {
			log.Fatal(err)
		}
		nums = append(nums, n)
	}
	seed, items, capacity := uint64(nums[0]), nums[1], nums[2]

	a := make(chan []uint64, capacity)
	b := make(chan []uint64, capacity)
	go func() {
		s := seed
		for left := items; left > 0; left -= batch {
			vs := make([]uint64, min(left, batch))
			for i := range vs {
				s = step(s)
				vs[i] = s
			}
			a <- vs
		}
		close(a)
	}()
	var wg sync.WaitGroup
	for range threads {
		wg.Go(func() {
			for vs := range a {
				for i, w := range vs {
					for range 32 {
						w = step(w)
					}
					vs[i] = w
				}
				b <- vs
			}
		})
	}
	go func() {
		wg.Wait()
		close(b)
	}()

	var hist [1024]uint64
	var acc uint64
	for ws := range b {
		for _, w := range ws {
			hist[w&1023]++
			acc = (acc + (w%p)*(w%1009)) % p
		}
	}
	var h uint64
	for i, n := range hist {
		h = (h + (n%p)*uint64(i+1)) % p
	}
	fmt.Println(h, acc)
}
