// aoc2024-d09, idiomatic: a block slice with two pointers for part 1; file
// and gap span slices with a linear search for part 2, empty gaps removed.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
	"strings"
)

const free = -1

type span struct{ start, len int }

// compactBlocks is the checksum after moving single blocks.
func compactBlocks(digits []int) int64 {
	var blocks []int
	for i, d := range digits {
		id := free
		if i%2 == 0 {
			id = i / 2
		}
		for range d {
			blocks = append(blocks, id)
		}
	}
	left, right := 0, len(blocks)-1
	for {
		for left < right && blocks[left] != free {
			left++
		}
		for left < right && blocks[right] == free {
			right--
		}
		if left >= right {
			break
		}
		blocks[left], blocks[right] = blocks[right], free
	}
	var sum int64
	for p, id := range blocks {
		if id != free {
			sum += int64(p) * int64(id)
		}
	}
	return sum
}

// compactFiles is the checksum after moving whole files.
func compactFiles(digits []int) int64 {
	var files, gaps []span
	pos := 0
	for i, d := range digits {
		if i%2 == 0 {
			files = append(files, span{pos, d})
		} else if d > 0 {
			gaps = append(gaps, span{pos, d})
		}
		pos += d
	}
	for f := len(files) - 1; f >= 0; f-- {
		file := &files[f]
		for j := 0; j < len(gaps) && gaps[j].start < file.start; j++ {
			if gaps[j].len >= file.len {
				file.start = gaps[j].start
				gaps[j].start += file.len
				gaps[j].len -= file.len
				if gaps[j].len == 0 {
					gaps = slices.Delete(gaps, j, j+1)
				}
				break
			}
		}
	}
	var sum int64
	for id, f := range files {
		for p := f.start; p < f.start+f.len; p++ {
			sum += int64(id) * int64(p)
		}
	}
	return sum
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	line := strings.TrimSpace(string(data))
	digits := make([]int, len(line))
	for i := range line {
		digits[i] = int(line[i] - '0')
	}
	fmt.Println(compactBlocks(digits), compactFiles(digits))
}
