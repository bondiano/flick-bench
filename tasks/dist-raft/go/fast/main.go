// dist-raft, fast: node fields in parallel arrays, all logs in one flat
// array of packed entries (ticks slots per node) with explicit lengths;
// replication copies only the suffix after the common prefix.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const modP = 1000003

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: dist-raft <input>")
	}
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	var nums []int
	for _, w := range strings.Fields(string(data)) {
		v, err := strconv.Atoi(w)
		if err != nil {
			log.Fatal(err)
		}
		nums = append(nums, v)
	}
	seed, n, ticks, rate := nums[0], nums[1], nums[2], nums[3]
	capacity := ticks
	state := seed
	below := func(k int) int {
		state = state * 48271 % 2147483647
		return state % k
	}
	term := make([]int, n)
	lead := make([]bool, n)
	side := make([]int, n)
	length := make([]int, n)
	commit := make([]int, n)
	// an entry is term<<32 | value
	logs := make([]uint64, n*capacity)
	lead[0] = true
	truncated := 0
	for range ticks {
		if below(rate) == 0 {
			for i := range side {
				side[i] = below(2)
			}
		}
		ones := 0
		for _, s := range side {
			ones += s
		}
		maj := 0
		if ones > n/2 {
			maj = 1
		}

		high, top, has := 0, 0, false
		for i := 0; i < n; i++ {
			top = max(top, term[i])
			if side[i] == maj {
				high = max(high, term[i])
			}
		}
		for i := 0; i < n; i++ {
			if side[i] == maj && lead[i] && term[i] == high {
				has = true
				break
			}
		}
		if !has {
			cand, bestLast, bestLen := -1, 0, 0
			for i := 0; i < n; i++ {
				if side[i] != maj {
					continue
				}
				last := 0
				if length[i] > 0 {
					last = int(logs[i*capacity+length[i]-1] >> 32)
				}
				if cand < 0 || last > bestLast || last == bestLast && length[i] > bestLen {
					cand, bestLast, bestLen = i, last, length[i]
				}
				term[i] = top + 1
				lead[i] = false
			}
			lead[cand] = true
		}

		for i := 0; i < n; i++ {
			if lead[i] {
				logs[i*capacity+length[i]] = uint64(term[i])<<32 | uint64(below(1000000))
				length[i]++
			}
		}

		for i := 0; i < n; i++ {
			if !lead[i] {
				continue
			}
			bi, li := i*capacity, length[i]
			for j := 0; j < n; j++ {
				if j == i || side[j] != side[i] {
					continue
				}
				if term[j] > term[i] {
					lead[i] = false
					break
				}
				term[j] = term[i]
				lead[j] = false
				bj, lj := j*capacity, length[j]
				p := min(li, lj)
				for p > 0 && logs[bi+p-1]>>32 != logs[bj+p-1]>>32 {
					p--
				}
				truncated += lj - p
				copy(logs[bj+p:bj+li], logs[bi+p:bi+li])
				length[j] = li
			}
		}

		for i := 0; i < n; i++ {
			l := length[i]
			if lead[i] && side[i] == maj && l > 0 && int(logs[i*capacity+l-1]>>32) == term[i] {
				for j := 0; j < n; j++ {
					if side[j] == maj {
						commit[j] = l
					}
				}
			}
		}
	}
	c, lo := 0, 0
	for i := 0; i < n; i++ {
		if commit[i] > c {
			c, lo = commit[i], i
		}
	}
	d := 0
	for k := 0; k < c; k++ {
		d = (d + (k+1)*int(logs[lo*capacity+k]&0xffffffff)) % modP
	}
	fmt.Println(c, d, truncated)
}
