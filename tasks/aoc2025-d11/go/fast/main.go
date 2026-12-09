// aoc2025-d11, fast: names packed to 0..17575, outputs in compressed sparse
// rows, Kahn's queue and path counts in flat arrays.
package main

import (
	"fmt"
	"os"
)

const (
	p     = 1000003
	codes = 26 * 26 * 26
)

// code is the code of the three-letter name at b[i:i+3].
func code(b []byte, i int) int {
	return (int(b[i]-'a')*26+int(b[i+1]-'a'))*26 + int(b[i+2]-'a')
}

func main() {
	b, err := os.ReadFile(os.Args[1])
	if err != nil {
		panic(err)
	}
	// first pass: out-degrees and in-degrees; a line is `abc: def ghi\n`
	start := make([]int32, codes+1)
	indeg := make([]int32, codes)
	sources := make([]int32, 0, len(b)/8)
	for i := 0; i < len(b); {
		from := code(b, i)
		sources = append(sources, int32(from))
		for i += 4; b[i] == ' '; i += 4 {
			start[from+1]++
			indeg[code(b, i+1)]++
		}
		i++
	}
	for c := 0; c < codes; c++ {
		start[c+1] += start[c]
	}
	// second pass: targets, each line's in its own row
	targets := make([]int32, start[codes])
	fill := make([]int32, codes)
	copy(fill, start[:codes])
	for i := 0; i < len(b); {
		from := code(b, i)
		for i += 4; b[i] == ' '; i += 4 {
			targets[fill[from]] = int32(code(b, i+1))
			fill[from]++
		}
		i++
	}
	// Kahn: every device with a line or as a target; out has no line but is a target
	order := make([]int32, 0, len(sources)+1)
	for _, s := range sources {
		if indeg[s] == 0 {
			order = append(order, s)
		}
	}
	for head := 0; head < len(order); head++ {
		u := order[head]
		for _, v := range targets[start[u]:start[u+1]] {
			indeg[v]--
			if indeg[v] == 0 {
				order = append(order, v)
			}
		}
	}
	name := func(s string) int { return code([]byte(s), 0) }
	dac, fft := int32(name("dac")), int32(name("fft"))
	paths := make([]int32, codes)
	states := make([]int32, codes*4)
	paths[name("you")] = 1
	states[name("svr")*4] = 1
	for _, u := range order {
		here := paths[u]
		from := states[u*4 : u*4+4]
		for _, v := range targets[start[u]:start[u+1]] {
			paths[v] = (paths[v] + here) % p
			bit := int32(0)
			if v == dac {
				bit = 1
			} else if v == fft {
				bit = 2
			}
			for seen := int32(0); seen < 4; seen++ {
				slot := v*4 + (seen | bit)
				states[slot] = (states[slot] + from[seen]) % p
			}
		}
	}
	out := name("out")
	fmt.Println(paths[out], states[out*4+3])
}
