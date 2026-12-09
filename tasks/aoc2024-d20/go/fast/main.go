// aoc2024-d20, fast: distances in a flat array with a margin of wall cells
// around the grid, scanned with precomputed diamond offsets.
package main

import (
	"bytes"
	"fmt"
	"log"
	"math"
	"os"
)

const (
	minSaving = 100
	// margin is the largest shortcut radius: no diamond leaves the array.
	margin = 20
	wall   = -1
	unseen = math.MaxInt32
)

type offset struct{ delta, dist int32 }

func abs(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

// diamond returns the index offsets dy*width+dx of the diamond of radius,
// with their distances.
func diamond(radius, width int) []offset {
	cells := make([]offset, 0, 2*radius*radius+2*radius+1)
	for dy := -radius; dy <= radius; dy++ {
		rest := radius - abs(dy)
		for dx := -rest; dx <= rest; dx++ {
			cells = append(cells, offset{int32(dy*width + dx), int32(abs(dx) + abs(dy))})
		}
	}
	return cells
}

// shortcuts counts the shortcuts of at most radius steps that save at least
// minSaving steps; walls hold -1, so they never save enough.
func shortcuts(dist []int32, track []int32, radius, width int) int {
	offsets := diamond(radius, width)
	count := 0
	for _, a := range track {
		from := dist[a] + minSaving
		for _, o := range offsets {
			if dist[a+o.delta]-o.dist >= from {
				count++
			}
		}
	}
	return count
}

func main() {
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	n := bytes.IndexByte(text, '\n')
	rows := len(text) / (n + 1)
	width := n + 2*margin
	dist := make([]int32, width*(rows+2*margin))
	for i := range dist {
		dist[i] = wall
	}
	var start, end int
	for y := range rows {
		for x := range n {
			i := (y+margin)*width + x + margin
			switch text[y*(n+1)+x] {
			case '#':
				continue
			case 'S':
				start = i
			case 'E':
				end = i
			}
			dist[i] = unseen
		}
	}
	steps := [4]int{1, width, -1, -width}
	track := make([]int32, 0, rows*n/2)
	cur := start
	dist[cur] = 0
	track = append(track, int32(cur))
	for cur != end {
		for _, s := range steps {
			if next := cur + s; dist[next] == unseen {
				dist[next] = dist[cur] + 1
				cur = next
				break
			}
		}
		track = append(track, int32(cur))
	}
	fmt.Println(shortcuts(dist, track, 2, width), shortcuts(dist, track, 20, width))
}
