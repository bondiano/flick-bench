// aoc2025-d04, fast: flat arrays with a border of empty cells (stride W + 2),
// so neighbours need no bounds checks; a count array and one preallocated
// queue.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
)

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	w := bytes.IndexByte(data, '\n')
	h := len(data) / (w + 1)
	stride := w + 2
	roll := make([]bool, stride*(h+2))
	for y := range h {
		for x := range w {
			roll[(y+1)*stride+x+1] = data[y*(w+1)+x] == '@'
		}
	}
	offsets := [8]int{-stride - 1, -stride, -stride + 1, -1, 1, stride - 1, stride, stride + 1}
	count := make([]uint8, len(roll))
	queue := make([]int32, 0, w*h)
	for y := 1; y <= h; y++ {
		for i := y*stride + 1; i <= y*stride+w; i++ {
			if !roll[i] {
				continue
			}
			c := uint8(0)
			for _, d := range offsets {
				if roll[i+d] {
					c++
				}
			}
			count[i] = c
			if c < 4 {
				queue = append(queue, int32(i))
			}
		}
	}
	accessible := len(queue)
	head := 0
	for head < len(queue) {
		i := int(queue[head])
		head++
		roll[i] = false
		for _, d := range offsets {
			j := i + d
			if roll[j] {
				count[j]--
				if count[j] == 3 {
					queue = append(queue, int32(j))
				}
			}
		}
	}
	fmt.Println(accessible, head)
}
