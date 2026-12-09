// aoc2024-d11, idiomatic: a map from stone value to count, rebuilt every blink.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const p = 1000003

// blinkOne returns the stones that n becomes after one blink.
func blinkOne(n int64) []int64 {
	if n == 0 {
		return []int64{1}
	}
	digits := strconv.FormatInt(n, 10)
	if len(digits)%2 == 0 {
		half := len(digits) / 2
		left, _ := strconv.ParseInt(digits[:half], 10, 64)
		right, _ := strconv.ParseInt(digits[half:], 10, 64)
		return []int64{left, right}
	}
	return []int64{n * 2024}
}

func blink(stones map[int64]int) map[int64]int {
	next := make(map[int64]int)
	for n, count := range stones {
		for _, m := range blinkOne(n) {
			next[m] = (next[m] + count) % p
		}
	}
	return next
}

func total(stones map[int64]int) int {
	sum := 0
	for _, c := range stones {
		sum = (sum + c) % p
	}
	return sum
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: main <input>")
	}
	text, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	fields := strings.Fields(string(text))
	blinks, err := strconv.Atoi(fields[0])
	if err != nil {
		log.Fatal(err)
	}
	stones := make(map[int64]int)
	for _, f := range fields[1:] {
		n, err := strconv.ParseInt(f, 10, 64)
		if err != nil {
			log.Fatal(err)
		}
		stones[n]++
	}
	part1 := 0
	for i := 1; i <= blinks; i++ {
		stones = blink(stones)
		if i == 25 {
			part1 = total(stones)
		}
	}
	fmt.Println(part1, total(stones))
}
