// aoc2024-d23, fast: names as codes 26*a + b (0..676), the neighbours of each
// code as a bit set of 11 64-bit words; Bron–Kerbosch over bit sets.
package main

import (
	"fmt"
	"log"
	"math/bits"
	"os"
	"slices"
)

const (
	n = 676
	w = (n + 63) / 64
	// tFirst is the code of "ta"; names starting with t are tFirst..tFirst+25.
	tFirst = 26 * 19
)

type bitset [w]uint64

func and(a, b *bitset) (out bitset) {
	for k := range out {
		out[k] = a[k] & b[k]
	}
	return
}

func count(s *bitset) (c int) {
	for _, word := range s {
		c += bits.OnesCount64(word)
	}
	return
}

func empty(s *bitset) bool {
	return *s == bitset{}
}

func isT(c int) bool { return c >= tFirst && c < tFirst+26 }

var adj [n]bitset

// bronKerbosch returns the larger of best and the largest maximal clique
// that extends r with members of p and none of x.
func bronKerbosch(r []int, p, x bitset, best []int) []int {
	if empty(&p) {
		if empty(&x) && len(r) > len(best) {
			return append([]int(nil), r...)
		}
		return best
	}
	pivot, most := 0, -1
	for k := range p {
		for word := p[k] | x[k]; word != 0; word &= word - 1 {
			u := k*64 + bits.TrailingZeros64(word)
			pu := and(&p, &adj[u])
			if c := count(&pu); c > most {
				pivot, most = u, c
			}
		}
	}
	for k := range p {
		for word := p[k] &^ adj[pivot][k]; word != 0; word &= word - 1 {
			v := k*64 + bits.TrailingZeros64(word)
			best = bronKerbosch(append(r, v), and(&p, &adj[v]), and(&x, &adj[v]), best)
			p[k] &^= 1 << (v % 64)
			x[k] |= 1 << (v % 64)
		}
	}
	return best
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var everyone bitset
	links := make([][2]int, 0, len(data)/6)
	for i := 0; i+5 <= len(data); i += 6 {
		a := 26*int(data[i]-'a') + int(data[i+1]-'a')
		b := 26*int(data[i+3]-'a') + int(data[i+4]-'a')
		adj[a][b/64] |= 1 << (b % 64)
		adj[b][a/64] |= 1 << (a % 64)
		everyone[a/64] |= 1 << (a % 64)
		everyone[b/64] |= 1 << (b % 64)
		links = append(links, [2]int{min(a, b), max(a, b)})
	}
	triangles := 0
	for _, l := range links {
		a, b := l[0], l[1]
		t := isT(a) || isT(b)
		common := and(&adj[a], &adj[b])
		for k, word := range common {
			for ; word != 0; word &= word - 1 {
				c := k*64 + bits.TrailingZeros64(word)
				if c > b && (t || isT(c)) {
					triangles++
				}
			}
		}
	}
	best := bronKerbosch(nil, everyone, bitset{}, nil)
	slices.Sort(best)
	checksum := 0
	for i, c := range best {
		checksum += (i + 1) * c
	}
	fmt.Println(triangles, len(best), checksum)
}
