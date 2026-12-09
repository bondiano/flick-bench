// render-signals, idiomatic: dependency and dependent slices per signal, a
// map of each batch's writes, a set of queued ids and a container/heap of ids.
package main

import (
	"container/heap"
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const p = 1000003

type rng struct{ state int }

func (r *rng) below(k int) int {
	r.state = r.state * 48271 % 2147483647
	return r.state % k
}

type derived struct {
	deps []int
	op   int
}

func (d derived) eval(values []int) int {
	switch d.op {
	case 0:
		sum := 0
		for _, j := range d.deps {
			sum += values[j]
		}
		return sum % 1000
	case 1:
		best := 0
		for _, j := range d.deps {
			best = max(best, values[j])
		}
		return best
	default:
		return (3*values[d.deps[0]] + values[d.deps[len(d.deps)-1]]) % 1000
	}
}

type idHeap []int

func (h idHeap) Len() int           { return len(h) }
func (h idHeap) Less(i, j int) bool { return h[i] < h[j] }
func (h idHeap) Swap(i, j int)      { h[i], h[j] = h[j], h[i] }
func (h *idHeap) Push(x any)        { *h = append(*h, x.(int)) }
func (h *idHeap) Pop() any {
	old := *h
	x := old[len(old)-1]
	*h = old[:len(old)-1]
	return x
}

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
	r := &rng{seed}
	values := make([]int, 0, n)
	for range sources {
		values = append(values, r.below(1000))
	}
	signals := make([]derived, 0, n-sources)
	for i := sources; i < n; i++ {
		k := 1 + r.below(3)
		deps := make([]int, k)
		for j := range deps {
			deps[j] = r.below(i)
		}
		signals = append(signals, derived{deps, r.below(3)})
	}
	dependents := make([][]int, n)
	for j, d := range signals {
		values = append(values, d.eval(values))
		for _, dep := range d.deps {
			dependents[dep] = append(dependents[dep], sources+j)
		}
	}

	recomputed, h := 0, 0
	for range batches {
		writes := map[int]int{}
		for range batch {
			s := r.below(sources)
			writes[s] = r.below(1000)
		}
		queue := &idHeap{}
		queued := map[int]bool{}
		changed := func(i int) {
			h = (h + (i+1)*(values[i]+1)) % p
			for _, d := range dependents[i] {
				if !queued[d] {
					queued[d] = true
					heap.Push(queue, d)
				}
			}
		}
		for s, v := range writes {
			if values[s] != v {
				values[s] = v
				changed(s)
			}
		}
		for queue.Len() > 0 {
			i := heap.Pop(queue).(int)
			recomputed++
			if v := signals[i-sources].eval(values); v != values[i] {
				values[i] = v
				changed(i)
			}
		}
	}
	f := 0
	for i, v := range values {
		f = (f + (i+1)*v) % p
	}
	fmt.Println(recomputed, h, f)
}
