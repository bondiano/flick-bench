// mt-tiles, fast: one goroutine per worker over interleaved rows, the escape
// loop inlined on int32 with per-worker accumulators and the real parts
// precomputed once.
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

type partial struct{ s, n int32 }

func work(part *partial, cxs []int32, first, stride, height, maxiter int32) {
	var s, n int32
	for py := first; py < height; py += stride {
		cy := -6144 + py*12288/height
		for _, cx := range cxs {
			var x, y, i int32
			for ; i < maxiter; i++ {
				x2 := (x * x) >> 12
				y2 := (y * y) >> 12
				if x2+y2 > 16384 {
					break
				}
				y = ((2 * x * y) >> 12) + cy
				x = x2 - y2 + cx
			}
			s = (s + i) % p
			if i == maxiter {
				n++
			}
		}
	}
	*part = partial{s, n}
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
	var nums [3]int32
	for i, field := range strings.Fields(string(data))[:3] {
		n, err := strconv.Atoi(field)
		if err != nil {
			log.Fatal(err)
		}
		nums[i] = int32(n)
	}
	width, height, maxiter := nums[0], nums[1], nums[2]
	cxs := make([]int32, width)
	for px := range width {
		cxs[px] = -10240 + px*14336/width
	}

	partials := make([]partial, threads)
	var wg sync.WaitGroup
	for w := range partials {
		wg.Go(func() { work(&partials[w], cxs, int32(w), int32(threads), height, maxiter) })
	}
	wg.Wait()

	s, n := int32(0), int32(0)
	for _, part := range partials {
		s = (s + part.s) % p
		n += part.n
	}
	fmt.Println(s, n)
}
