// dist-gossip, idiomatic: each node's knowledge is a set of rumor ids
// (map[int]struct{}); the deliveries of a round collect in a map from node to
// set and are merged once the round's sends are done.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

type set = map[int]struct{}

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
	state, nodes, fanout, rumors := nums[0], nums[1], nums[2], nums[3]
	below := func(k int) int {
		state = state * 48271 % 2147483647
		return state % k
	}
	known := make([]set, nodes)
	for i := range known {
		known[i] = set{}
	}
	messages, t := 0, 0
	for {
		if t < rumors {
			known[t*7919%nodes][t] = struct{}{}
		}
		incoming := map[int]set{}
		for _, m := range known {
			if len(m) == 0 {
				continue
			}
			for range fanout {
				j := below(nodes)
				lost := below(16) == 0
				messages++
				if !lost {
					if incoming[j] == nil {
						incoming[j] = set{}
					}
					for r := range m {
						incoming[j][r] = struct{}{}
					}
				}
			}
		}
		for j, got := range incoming {
			for r := range got {
				known[j][r] = struct{}{}
			}
		}
		t++
		if t >= rumors && allKnow(known, rumors) {
			break
		}
	}
	fmt.Println(t, messages)
}

// allKnow reports whether every node knows all rumors.
func allKnow(known []set, rumors int) bool {
	for _, m := range known {
		if len(m) != rumors {
			return false
		}
	}
	return true
}
