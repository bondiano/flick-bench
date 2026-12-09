// render-keyed-diff, fast: rows are dense ids; labels, versions and old
// positions live in slices indexed by id with generation stamps, buffers are
// reused, and an update bumps a version instead of comparing strings.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

var (
	adj = [20]string{
		"quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
		"jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
	}
	colour = [10]string{"red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey"}
	noun   = [12]string{
		"table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
		"candle", "harbor",
	}
)

const p = 1000003

type store struct {
	state   uint64
	labels  []string
	version []uint32
}

func (s *store) below(k int) int {
	s.state = s.state * 48271 % 2147483647
	return int(s.state % uint64(k))
}

func (s *store) newRow() int32 {
	a := s.below(20)
	c := s.below(10)
	n := s.below(12)
	s.labels = append(s.labels, adj[a]+" "+colour[c]+" "+noun[n])
	s.version = append(s.version, 0)
	return int32(len(s.labels) - 1)
}

type differ struct {
	gen                                    uint32
	oldStamp, newStamp, oldPos, oldVersion []uint32
	kept, tails                            []uint32
	inserted, removed, updated, moved      int
}

// ensure makes every id-indexed slice cover ids below size.
func (d *differ) ensure(size int) {
	for _, v := range [...]*[]uint32{&d.oldStamp, &d.newStamp, &d.oldPos, &d.oldVersion} {
		if len(*v) < size {
			*v = append(*v, make([]uint32, size-len(*v))...)
		}
	}
}

func (d *differ) snapshot(old []int32, st *store) {
	d.gen++
	d.ensure(len(st.labels))
	for i, id := range old {
		d.oldStamp[id] = d.gen
		d.oldPos[id] = uint32(i)
		d.oldVersion[id] = st.version[id]
	}
}

func (d *differ) diff(old, next []int32, st *store) {
	g := d.gen
	d.ensure(len(st.labels))
	for _, id := range next {
		d.newStamp[id] = g
	}
	for _, id := range old {
		if d.newStamp[id] != g {
			d.removed++
		}
	}
	d.kept = d.kept[:0]
	for _, id := range next {
		if d.oldStamp[id] != g {
			d.inserted++
			continue
		}
		if d.oldVersion[id] != st.version[id] {
			d.updated++
		}
		d.kept = append(d.kept, d.oldPos[id])
	}
	d.tails = d.tails[:0]
	for _, v := range d.kept {
		lo, hi := 0, len(d.tails)
		for lo < hi {
			mid := int(uint(lo+hi) >> 1)
			if d.tails[mid] < v {
				lo = mid + 1
			} else {
				hi = mid
			}
		}
		if lo == len(d.tails) {
			d.tails = append(d.tails, v)
		} else {
			d.tails[lo] = v
		}
	}
	d.moved += len(d.kept) - len(d.tails)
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
	seed, n, rounds := nums[0], nums[1], nums[2]
	// Ids start at 1: slot 0 is a placeholder.
	st := store{state: uint64(seed), labels: []string{""}, version: []uint32{0}}
	var d differ
	list := make([]int32, 0, 2*n+16)
	old := make([]int32, 0, 2*n+16)
	for range rounds {
		for k := range 8 {
			old = append(old[:0], list...)
			d.snapshot(old, &st)
			switch k {
			case 0:
				list = list[:0]
				for range n {
					list = append(list, st.newRow())
				}
			case 1:
				for i := 0; i < len(list); i += 10 {
					id := list[i]
					st.labels[id] += " !!!"
					st.version[id]++
				}
			case 2:
				if len(list) >= 4 {
					last := len(list) - 2
					list[1], list[last] = list[last], list[1]
				}
			case 3:
				if len(list) > 0 {
					i := st.below(len(list))
					list = slices.Delete(list, i, i+1)
				}
			case 4:
				for range n {
					list = append(list, st.newRow())
				}
			case 5:
				labels := st.labels
				slices.SortStableFunc(list, func(a, b int32) int { return strings.Compare(labels[a], labels[b]) })
			case 6:
				list = slices.DeleteFunc(list, func(id int32) bool { return id%3 == 0 })
				for range 10 {
					i := st.below(len(list) + 1)
					list = slices.Insert(list, i, st.newRow())
				}
			case 7:
				if len(list) > 2*n {
					copy(list, list[len(list)-n:])
					list = list[:n]
				}
			}
			d.diff(old, list, &st)
		}
	}
	h := 0
	for _, id := range list {
		h = (h*31 + int(id)%p) % p
		label := st.labels[id]
		for i := 0; i < len(label); i++ {
			h = (h*31 + int(label[i])) % p
		}
	}
	fmt.Println(d.inserted, d.removed, d.updated, d.moved, h)
}
