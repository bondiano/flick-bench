// mt-histogram, idiomatic: one goroutine per worker, chunk c goes to worker
// c mod T, partial results merged after Wait.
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
	hist []int
	acc  int
}

func chunk(seed, c, perChunk int, part *partial) {
	s := 1 + (seed+c*7919)%(m-1)
	for range perChunk {
		s = s * 48271 % m
		part.hist[s%1024]++
		part.acc = (part.acc + (s%p)*(s%1009)) % p
	}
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
	seed, chunks, perChunk := nums[0], nums[1], nums[2]

	partials := make([]partial, threads)
	var wg sync.WaitGroup
	for w := range threads {
		wg.Go(func() {
			part := partial{hist: make([]int, 1024)}
			for c := w; c < chunks; c += threads {
				chunk(seed, c, perChunk, &part)
			}
			partials[w] = part
		})
	}
	wg.Wait()

	hist := make([]int, 1024)
	acc := 0
	for _, part := range partials {
		for b, n := range part.hist {
			hist[b] += n
		}
		acc = (acc + part.acc) % p
	}
	h := 0
	for b, n := range hist {
		h = (h + (n%p)*(b+1)) % p
	}
	fmt.Println(h, acc)
}
