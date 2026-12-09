// aoc2025-d07, idiomatic: a map from beam column to its number of paths, one per row.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"
)

const P = 1000003

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	rows := strings.Fields(string(data))
	beams := map[int]int{strings.IndexByte(rows[0], 'S'): 1}
	hit := 0
	for _, row := range rows[1:] {
		next := map[int]int{}
		for x, paths := range beams {
			if row[x] == '^' {
				hit++
				next[x-1] = (next[x-1] + paths) % P
				next[x+1] = (next[x+1] + paths) % P
			} else {
				next[x] = (next[x] + paths) % P
			}
		}
		beams = next
	}
	total := 0
	for _, paths := range beams {
		total = (total + paths) % P
	}
	fmt.Println(hit, total)
}
