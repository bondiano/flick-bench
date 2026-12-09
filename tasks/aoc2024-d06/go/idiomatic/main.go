// aoc2024-d06, idiomatic: maps of positions and (position, direction) states.
package main

import (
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

var dirs = [4]point{{0, -1}, {1, 0}, {0, 1}, {-1, 0}}

// noObstacle is never inside the grid.
var noObstacle = point{-1, -1}

type grid struct {
	cells         []string
	width, height int
}

func (g grid) inside(p point) bool {
	return p.x >= 0 && p.y >= 0 && p.x < g.width && p.y < g.height
}

func (g grid) blocked(p, extra point) bool {
	return p == extra || g.cells[p.y][p.x] == '#'
}

// walk returns the cells visited and whether the walk leaves the grid.
func (g grid) walk(start, extra point) (map[point]bool, bool) {
	pos, dir := start, 0
	visited := map[point]bool{}
	states := map[state]bool{}
	for {
		visited[pos] = true
		s := state{pos, dir}
		if states[s] {
			return visited, false
		}
		states[s] = true
		next := point{pos.x + dirs[dir].x, pos.y + dirs[dir].y}
		if !g.inside(next) {
			return visited, true
		}
		if g.blocked(next, extra) {
			dir = (dir + 1) % 4
		} else {
			pos = next
		}
	}
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	cells := strings.Fields(string(data))
	g := grid{cells: cells, width: len(cells[0]), height: len(cells)}
	var start point
	for y, line := range cells {
		if x := strings.IndexByte(line, '^'); x >= 0 {
			start = point{x, y}
			break
		}
	}
	path, _ := g.walk(start, noObstacle)
	loops := 0
	for cell := range path {
		if cell == start {
			continue
		}
		if _, leaves := g.walk(start, cell); !leaves {
			loops++
		}
	}
	fmt.Println(len(path), loops)
}
