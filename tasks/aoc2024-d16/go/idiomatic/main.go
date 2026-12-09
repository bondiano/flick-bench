// aoc2024-d16, idiomatic: container/heap of (cost, state) and maps of states to costs.
package main

import (
	"container/heap"
	"fmt"
	"log"
	"os"
	"strings"
)

type point struct{ x, y int }

type state struct {
	p   point
	dir int
}

// East, south, west, north: turning right adds 1.
var dirs = [4]point{{1, 0}, {0, 1}, {-1, 0}, {0, -1}}

type item struct {
	cost int
	s    state
}

type queue []item

func (q queue) Len() int           { return len(q) }
func (q queue) Less(i, j int) bool { return q[i].cost < q[j].cost }
func (q queue) Swap(i, j int)      { q[i], q[j] = q[j], q[i] }
func (q *queue) Push(x any)        { *q = append(*q, x.(item)) }
func (q *queue) Pop() any {
	old := *q
	it := old[len(old)-1]
	*q = old[:len(old)-1]
	return it
}

type grid []string

func (g grid) find(c byte) point {
	for y, line := range g {
		if x := strings.IndexByte(line, c); x >= 0 {
			return point{x, y}
		}
	}
	log.Fatalf("no %c in the grid", c)
	return point{}
}

// search returns the cheapest cost of every reachable state from the seeds;
// sign is 1 for steps forward and -1 for steps backward.
func (g grid) search(seeds []state, sign int) map[state]int {
	dist := map[state]int{}
	q := &queue{}
	for _, s := range seeds {
		dist[s] = 0
		heap.Push(q, item{0, s})
	}
	relax := func(s state, cost int) {
		if old, ok := dist[s]; !ok || cost < old {
			dist[s] = cost
			heap.Push(q, item{cost, s})
		}
	}
	for q.Len() > 0 {
		it := heap.Pop(q).(item)
		if it.cost > dist[it.s] {
			continue
		}
		s := it.s
		relax(state{s.p, (s.dir + 1) % 4}, it.cost+1000)
		relax(state{s.p, (s.dir + 3) % 4}, it.cost+1000)
		next := point{s.p.x + sign*dirs[s.dir].x, s.p.y + sign*dirs[s.dir].y}
		if g[next.y][next.x] != '#' {
			relax(state{next, s.dir}, it.cost+1)
		}
	}
	return dist
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	g := grid(strings.Fields(string(data)))
	start, end := g.find('S'), g.find('E')
	forward := g.search([]state{{start, 0}}, 1)
	var ends []state
	for d := range 4 {
		ends = append(ends, state{end, d})
	}
	backward := g.search(ends, -1)
	best := -1
	for _, s := range ends {
		if f, ok := forward[s]; ok && (best < 0 || f < best) {
			best = f
		}
	}
	tiles := map[point]bool{}
	for s, f := range forward {
		if b, ok := backward[s]; ok && f+b == best {
			tiles[s.p] = true
		}
	}
	fmt.Println(best, len(tiles))
}
