// dist-gossip, fast: flat uint32 bit-mask slices allocated once, the minstd
// step by Mersenne reduction, a mask for below(16), and a running count of
// complete nodes kept by injection and delivery.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const m31 = 2147483647

func step(s uint64) uint64 {
	x := s * 48271
	r := (x & m31) + (x >> 31)
	if r >= m31 {
		r -= m31
	}
	return r
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums []int
	for _, field := range strings.Fields(string(data)) {
		n, err := strconv.Atoi(field)
		if err != nil {
			log.Fatal(err)
		}
		nums = append(nums, n)
	}
	s, nodes, fanout, rumors := uint64(nums[0]), nums[1], nums[2], nums[3]
	full := uint32(1)<<rumors - 1
	known := make([]uint32, nodes)
	incoming := make([]uint32, nodes)
	complete, messages, t := 0, 0, 0
	for {
		if t < rumors {
			k := &known[t*7919%nodes]
			was := *k
			*k |= 1 << t
			if was != full && *k == full {
				complete++
			}
		}
		for _, m := range known {
			if m == 0 {
				continue
			}
			for range fanout {
				s = step(s)
				j := s % uint64(nodes)
				s = step(s)
				if s&15 != 0 {
					incoming[j] |= m
				}
			}
			messages += fanout
		}
		for i, inc := range incoming {
			if inc != 0 {
				was := known[i]
				known[i] |= inc
				incoming[i] = 0
				if was != full && known[i] == full {
					complete++
				}
			}
		}
		t++
		if t >= rumors && complete == nodes {
			break
		}
	}
	fmt.Println(t, messages)
}
