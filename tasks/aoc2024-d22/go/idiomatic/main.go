// aoc2024-d22, idiomatic: a map of totals keyed by the four changes and a
// set of the sequences each buyer has already offered.
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"strconv"
)

const p = 1000003
const mask = 1<<24 - 1

// changes is a sequence of four consecutive price changes.
type changes [4]int

func next(s int) int {
	s = (s ^ s<<6) & mask
	s = (s ^ s>>5) & mask
	return (s ^ s<<11) & mask
}

func main() {
	f, err := os.Open(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()
	sum := 0
	totals := map[changes]int{}
	lines := bufio.NewScanner(f)
	for lines.Scan() {
		s, err := strconv.Atoi(lines.Text())
		if err != nil {
			log.Fatal(err)
		}
		prices := []int{s % 10}
		for range 2000 {
			s = next(s)
			prices = append(prices, s%10)
		}
		sum = (sum + s) % p
		seen := map[changes]bool{}
		for i := 4; i < len(prices); i++ {
			key := changes{
				prices[i-3] - prices[i-4],
				prices[i-2] - prices[i-3],
				prices[i-1] - prices[i-2],
				prices[i] - prices[i-1],
			}
			if !seen[key] {
				seen[key] = true
				totals[key] += prices[i]
			}
		}
	}
	best := 0
	for _, total := range totals {
		best = max(best, total)
	}
	fmt.Println(sum, best)
}
