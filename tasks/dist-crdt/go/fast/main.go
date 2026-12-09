// dist-crdt, fast: a replica keeps one sorted slice per element whose
// entries are tag*2 + removed, so a merge is one linear merge per element
// (into a reused scratch slice) and a remove sets the flag bits.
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

type replica struct {
	counter []int32
	sets    [][]int32
	seq     int32
}

var scratch []int32

// mergeSet returns the union of dst and src (equal tags OR their flags),
// reusing either dst's or the scratch backing array.
func mergeSet(dst, src []int32) []int32 {
	if len(src) == 0 {
		return dst
	}
	if len(dst) == 0 {
		return append(dst, src...)
	}
	out := scratch[:0]
	i, j := 0, 0
	for i < len(dst) && j < len(src) {
		a, b := dst[i], src[j]
		switch {
		case a>>1 < b>>1:
			out = append(out, a)
			i++
		case b>>1 < a>>1:
			out = append(out, b)
			j++
		default:
			out = append(out, a|b)
			i++
			j++
		}
	}
	out = append(out, dst[i:]...)
	out = append(out, src[j:]...)
	scratch = dst
	return out
}

func (r *replica) merge(o *replica) {
	for i, c := range o.counter {
		r.counter[i] = max(r.counter[i], c)
	}
	for e, s := range o.sets {
		r.sets[e] = mergeSet(r.sets[e], s)
	}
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
	replicas := make([]replica, n)
	for i := range replicas {
		replicas[i] = replica{counter: make([]int32, n), sets: make([][]int32, elements)}
	}
	for range ops {
		r := below(n)
		rep := &replicas[r]
		switch k := below(10); {
		case k <= 3:
			rep.counter[r] += int32(1 + below(5))
		case k <= 6:
			e := below(elements)
			rep.seq++
			entry := (int32(r)<<20 | rep.seq) << 1
			set := rep.sets[e]
			at, _ := slices.BinarySearch(set, entry)
			rep.sets[e] = slices.Insert(set, at, entry)
		case k <= 8:
			set := rep.sets[below(elements)]
			for i := range set {
				set[i] |= 1
			}
		default:
			if q := below(n); q != r {
				rep.merge(&replicas[q])
			}
		}
	}
	first := &replicas[0]
	for q := 1; q < n; q++ {
		first.merge(&replicas[q])
	}
	v := 0
	for _, c := range first.counter {
		v += int(c)
	}
	c, d := 0, 0
	for e, set := range first.sets {
		live := 0
		for _, x := range set {
			live += int(x&1 ^ 1)
		}
		if live > 0 {
			c++
			d = (d + (e+1)*live) % p
		}
	}
	fmt.Println(v%p, c, d)
}
