// render-keyed-diff, idiomatic: row records, a map from id to old index,
// patience-sorting LIS.
package main

import (
	"fmt"
	"log"
	"os"
	"slices"
	"strconv"
	"strings"
)

var (
	adj = []string{
		"quick", "silent", "brave", "tiny", "bright", "calm", "eager", "fancy", "gentle", "happy",
		"jolly", "kind", "lively", "merry", "nimble", "odd", "proud", "quiet", "rapid", "witty",
	}
	colour = []string{"red", "amber", "green", "teal", "blue", "indigo", "violet", "white", "black", "grey"}
	noun   = []string{
		"table", "lamp", "river", "cloud", "piano", "garden", "rocket", "pencil", "window", "bridge",
		"candle", "harbor",
	}
)

const p = 1000003

type row struct {
	id    int
	label string
}

type model struct {
	state  int
	nextID int
}

func (m *model) below(k int) int {
	m.state = m.state * 48271 % 2147483647
	return m.state % k
}

func (m *model) newRow() row {
	a := m.below(20)
	c := m.below(10)
	n := m.below(12)
	r := row{id: m.nextID, label: adj[a] + " " + colour[c] + " " + noun[n]}
	m.nextID++
	return r
}

func (m *model) newRows(count int) []row {
	rows := make([]row, 0, count)
	for range count {
		rows = append(rows, m.newRow())
	}
	return rows
}

type totals struct {
	inserted, removed, updated, moved int
}

func lis(seq []int) int {
	var tails []int
	for _, v := range seq {
		pos, _ := slices.BinarySearch(tails, v)
		if pos == len(tails) {
			tails = append(tails, v)
		} else {
			tails[pos] = v
		}
	}
	return len(tails)
}

func diff(old, next []row, t *totals) {
	oldIndex := make(map[int]int, len(old))
	for i, r := range old {
		oldIndex[r.id] = i
	}
	newIDs := make(map[int]bool, len(next))
	for _, r := range next {
		newIDs[r.id] = true
	}
	for _, r := range old {
		if !newIDs[r.id] {
			t.removed++
		}
	}
	var kept []int
	for _, r := range next {
		i, ok := oldIndex[r.id]
		if !ok {
			t.inserted++
			continue
		}
		if old[i].label != r.label {
			t.updated++
		}
		kept = append(kept, i)
	}
	t.moved += len(kept) - lis(kept)
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums []int
	for _, field := range strings.Fields(string(data)) {
		v, err := strconv.Atoi(field)
		if err != nil {
			log.Fatal(err)
		}
		nums = append(nums, v)
	}
	seed, n, rounds := nums[0], nums[1], nums[2]
	m := model{state: seed, nextID: 1}
	var list []row
	var t totals
	for range rounds {
		for k := range 8 {
			old := slices.Clone(list)
			switch k {
			case 0:
				list = m.newRows(n)
			case 1:
				for i := 0; i < len(list); i += 10 {
					list[i].label += " !!!"
				}
			case 2:
				if len(list) >= 4 {
					last := len(list) - 2
					list[1], list[last] = list[last], list[1]
				}
			case 3:
				if len(list) > 0 {
					i := m.below(len(list))
					list = slices.Delete(list, i, i+1)
				}
			case 4:
				list = append(list, m.newRows(n)...)
			case 5:
				slices.SortStableFunc(list, func(a, b row) int { return strings.Compare(a.label, b.label) })
			case 6:
				list = slices.DeleteFunc(list, func(r row) bool { return r.id%3 == 0 })
				for range 10 {
					i := m.below(len(list) + 1)
					list = slices.Insert(list, i, m.newRow())
				}
			case 7:
				if len(list) > 2*n {
					list = list[len(list)-n:]
				}
			}
			diff(old, list, &t)
		}
	}
	h := 0
	for _, r := range list {
		h = (h*31 + r.id%p) % p
		for _, b := range []byte(r.label) {
			h = (h*31 + int(b)) % p
		}
	}
	fmt.Println(t.inserted, t.removed, t.updated, t.moved, h)
}
