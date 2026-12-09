// aoc2024-d23, idiomatic: a map from each name to the set of its neighbours'
// names; Bron–Kerbosch over sets of names.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"sort"
	"strings"
)

type set map[string]bool

// intersect returns the members of a that are also in b, walking the smaller set.
func intersect(a, b set) set {
	if len(a) > len(b) {
		a, b = b, a
	}
	out := set{}
	for n := range a {
		if b[n] {
			out[n] = true
		}
	}
	return out
}

// common counts the members of a that are also in b.
func common(a, b set) int {
	if len(a) > len(b) {
		a, b = b, a
	}
	k := 0
	for n := range a {
		if b[n] {
			k++
		}
	}
	return k
}

// bronKerbosch returns the larger of best and the largest maximal clique
// that extends r with members of p and none of x.
func bronKerbosch(graph map[string]set, r []string, p, x set, best []string) []string {
	if len(p) == 0 {
		if len(x) == 0 && len(r) > len(best) {
			return append([]string(nil), r...)
		}
		return best
	}
	pivot, most := "", -1
	for _, s := range []set{p, x} {
		for u := range s {
			if c := common(p, graph[u]); c > most {
				pivot, most = u, c
			}
		}
	}
	var candidates []string
	for v := range p {
		if !graph[pivot][v] {
			candidates = append(candidates, v)
		}
	}
	for _, v := range candidates {
		best = bronKerbosch(graph, append(r, v), intersect(p, graph[v]), intersect(x, graph[v]), best)
		delete(p, v)
		x[v] = true
	}
	return best
}

// code is 26 * (first letter - 'a') + (second letter - 'a').
func code(name string) int {
	return 26*int(name[0]-'a') + int(name[1]-'a')
}

func main() {
	f, err := os.Open(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()
	graph := map[string]set{}
	var links [][2]string
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		a, b, ok := strings.Cut(sc.Text(), "-")
		if !ok {
			continue
		}
		for _, e := range [][2]string{{a, b}, {b, a}} {
			if graph[e[0]] == nil {
				graph[e[0]] = set{}
			}
			graph[e[0]][e[1]] = true
		}
		links = append(links, [2]string{min(a, b), max(a, b)})
	}
	triangles := 0
	for _, l := range links {
		a, b := l[0], l[1]
		t := a[0] == 't' || b[0] == 't'
		for c := range intersect(graph[a], graph[b]) {
			if c > b && (t || c[0] == 't') {
				triangles++
			}
		}
	}
	everyone := set{}
	for n := range graph {
		everyone[n] = true
	}
	best := bronKerbosch(graph, nil, everyone, set{}, nil)
	sort.Strings(best)
	checksum := 0
	for i, n := range best {
		checksum += (i + 1) * code(n)
	}
	fmt.Println(triangles, len(best), checksum)
}
