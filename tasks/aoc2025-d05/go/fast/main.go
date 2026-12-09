// aoc2025-d05, fast: starts and ends in two int64 slices, each sorted in
// place; a sweep writes the merged ranges over their fronts; ids are parsed
// from the bytes and binary-searched without allocation.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
	"slices"
)

func main() {
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	split := bytes.Index(text, []byte("\n\n"))
	count := bytes.Count(text[:split+1], []byte{'\n'})
	starts := make([]int64, 0, count)
	ends := make([]int64, 0, count)
	var n int64
	for _, b := range text[:split+1] {
		switch b {
		case '-':
			starts = append(starts, n)
			n = 0
		case '\n':
			ends = append(ends, n)
			n = 0
		default:
			n = n*10 + int64(b-'0')
		}
	}
	slices.Sort(starts)
	slices.Sort(ends)
	// The k-th smallest start never exceeds the k-th smallest end, so a
	// merged range ends at end k - 1 exactly when start k lies past it.
	m := 0
	for k := 1; k < count; k++ {
		if starts[k] > ends[k-1] {
			ends[m] = ends[k-1]
			m++
			starts[m] = starts[k]
		}
	}
	ends[m] = ends[count-1]
	m++
	fresh := 0
	var id int64
	for _, b := range text[split+2:] {
		if b != '\n' {
			id = id*10 + int64(b-'0')
			continue
		}
		// lo becomes the number of merged ranges starting at or before id.
		lo, hi := 0, m
		for lo < hi {
			mid := (lo + hi) >> 1
			if starts[mid] <= id {
				lo = mid + 1
			} else {
				hi = mid
			}
		}
		if lo > 0 && id <= ends[lo-1] {
			fresh++
		}
		id = 0
	}
	var total int64
	for i := range m {
		total += ends[i] - starts[i] + 1
	}
	fmt.Println(fresh, total)
}
