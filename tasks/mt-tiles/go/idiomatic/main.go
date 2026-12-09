// mt-tiles, idiomatic: one goroutine per worker, row py goes to worker py mod T,
// an escape function per pixel, partial (S, N) combined after Wait.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
	"sync"
)

const p = 1000003

type partial struct{ s, n int }

// escape is the escape count of the fixed-point point (cx, cy).
func escape(cx, cy, maxiter int) int {
	x, y := 0, 0
	for i := range maxiter {
		x2, y2 := (x*x)>>12, (y*y)>>12
		if x2+y2 > 16384 {
			return i
		}
		x, y = x2-y2+cx, ((2*x*y)>>12)+cy
	}
	return maxiter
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
	width, height, maxiter := nums[0], nums[1], nums[2]

	partials := make([]partial, threads)
	var wg sync.WaitGroup
	for w := range threads {
		wg.Go(func() {
			var part partial
			for py := w; py < height; py += threads {
				cy := -6144 + py*12288/height
				for px := range width {
					count := escape(-10240+px*14336/width, cy, maxiter)
					part.s = (part.s + count) % p
					if count == maxiter {
						part.n++
					}
				}
			}
			partials[w] = part
		})
	}
	wg.Wait()

	s, n := 0, 0
	for _, part := range partials {
		s = (s + part.s) % p
		n += part.n
	}
	fmt.Println(s, n)
}
