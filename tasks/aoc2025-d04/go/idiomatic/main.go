// aoc2025-d04, idiomatic: a set of roll positions, a map of neighbour counts
// and a slice as the queue.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"
)

type point struct{ x, y int }

var offsets = [8]point{{-1, -1}, {0, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {0, 1}, {1, 1}}

// near returns the rolls around p.
func near(rolls map[point]bool, p point) []point {
	var out []point
	for _, d := range offsets {
		n := point{p.x + d.x, p.y + d.y}
		if rolls[n] {
			out = append(out, n)
		}
	}
	return out
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	rolls := map[point]bool{}
	for y, row := range strings.Fields(string(data)) {
		for x, c := range row {
			if c == '@' {
				rolls[point{x, y}] = true
			}
		}
	}
	counts := map[point]int{}
	var queue []point
	for p := range rolls {
		counts[p] = len(near(rolls, p))
		if counts[p] < 4 {
			queue = append(queue, p)
		}
	}
	accessible := len(queue)
	removed := 0
	for len(queue) > 0 {
		p := queue[0]
		queue = queue[1:]
		delete(rolls, p)
		removed++
		for _, n := range near(rolls, p) {
			counts[n]--
			if counts[n] == 3 {
				queue = append(queue, n)
			}
		}
	}
	fmt.Println(accessible, removed)
}
