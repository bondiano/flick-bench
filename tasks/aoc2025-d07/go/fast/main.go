// aoc2025-d07, fast: two flat arrays of path counts, swapped between rows.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
)

const P = 1000003

// add returns a + b reduced into 1..P, for a in 0..P and b in 1..P.
func add(a, b int32) int32 {
	s := a + b
	if s > P {
		s -= P
	}
	return s
}

func main() {
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	width := bytes.IndexByte(text, '\n')
	height := len(text) / (width + 1)
	// A count is kept in 1..P (P standing for 0), so 0 marks a column without a beam.
	cur := make([]int32, width)
	next := make([]int32, width)
	cur[bytes.IndexByte(text[:width], 'S')] = 1
	hit := 0
	for y := 1; y < height; y++ {
		row := text[y*(width+1):][:width]
		for x, n := range cur {
			if n == 0 {
				continue
			}
			cur[x] = 0
			if row[x] == '^' {
				hit++
				next[x-1] = add(next[x-1], n)
				next[x+1] = add(next[x+1], n)
			} else {
				next[x] = add(next[x], n)
			}
		}
		cur, next = next, cur
	}
	total := int32(0)
	for _, n := range cur {
		total = (total + n) % P
	}
	fmt.Println(hit, total)
}
