// aoc2025-d09, fast: sorted coordinate slices searched by bisection, the
// vertical edges sorted by column once, one flat slice of prefix sums.
package main

import (
	"cmp"
	"fmt"
	"log"
	"os"
	"slices"
)

// edge is a vertical edge of the polygon: its compressed column and lowest
// and highest rows.
type edge struct{ col, lo, hi int32 }

// compress returns the sorted distinct values c and c+1 of the coordinates c:
// compressed cell i is the tile range values[i] .. values[i+1]-1.
func compress(coords []int32) []int32 {
	values := make([]int32, 0, 2*len(coords))
	for _, c := range coords {
		values = append(values, c, c+1)
	}
	slices.Sort(values)
	return slices.Compact(values)
}

// index returns the position of v in the sorted slice values, which holds it.
func index(values []int32, v int32) int32 {
	i, _ := slices.BinarySearch(values, v)
	return int32(i)
}

// mark sets row over the closed runs that the edges crossing the line
// between rows t and t+1 cut from it (edges are sorted by column).
func mark(row []bool, edges []edge, t int32) {
	start := int32(-1)
	for _, e := range edges {
		if e.lo <= t && t < e.hi {
			if start < 0 {
				start = e.col
			} else {
				for i := start; i <= e.col; i++ {
					row[i] = true
				}
				start = -1
			}
		}
	}
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var px, py []int32
	var x, v int32
	for _, b := range data {
		switch {
		case b >= '0' && b <= '9':
			v = v*10 + int32(b-'0')
		case b == ',':
			x, v = v, 0
		case b == '\n':
			px = append(px, x)
			py = append(py, v)
			v = 0
		}
	}
	n := len(px)
	xs, ys := compress(px), compress(py)
	var edges []edge
	for i := range n {
		j := (i + 1) % n
		if px[i] == px[j] {
			edges = append(edges, edge{index(xs, px[i]), min(py[i], py[j]), max(py[i], py[j])})
		}
	}
	slices.SortFunc(edges, func(a, b edge) int { return cmp.Compare(a.col, b.col) })

	// sums[j*stride+i]: the inside cells in rows ..j-1 and columns ..i-1. A
	// tile of row y is inside when it is in the closure of an inside run of
	// the line just above the row or of the line just below it.
	w, stride := len(xs), len(xs)+1
	sums := make([]int32, (len(ys)+1)*stride)
	row := make([]bool, w)
	for j, y := range ys {
		clear(row)
		mark(row, edges, y)
		mark(row, edges, y-1)
		prev, base := j*stride, (j+1)*stride
		acc := int32(0)
		for i, in := range row {
			if in {
				acc++
			}
			sums[base+i+1] = sums[prev+i+1] + acc
		}
	}

	cols := make([]int32, n)
	rows := make([]int32, n)
	for k := range n {
		cols[k], rows[k] = index(xs, px[k]), index(ys, py[k])
	}
	var part1, part2 int64
	for a := range n {
		ax, ay, ac, ar := int64(px[a]), int64(py[a]), cols[a], rows[a]
		for b := a + 1; b < n; b++ {
			dx, dy := ax-int64(px[b]), ay-int64(py[b])
			if dx < 0 {
				dx = -dx
			}
			if dy < 0 {
				dy = -dy
			}
			area := (dx + 1) * (dy + 1)
			part1 = max(part1, area)
			c0, c1 := int(min(ac, cols[b])), int(max(ac, cols[b]))+1
			r0, r1 := int(min(ar, rows[b])), int(max(ar, rows[b]))+1
			lo, hi := r0*stride, r1*stride
			count := sums[hi+c1] - sums[lo+c1] - sums[hi+c0] + sums[lo+c0]
			if int(count) == (c1-c0)*(r1-r0) {
				part2 = max(part2, area)
			}
		}
	}
	fmt.Println(part1, part2)
}
