// mt-pipeline, idiomatic: buffered channels of capacity values, one
// goroutine per stage and per worker; one message per value.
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

func next(s int) int {
	return s * 48271 % m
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
	seed, items, capacity := nums[0], nums[1], nums[2]

	a := make(chan int, capacity)
	b := make(chan int, capacity)
	go func() {
		s := seed
		for range items {
			s = next(s)
			a <- s
		}
		close(a)
	}()
	var wg sync.WaitGroup
	for range threads {
		wg.Go(func() {
			for v := range a {
				for range 32 {
					v = next(v)
				}
				b <- v
			}
		})
	}
	go func() {
		wg.Wait()
		close(b)
	}()

	hist := make([]int, 1024)
	acc := 0
	for w := range b {
		hist[w%1024]++
		acc = (acc + (w%p)*(w%1009)) % p
	}
	h := 0
	for i, n := range hist {
		h = (h + (n%p)*(i+1)) % p
	}
	fmt.Println(h, acc)
}
