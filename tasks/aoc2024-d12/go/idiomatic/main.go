// aoc2024-d12, idiomatic: the grid as rows, a map of visited positions and a
// flood fill with a slice as the stack.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"
)

type point struct{ x, y int }

var neighbours = [4]point{{0, -1}, {1, 0}, {0, 1}, {-1, 0}}
var diagonals = [4]point{{1, -1}, {1, 1}, {-1, 1}, {-1, -1}}

type grid struct {
	rows          []string
	width, height int
}

// at returns the letter at p, or 0 outside the grid.
func (g grid) at(p point) byte {
	if p.x < 0 || p.y < 0 || p.x >= g.width || p.y >= g.height {
		return 0
	}
	return g.rows[p.y][p.x]
}

// corners counts the region's corners on cell p: outer when both sides
// towards a diagonal leave the region, inner when both stay in it but the
// diagonal cell does not.
func (g grid) corners(p point) int {
	letter := g.at(p)
	n := 0
	for _, d := range diagonals {
		side := g.at(point{p.x + d.x, p.y}) == letter
		other := g.at(point{p.x, p.y + d.y}) == letter
		diagonal := g.at(point{p.x + d.x, p.y + d.y}) == letter
		if (!side && !other) || (side && other && !diagonal) {
			n++
		}
	}
	return n
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	rows := strings.Fields(string(data))
	g := grid{rows: rows, width: len(rows[0]), height: len(rows)}
	visited := map[point]bool{}
	price, discounted := 0, 0
	for y := range g.height {
		for x := range g.width {
			start := point{x, y}
			if visited[start] {
				continue
			}
			visited[start] = true
			letter := g.at(start)
			stack := []point{start}
			area, perimeter, sides := 0, 0, 0
			for len(stack) > 0 {
				p := stack[len(stack)-1]
				stack = stack[:len(stack)-1]
				area++
				sides += g.corners(p)
				for _, d := range neighbours {
					next := point{p.x + d.x, p.y + d.y}
					if g.at(next) != letter {
						perimeter++
					} else if !visited[next] {
						visited[next] = true
						stack = append(stack, next)
					}
				}
			}
			price += area * perimeter
			discounted += area * sides
		}
	}
	fmt.Println(price, discounted)
}
