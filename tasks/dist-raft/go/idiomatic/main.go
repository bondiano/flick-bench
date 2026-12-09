// dist-raft, idiomatic: a struct per node with its log in a slice;
// replication truncates a follower's log to the common prefix and appends
// the leader's suffix.
package main

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

const modP = 1000003

type entry struct{ term, value int }

type node struct {
	term   int
	log    []entry
	commit int
	lead   bool
	side   int
}

func (nd *node) lastTerm() int {
	if len(nd.log) == 0 {
		return 0
	}
	return nd.log[len(nd.log)-1].term
}

type rng struct{ state int }

func (r *rng) below(k int) int {
	r.state = r.state * 48271 % 2147483647
	return r.state % k
}

// elect elects a leader on side s unless it has one with its highest term.
func elect(nodes []node, s int) {
	high, top := 0, 0
	for _, nd := range nodes {
		top = max(top, nd.term)
		if nd.side == s {
			high = max(high, nd.term)
		}
	}
	for _, nd := range nodes {
		if nd.side == s && nd.lead && nd.term == high {
			return
		}
	}
	cand := -1
	for i := range nodes {
		nd := &nodes[i]
		if nd.side != s {
			continue
		}
		if cand < 0 {
			cand = i
			continue
		}
		best := &nodes[cand]
		if nd.lastTerm() > best.lastTerm() || nd.lastTerm() == best.lastTerm() && len(nd.log) > len(best.log) {
			cand = i
		}
	}
	for i := range nodes {
		if nodes[i].side == s {
			nodes[i].term = top + 1
			nodes[i].lead = false
		}
	}
	nodes[cand].lead = true
}

// replicate makes leader i overwrite the logs of the nodes on its side and
// returns the number of entries truncated.
func replicate(nodes []node, i int) int {
	truncated := 0
	leader := &nodes[i]
	for j := range nodes {
		f := &nodes[j]
		if j == i || f.side != leader.side {
			continue
		}
		if f.term > leader.term {
			leader.lead = false
			break
		}
		f.term = leader.term
		f.lead = false
		p := min(len(leader.log), len(f.log))
		for p > 0 && leader.log[p-1].term != f.log[p-1].term {
			p--
		}
		truncated += len(f.log) - p
		f.log = append(f.log[:p], leader.log[p:]...)
	}
	return truncated
}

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
	r := rng{seed}
	nodes := make([]node, n)
	nodes[0].lead = true
	truncated := 0
	for range ticks {
		if r.below(rate) == 0 {
			for i := range nodes {
				nodes[i].side = r.below(2)
			}
		}
		ones := 0
		for _, nd := range nodes {
			ones += nd.side
		}
		majority := 0
		if ones > n/2 {
			majority = 1
		}
		elect(nodes, majority)
		for i := range nodes {
			if nd := &nodes[i]; nd.lead {
				nd.log = append(nd.log, entry{nd.term, r.below(1000000)})
			}
		}
		for i := range nodes {
			if nodes[i].lead {
				truncated += replicate(nodes, i)
			}
		}
		for _, nd := range nodes {
			if nd.lead && nd.side == majority && len(nd.log) > 0 && nd.lastTerm() == nd.term {
				for j := range nodes {
					if nodes[j].side == majority {
						nodes[j].commit = len(nd.log)
					}
				}
				break
			}
		}
	}
	c := 0
	for _, nd := range nodes {
		c = max(c, nd.commit)
	}
	d := 0
	for _, nd := range nodes {
		if nd.commit == c {
			for k, e := range nd.log[:c] {
				d = (d + (k+1)*e.value) % modP
			}
			break
		}
	}
	fmt.Println(c, d, truncated)
}
