// render-layout, fast: structure of arrays. A node's size and position are
// [2]int32 indexed by axis (0 = x/width, 1 = y/height), so rows and columns
// share one code path along the main axis axis[v]; the children are in CSR
// form (start, kids), already ordered by id.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const p = 1000003

type tree struct {
	parent, start, kids []int32
	axis                []uint8
	pad, gap            []int32
	leaf, size          [][2]int32
}

func (t *tree) measure(v int32) {
	s, e := t.start[v], t.start[v+1]
	if s == e {
		t.size[v] = t.leaf[v]
		return
	}
	a := t.axis[v]
	var main, cross int32
	for _, c := range t.kids[s:e] {
		sc := &t.size[c]
		main += sc[a]
		cross = max(cross, sc[1-a])
	}
	pad2 := 2 * t.pad[v]
	t.size[v][a] = pad2 + main + t.gap[v]*(e-s-1)
	t.size[v][1-a] = pad2 + cross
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
	state, n, edits := uint64(nums[0]), nums[1], nums[2]
	below := func(k int) int32 {
		state = state * 48271 % 2147483647
		return int32(state % uint64(k))
	}
	t := tree{
		parent: make([]int32, n),
		start:  make([]int32, n+1),
		kids:   make([]int32, max(n-1, 0)),
		axis:   make([]uint8, n),
		pad:    make([]int32, n),
		gap:    make([]int32, n),
		leaf:   make([][2]int32, n),
		size:   make([][2]int32, n),
	}
	t.parent[0] = -1
	for i := range n {
		if i > 0 {
			t.parent[i] = below(i)
		}
		t.axis[i] = uint8(below(2))
		t.leaf[i][0] = 1 + below(100)
		t.leaf[i][1] = 1 + below(30)
		t.pad[i] = below(5)
		t.gap[i] = below(4)
	}
	// CSR: count, prefix-sum, then fill in id order so children stay sorted.
	for i := 1; i < n; i++ {
		t.start[t.parent[i]+1]++
	}
	for v := range n {
		t.start[v+1] += t.start[v]
	}
	fill := make([]int32, n)
	copy(fill, t.start[:n])
	for i := 1; i < n; i++ {
		q := t.parent[i]
		t.kids[fill[q]] = int32(i)
		fill[q]++
	}
	// Parents have smaller ids than their children: decreasing ids is bottom-up.
	for v := int32(n - 1); v >= 0; v-- {
		t.measure(v)
	}
	s := 0
	for range edits {
		v := below(n)
		if t.start[v] == t.start[v+1] {
			t.leaf[v][0] = 1 + below(100)
			t.leaf[v][1] = 1 + below(30)
		} else {
			t.gap[v] = below(4)
		}
		for u := v; u >= 0; u = t.parent[u] {
			t.measure(u)
		}
		s = (s + int(t.size[0][0])*31 + int(t.size[0][1])) % p
	}
	// Increasing ids is top-down.
	pos := make([][2]int32, n)
	for v := range n {
		a := t.axis[v]
		pad, gap := t.pad[v], t.gap[v]
		at := pos[v][a] + pad
		cross := pos[v][1-a] + pad
		for _, c := range t.kids[t.start[v]:t.start[v+1]] {
			pos[c][a] = at
			pos[c][1-a] = cross
			at += t.size[c][a] + gap
		}
	}
	d := 0
	for v := range n {
		d = (d + int(pos[v][0])*31 + int(pos[v][1])*17 + int(t.size[v][0])*7 + int(t.size[v][1])) % p
	}
	fmt.Println(s, d)
}
