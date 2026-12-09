// aoc2025-d11, idiomatic: maps from names to outputs, incoming counts and
// path counts; one topological order by Kahn's algorithm.
package main

import (
	"fmt"
	"os"
	"strings"
)

const p = 1000003

func main() {
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		panic(err)
	}
	outputs := map[string][]string{}
	incoming := map[string]int{}
	for _, line := range strings.Split(strings.TrimSpace(string(text)), "\n") {
		name, rest, _ := strings.Cut(line, ": ")
		outs := strings.Fields(rest)
		outputs[name] = outs
		if _, ok := incoming[name]; !ok {
			incoming[name] = 0
		}
		for _, o := range outs {
			incoming[o]++
		}
	}
	queue := []string{}
	for name, n := range incoming {
		if n == 0 {
			queue = append(queue, name)
		}
	}
	order := make([]string, 0, len(incoming))
	for len(queue) > 0 {
		name := queue[0]
		queue = queue[1:]
		order = append(order, name)
		for _, o := range outputs[name] {
			incoming[o]--
			if incoming[o] == 0 {
				queue = append(queue, o)
			}
		}
	}
	// part 1: paths from you; part 2: paths from svr by visited set
	// (none, dac, fft, both)
	paths := map[string]int{"you": 1}
	states := map[string][4]int{"svr": {1, 0, 0, 0}}
	for _, name := range order {
		here := paths[name]
		from := states[name]
		for _, o := range outputs[name] {
			paths[o] = (paths[o] + here) % p
			bit := 0
			switch o {
			case "dac":
				bit = 1
			case "fft":
				bit = 2
			}
			to := states[o]
			for seen, count := range from {
				to[seen|bit] = (to[seen|bit] + count) % p
			}
			states[o] = to
		}
	}
	fmt.Println(paths["out"], states["out"][3])
}
