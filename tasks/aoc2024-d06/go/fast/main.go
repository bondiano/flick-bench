// aoc2024-d06, fast: flat byte grid, direction bit sets with generation stamps.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
)

var dx = [4]int{0, 1, 0, -1}
var dy = [4]int{-1, 0, 1, 0}

type walker struct {
	grid          []byte
	width, height int
	start         int
	// stamp[i] == gen marks cell i as seen in this walk; seen[i] holds its direction bits.
	stamp []uint32
	seen  []uint8
	gen   uint32
	path  []int
}

// run walks from the start and reports whether the walk leaves the grid.
// With record set, it appends every distinct cell to w.path.
func (w *walker) run(record bool) bool {
	w.gen++
	gen := w.gen
	x, y, d := w.start%w.width, w.start/w.width, 0
	for {
		i := y*w.width + x
		if w.stamp[i] != gen {
			w.stamp[i] = gen
			w.seen[i] = 0
			if record {
				w.path = append(w.path, i)
			}
		}
		bit := uint8(1) << d
		if w.seen[i]&bit != 0 {
			return false
		}
		w.seen[i] |= bit
		nx, ny := x+dx[d], y+dy[d]
		if nx < 0 || ny < 0 || nx >= w.width || ny >= w.height {
			return true
		}
		if w.grid[ny*w.width+nx] == '#' {
			d = (d + 1) & 3
		} else {
			x, y = nx, ny
		}
	}
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	width := bytes.IndexByte(data, '\n')
	grid := make([]byte, 0, len(data))
	for _, b := range data {
		if b != '\n' && b != '\r' {
			grid = append(grid, b)
		}
	}
	w := walker{
		grid:   grid,
		width:  width,
		height: len(grid) / width,
		start:  bytes.IndexByte(grid, '^'),
		stamp:  make([]uint32, len(grid)),
		seen:   make([]uint8, len(grid)),
	}
	w.run(true)
	loops := 0
	for _, c := range w.path {
		if c == w.start {
			continue
		}
		grid[c] = '#'
		if !w.run(false) {
			loops++
		}
		grid[c] = '.'
	}
	fmt.Println(len(w.path), loops)
}
