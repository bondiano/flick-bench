// render-layout, idiomatic: node structs linked by pointers, each with its own
// slice of children, and a slice of all nodes by id.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const p = 1000003

type axis int

const (
	row axis = iota
	column
)

type node struct {
	parent              *node
	axis                axis
	w, h, pad, gap      int
	children            []*node
	width, height, x, y int
}

type rng struct{ state int }

func (r *rng) below(k int) int {
	r.state = r.state * 48271 % 2147483647
	return r.state % k
}

// measure sets the size of n from its children's current sizes.
func (n *node) measure() {
	if len(n.children) == 0 {
		n.width, n.height = n.w, n.h
		return
	}
	sum, most := 0, 0
	for _, c := range n.children {
		if n.axis == row {
			sum += c.width
			most = max(most, c.height)
		} else {
			sum += c.height
			most = max(most, c.width)
		}
	}
	along := 2*n.pad + sum + n.gap*(len(n.children)-1)
	across := 2*n.pad + most
	if n.axis == row {
		n.width, n.height = along, across
	} else {
		n.width, n.height = across, along
	}
}

// place positions the children of n inside it.
func (n *node) place() {
	x, y := n.x+n.pad, n.y+n.pad
	for _, c := range n.children {
		c.x, c.y = x, y
		if n.axis == row {
			x += c.width + n.gap
		} else {
			y += c.height + n.gap
		}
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
	seed, n, edits := nums[0], nums[1], nums[2]
	r := rng{state: seed}
	nodes := make([]*node, n)
	for i := range n {
		var parent *node
		if i > 0 {
			parent = nodes[r.below(i)]
		}
		nd := &node{parent: parent, axis: axis(r.below(2))}
		nd.w = 1 + r.below(100)
		nd.h = 1 + r.below(30)
		nd.pad = r.below(5)
		nd.gap = r.below(4)
		nodes[i] = nd
		if parent != nil {
			parent.children = append(parent.children, nd)
		}
	}
	// A parent's id is below its children's: decreasing ids is bottom-up.
	for i := n - 1; i >= 0; i-- {
		nodes[i].measure()
	}
	root := nodes[0]
	s := 0
	for range edits {
		v := nodes[r.below(n)]
		if len(v.children) == 0 {
			v.w = 1 + r.below(100)
			v.h = 1 + r.below(30)
		} else {
			v.gap = r.below(4)
		}
		for u := v; u != nil; u = u.parent {
			u.measure()
		}
		s = (s + root.width*31 + root.height) % p
	}
	// Increasing ids is top-down.
	for _, nd := range nodes {
		nd.place()
	}
	d := 0
	for _, nd := range nodes {
		d = (d + nd.x*31 + nd.y*17 + nd.width*7 + nd.height) % p
	}
	fmt.Println(s, d)
}
