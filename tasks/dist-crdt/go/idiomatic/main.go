// dist-crdt, idiomatic: a replica is a counter slice and two maps from
// element to a set (map[int32]struct{}) of tags; a merge unions them.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const p = 1000003

type tagSets map[int]map[int32]struct{}

type replica struct {
	counter []int
	adds    tagSets
	removed tagSets
	seq     int32
}

func (s tagSets) set(e int) map[int32]struct{} {
	set, ok := s[e]
	if !ok {
		set = make(map[int32]struct{})
		s[e] = set
	}
	return set
}

func (s tagSets) union(from tagSets) {
	for e, tags := range from {
		set := s.set(e)
		for t := range tags {
			set[t] = struct{}{}
		}
	}
}

func (r *replica) merge(o *replica) {
	for i, c := range o.counter {
		r.counter[i] = max(r.counter[i], c)
	}
	r.adds.union(o.adds)
	r.removed.union(o.removed)
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums []int
	for _, field := range strings.Fields(string(data)) {
		v, err := strconv.Atoi(field)
		if err != nil {
			log.Fatal(err)
		}
		nums = append(nums, v)
	}
	state, n, ops, elements := nums[0], nums[1], nums[2], nums[3]
	below := func(k int) int {
		state = state * 48271 % 2147483647
		return state % k
	}
	replicas := make([]*replica, n)
	for i := range replicas {
		replicas[i] = &replica{counter: make([]int, n), adds: tagSets{}, removed: tagSets{}}
	}
	for range ops {
		r := below(n)
		rep := replicas[r]
		switch k := below(10); {
		case k <= 3:
			rep.counter[r] += 1 + below(5)
		case k <= 6:
			e := below(elements)
			rep.seq++
			rep.adds.set(e)[int32(r)<<20|rep.seq] = struct{}{}
		case k <= 8:
			e := below(elements)
			if tags, ok := rep.adds[e]; ok {
				gone := rep.removed.set(e)
				for t := range tags {
					gone[t] = struct{}{}
				}
			}
		default:
			if q := below(n); q != r {
				rep.merge(replicas[q])
			}
		}
	}
	first := replicas[0]
	for _, q := range replicas[1:] {
		first.merge(q)
	}
	v := 0
	for _, c := range first.counter {
		v += c
	}
	c, d := 0, 0
	for e := range elements {
		live := 0
		for t := range first.adds[e] {
			if _, gone := first.removed[e][t]; !gone {
				live++
			}
		}
		if live > 0 {
			c++
			d = (d + (e+1)*live) % p
		}
	}
	fmt.Println(v%p, c, d)
}
