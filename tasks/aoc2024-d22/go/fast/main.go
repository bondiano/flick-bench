// aoc2024-d22, fast: flat arrays of 19^4 totals and buyer stamps, indexed by
// a rolling base-19 number of the last four changes.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
)

const p = 1000003
const mask = 1<<24 - 1
const seqs = 19 * 19 * 19 * 19

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	totals := make([]int32, seqs)
	// stamp[k] == buyer marks sequence k as already offered by this buyer.
	stamp := make([]int32, seqs)
	var buyer int32
	sum, s, digits := 0, 0, 0
	for _, b := range data {
		if b >= '0' && b <= '9' {
			s = s*10 + int(b-'0')
			digits++
			continue
		}
		if b != '\n' || digits == 0 {
			continue
		}
		buyer++
		price, key := s%10, 0
		for i := range 2000 {
			s = (s ^ s<<6) & mask
			s ^= s >> 5
			s = (s ^ s<<11) & mask
			q := s % 10
			key = (key*19 + q + 9 - price) % seqs
			price = q
			if i >= 3 && stamp[key] != buyer {
				stamp[key] = buyer
				totals[key] += int32(q)
			}
		}
		sum = (sum + s) % p
		s, digits = 0, 0
	}
	fmt.Println(sum, slices.Max(totals))
}
