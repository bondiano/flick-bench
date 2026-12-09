// aoc2024-d20, idiomatic: a map from track positions to their distance from
// the start, and a scan of the diamond around every track cell.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"
)

const minSaving = 100

type point struct{ x, y int }

func abs(v int) int {
	if v < 0 {
		return -v
	}
	return v
}

// distances walks the track from S to E and returns the distance of every
// track cell.
func distances(rows []string) map[point]int {
	var start, end point
	for y, row := range rows {
		for x, c := range row {
			switch c {
			case 'S':
				start = point{x, y}
			case 'E':
				end = point{x, y}
			}
		}
	}
	dist := map[point]int{start: 0}
	prev, cur := start, start
	for cur != end {
		for _, p := range []point{{cur.x + 1, cur.y}, {cur.x, cur.y + 1}, {cur.x - 1, cur.y}, {cur.x, cur.y - 1}} {
			if p != prev && rows[p.y][p.x] != '#' {
				dist[p] = dist[cur] + 1
				prev, cur = cur, p
				break
			}
		}
	}
	return dist
}

// shortcuts counts the shortcuts of at most radius steps that save at least
// minSaving steps.
func shortcuts(dist map[point]int, radius int) int {
	count := 0
	for a, from := range dist {
		for dy := -radius; dy <= radius; dy++ {
			rest := radius - abs(dy)
			for dx := -rest; dx <= rest; dx++ {
				if to, ok := dist[point{a.x + dx, a.y + dy}]; ok && to-from-abs(dx)-abs(dy) >= minSaving {
					count++
				}
			}
		}
	}
	return count
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	dist := distances(strings.Fields(string(data)))
	fmt.Println(shortcuts(dist, 2), shortcuts(dist, 20))
}
