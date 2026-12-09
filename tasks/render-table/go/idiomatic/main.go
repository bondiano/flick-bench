// render-table, idiomatic: a slice of row structs; per query a filter loop, a
// full sort of the selected rows with a comparator, the first k, and a
// group-by into a map from category to its sum.
package main

import (
	"cmp"
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

const p = 1000003

type row struct {
	id, category, price, qty, day int
}

type rng struct{ state uint64 }

func (r *rng) below(k int) int {
	r.state = r.state * 48271 % 2147483647
	return int(r.state % uint64(k))
}

// answer returns the digest and the aggregate of one query.
func answer(rows []row, mask, lo, hi, k, key int) (int, int) {
	var selected []row
	for _, r := range rows {
		if mask>>r.category&1 == 1 && r.day >= lo && r.day <= hi {
			selected = append(selected, r)
		}
	}
	slices.SortFunc(selected, func(a, b row) int {
		var primary int
		switch key {
		case 0:
			primary = cmp.Compare(b.price, a.price)
		case 1:
			primary = cmp.Compare(b.qty, a.qty)
		default:
			primary = cmp.Compare(a.day, b.day)
		}
		return cmp.Or(primary, cmp.Compare(a.id, b.id))
	})
	digest := 0
	for j, r := range selected[:min(k, len(selected))] {
		digest = (digest + (j+1)*(r.id+1)) % p
	}
	sums := map[int]int{}
	for _, r := range selected {
		sums[r.category] += r.price * r.qty
	}
	agg := 0
	for c, s := range sums {
		agg = (agg + (c+1)*(s%p)) % p
	}
	return digest, agg
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums [3]int
	for i, field := range strings.Fields(string(data))[:3] {
		if nums[i], err = strconv.Atoi(field); err != nil {
			log.Fatal(err)
		}
	}
	g := rng{uint64(nums[0])}
	rows := make([]row, nums[1])
	for i := range rows {
		rows[i] = row{id: i, category: g.below(16), price: 1 + g.below(100000), qty: g.below(100), day: g.below(365)}
	}
	a, b := 0, 0
	for range nums[2] {
		mask := 1 + g.below(65535)
		lo := g.below(365)
		hi := lo + g.below(365-lo)
		k := 1 + g.below(50)
		key := g.below(3)
		digest, agg := answer(rows, mask, lo, hi, k, key)
		a = (a + digest) % p
		b = (b + agg) % p
	}
	fmt.Println(a, b)
}
