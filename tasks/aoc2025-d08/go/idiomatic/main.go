// aoc2025-d08, idiomatic: pairs as structs sorted by (distance, i, j) with
// slices.SortFunc, then a union-find with path compression and union by size.
package main

import (
	"cmp"
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

type point struct{ x, y, z int64 }

type pair struct {
	dist int64
	i, j int
}

type circuits struct {
	parent, size []int
	count        int
}

func newCircuits(n int) *circuits {
	c := &circuits{parent: make([]int, n), size: make([]int, n), count: n}
	for i := range c.parent {
		c.parent[i] = i
		c.size[i] = 1
	}
	return c
}

func (c *circuits) find(i int) int {
	if c.parent[i] != i {
		c.parent[i] = c.find(c.parent[i])
	}
	return c.parent[i]
}

// union joins the circuits of a and b and reports whether they were different.
func (c *circuits) union(a, b int) bool {
	a, b = c.find(a), c.find(b)
	if a == b {
		return false
	}
	if c.size[a] < c.size[b] {
		a, b = b, a
	}
	c.parent[b] = a
	c.size[a] += c.size[b]
	c.count--
	return true
}

// top3 is the product of the sizes of the three largest circuits.
func (c *circuits) top3() int {
	var sizes []int
	for i, p := range c.parent {
		if p == i {
			sizes = append(sizes, c.size[i])
		}
	}
	slices.SortFunc(sizes, func(a, b int) int { return cmp.Compare(b, a) })
	return sizes[0] * sizes[1] * sizes[2]
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var boxes []point
	for _, line := range strings.Fields(string(data)) {
		var v [3]int64
		for k, s := range strings.Split(line, ",") {
			if v[k], err = strconv.ParseInt(s, 10, 64); err != nil {
				log.Fatal(err)
			}
		}
		boxes = append(boxes, point{v[0], v[1], v[2]})
	}
	n := len(boxes)
	pairs := make([]pair, 0, n*(n-1)/2)
	for i, a := range boxes {
		for j := i + 1; j < n; j++ {
			b := boxes[j]
			dx, dy, dz := a.x-b.x, a.y-b.y, a.z-b.z
			pairs = append(pairs, pair{dx*dx + dy*dy + dz*dz, i, j})
		}
	}
	slices.SortFunc(pairs, func(a, b pair) int {
		return cmp.Or(cmp.Compare(a.dist, b.dist), cmp.Compare(a.i, b.i), cmp.Compare(a.j, b.j))
	})
	c := newCircuits(n)
	part1, part2 := 0, int64(0)
	for k, p := range pairs {
		if k == n {
			part1 = c.top3()
		}
		if c.union(p.i, p.j) && c.count == 1 {
			part2 = boxes[p.i].x * boxes[p.j].x
			break
		}
	}
	fmt.Println(part1, part2)
}
