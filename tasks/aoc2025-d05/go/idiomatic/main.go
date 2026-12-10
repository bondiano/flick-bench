// aoc2025-d05, idiomatic: (start, end) pairs sorted with slices.SortFunc,
// merged into disjoint ranges, and sort.Search per id.
package main

import (
	"cmp"
	"fmt"
	"log"
	"os"
	"slices"
	"sort"
	"strconv"
	"strings"
)

type span struct{ start, end int64 }

func parse(s string) int64 {
	n, err := strconv.ParseInt(s, 10, 64)
	if err != nil {
		log.Fatal(err)
	}
	return n
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	head, tail, _ := strings.Cut(string(data), "\n\n")
	var spans []span
	for _, line := range strings.Split(head, "\n") {
		a, b, _ := strings.Cut(line, "-")
		spans = append(spans, span{parse(a), parse(b)})
	}
	slices.SortFunc(spans, func(x, y span) int { return cmp.Compare(x.start, y.start) })
	var merged []span
	for _, s := range spans {
		if n := len(merged); n > 0 && s.start <= merged[n-1].end {
			merged[n-1].end = max(merged[n-1].end, s.end)
		} else {
			merged = append(merged, s)
		}
	}
	fresh := 0
	for _, line := range strings.Fields(tail) {
		id := parse(line)
		i := sort.Search(len(merged), func(i int) bool { return merged[i].start > id })
		if i > 0 && id <= merged[i-1].end {
			fresh++
		}
	}
	var total int64
	for _, s := range merged {
		total += s.end - s.start + 1
	}
	fmt.Println(fresh, total)
}
