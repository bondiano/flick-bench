// aoc2024-d11, fast: two preallocated open-addressing tables swapped every
// blink, cleared through their list of used slots; digit counts by a table
// of powers of ten.
package main

import (
	"bytes"
	"fmt"
	"log"
	"os"
	"strconv"
)

const (
	p     = 1000003
	bits  = 14
	empty = ^uint64(0)
)

var pow10 [20]uint64

// table maps stone values to counts modulo p, with linear probing.
type table struct {
	keys   []uint64
	counts []uint32
	used   []int
}

func newTable() *table {
	t := &table{
		keys:   make([]uint64, 1<<bits),
		counts: make([]uint32, 1<<bits),
		used:   make([]int, 0, 1<<(bits-1)),
	}
	for i := range t.keys {
		t.keys[i] = empty
	}
	return t
}

func (t *table) add(key uint64, count uint32) {
	const mask = 1<<bits - 1
	i := int((key * 0x9E3779B97F4A7C15) >> (64 - bits))
	for {
		k := t.keys[i]
		if k == key {
			c := t.counts[i] + count
			if c >= p {
				c -= p
			}
			t.counts[i] = c
			return
		}
		if k == empty {
			if len(t.used) >= 1<<(bits-1) {
				log.Fatal("table more than half full")
			}
			t.keys[i] = key
			t.counts[i] = count
			t.used = append(t.used, i)
			return
		}
		i = (i + 1) & mask
	}
}

func (t *table) clear() {
	for _, i := range t.used {
		t.keys[i] = empty
	}
	t.used = t.used[:0]
}

func (t *table) total() uint32 {
	var sum uint32
	for _, i := range t.used {
		sum = (sum + t.counts[i]) % p
	}
	return sum
}

func blink(from, to *table) {
	to.clear()
	for _, i := range from.used {
		n, count := from.keys[i], from.counts[i]
		if n == 0 {
			to.add(1, count)
			continue
		}
		digits := 1
		for digits < 20 && n >= pow10[digits] {
			digits++
		}
		if digits%2 == 0 {
			div := pow10[digits/2]
			to.add(n/div, count)
			to.add(n%div, count)
		} else {
			to.add(n*2024, count)
		}
	}
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: main <input>")
	}
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	pow10[0] = 1
	for i := 1; i < 20; i++ {
		pow10[i] = pow10[i-1] * 10
	}
	fields := bytes.Fields(text)
	blinks, err := strconv.Atoi(string(fields[0]))
	if err != nil {
		log.Fatal(err)
	}
	cur, next := newTable(), newTable()
	for _, f := range fields[1:] {
		n, err := strconv.ParseUint(string(f), 10, 64)
		if err != nil {
			log.Fatal(err)
		}
		cur.add(n, 1)
	}
	var part1 uint32
	for i := 1; i <= blinks; i++ {
		blink(cur, next)
		cur, next = next, cur
		if i == 25 {
			part1 = cur.total()
		}
	}
	fmt.Println(part1, cur.total())
}
