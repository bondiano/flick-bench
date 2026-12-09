// aoc2025-d08, fast: every pair packed into one uint64 key (distance, i, j)
// in a flat slice sorted in place; flat parent and size slices.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
)

const bits = 11

func find(parent []int32, i int32) int32 {
	root := i
	for parent[root] != root {
		root = parent[root]
	}
	for parent[i] != root {
		parent[i], i = root, parent[i]
	}
	return root
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	coords := make([]int64, 0, len(data)/6)
	v := int64(0)
	for _, b := range data {
		if b >= '0' && b <= '9' {
			v = v*10 + int64(b-'0')
		} else {
			coords = append(coords, v)
			v = 0
		}
	}
	n := len(coords) / 3
	if n > 1<<bits {
		log.Fatal("at most 2048 boxes")
	}
	keys := make([]uint64, 0, n*(n-1)/2)
	for i := 0; i < n; i++ {
		x, y, z := coords[3*i], coords[3*i+1], coords[3*i+2]
		for j := i + 1; j < n; j++ {
			dx, dy, dz := x-coords[3*j], y-coords[3*j+1], z-coords[3*j+2]
			d := uint64(dx*dx + dy*dy + dz*dz)
			keys = append(keys, d<<(2*bits)|uint64(i)<<bits|uint64(j))
		}
	}
	slices.Sort(keys)
	const mask = 1<<bits - 1
	parent := make([]int32, n)
	size := make([]int32, n)
	for i := range parent {
		parent[i] = int32(i)
		size[i] = 1
	}
	circuits := n
	part1, part2 := 0, int64(0)
	for k, key := range keys {
		if k == n {
			var top [3]int
			for r := range parent {
				if parent[r] == int32(r) {
					s := int(size[r])
					switch {
					case s > top[0]:
						top = [3]int{s, top[0], top[1]}
					case s > top[1]:
						top = [3]int{top[0], s, top[1]}
					case s > top[2]:
						top[2] = s
					}
				}
			}
			part1 = top[0] * top[1] * top[2]
		}
		i, j := int32(key>>bits&mask), int32(key&mask)
		a, b := find(parent, i), find(parent, j)
		if a == b {
			continue
		}
		if size[a] < size[b] {
			a, b = b, a
		}
		parent[b] = a
		size[a] += size[b]
		circuits--
		if circuits == 1 {
			part2 = coords[3*i] * coords[3*j]
			break
		}
	}
	fmt.Println(part1, part2)
}
