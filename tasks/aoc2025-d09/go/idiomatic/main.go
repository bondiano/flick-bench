// aoc2025-d09, idiomatic: compressed coordinates with a map from coordinate
// to index, cell flags and prefix sums as slices of rows, and every pair of
// red tiles.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

type point struct{ x, y int }

// edge is a vertical edge of the polygon: its column and lowest and highest rows.
type edge struct{ x, lo, hi int }

// compress returns the sorted distinct values c and c+1 of the coordinates c
// and the index of each: compressed cell i is the tile range
// values[i] .. values[i+1]-1.
func compress(coords []int) ([]int, map[int]int) {
	var values []int
	for _, c := range coords {
		values = append(values, c, c+1)
	}
	slices.Sort(values)
	values = slices.Compact(values)
	index := make(map[int]int, len(values))
	for i, c := range values {
		index[c] = i
	}
	return values, index
}

func abs(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var red []point
	var cx, cy []int
	for _, line := range strings.Fields(string(data)) {
		xs, ys, _ := strings.Cut(line, ",")
		x, err1 := strconv.Atoi(xs)
		y, err2 := strconv.Atoi(ys)
		if err1 != nil || err2 != nil {
			log.Fatalf("bad line %q", line)
		}
		red = append(red, point{x, y})
		cx = append(cx, x)
		cy = append(cy, y)
	}
	n := len(red)
	xs, xIndex := compress(cx)
	ys, yIndex := compress(cy)
	var edges []edge
	for i, a := range red {
		if b := red[(i+1)%n]; a.x == b.x {
			edges = append(edges, edge{a.x, min(a.y, b.y), max(a.y, b.y)})
		}
	}

	// A tile of row y is in the polygon when it is in the closure of an
	// inside run of the line just above the row or of the line just below it.
	inside := make([][]bool, len(ys))
	for j, y := range ys {
		inside[j] = make([]bool, len(xs))
		for _, above := range []bool{true, false} {
			var cuts []int
			for _, e := range edges {
				if above && e.lo <= y && y < e.hi || !above && e.lo < y && y <= e.hi {
					cuts = append(cuts, e.x)
				}
			}
			slices.Sort(cuts)
			for k := 0; k+1 < len(cuts); k += 2 {
				for i := xIndex[cuts[k]]; i <= xIndex[cuts[k+1]]; i++ {
					inside[j][i] = true
				}
			}
		}
	}

	// sums[j][i]: the inside cells in rows ..j-1 and columns ..i-1.
	sums := make([][]int, len(ys)+1)
	sums[0] = make([]int, len(xs)+1)
	for j, row := range inside {
		sums[j+1] = make([]int, len(xs)+1)
		for i, in := range row {
			sums[j+1][i+1] = sums[j][i+1] + sums[j+1][i] - sums[j][i]
			if in {
				sums[j+1][i+1]++
			}
		}
	}
	cols := make([]int, n)
	rows := make([]int, n)
	for k, p := range red {
		cols[k], rows[k] = xIndex[p.x], yIndex[p.y]
	}
	filled := func(a, b int) bool {
		x0, x1 := min(cols[a], cols[b]), max(cols[a], cols[b])+1
		y0, y1 := min(rows[a], rows[b]), max(rows[a], rows[b])+1
		count := sums[y1][x1] - sums[y0][x1] - sums[y1][x0] + sums[y0][x0]
		return count == (x1-x0)*(y1-y0)
	}

	part1, part2 := 0, 0
	for a := range n {
		for b := a + 1; b < n; b++ {
			p, q := red[a], red[b]
			area := (abs(p.x-q.x) + 1) * (abs(p.y-q.y) + 1)
			part1 = max(part1, area)
			if filled(a, b) {
				part2 = max(part2, area)
			}
		}
	}
	fmt.Println(part1, part2)
}
