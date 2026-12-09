//! dist-raft, idiomatic: a struct per node with its log in a `Vec`;
//! replication truncates a follower's log to the common prefix and extends it
//! with the leader's suffix.

use std::cmp::Reverse;
use std::{env, fs};

const P: u64 = 1_000_003;

#[derive(Clone, Copy)]
struct Entry {
    term: u32,
    value: u32,
}

#[derive(Default)]
struct Node {
    term: u32,
    log: Vec<Entry>,
    commit: usize,
    lead: bool,
    side: u8,
}

impl Node {
    fn last_term(&self) -> u32 {
        self.log.last().map_or(0, |e| e.term)
    }
}

struct Rng(u64);

impl Rng {
    fn below(&mut self, k: u64) -> u64 {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        self.0 % k
    }
}

/// Elects a leader on side `s` unless it has one with its highest term.
fn elect(nodes: &mut [Node], s: u8) {
    let high = nodes
        .iter()
        .filter(|nd| nd.side == s)
        .map(|nd| nd.term)
        .max()
        .unwrap_or(0);
    if nodes
        .iter()
        .any(|nd| nd.side == s && nd.lead && nd.term == high)
    {
        return;
    }
    let term = 1 + nodes.iter().map(|nd| nd.term).max().unwrap_or(0);
    let candidate = nodes
        .iter()
        .enumerate()
        .filter(|(_, nd)| nd.side == s)
        .max_by_key(|&(i, nd)| (nd.last_term(), nd.log.len(), Reverse(i)))
        .map_or(0, |(i, _)| i);
    for nd in nodes.iter_mut().filter(|nd| nd.side == s) {
        nd.term = term;
        nd.lead = false;
    }
    nodes[candidate].lead = true;
}

/// Node `i` as the leader and node `j` as the follower.
fn pair(nodes: &mut [Node], i: usize, j: usize) -> (&Node, &mut Node) {
    if i < j {
        let (a, b) = nodes.split_at_mut(j);
        (&a[i], &mut b[0])
    } else {
        let (a, b) = nodes.split_at_mut(i);
        (&b[0], &mut a[j])
    }
}

/// Leader `i` overwrites the logs of the nodes on its side: the number of
/// entries truncated.
fn replicate(nodes: &mut [Node], i: usize) -> u64 {
    let mut truncated = 0;
    for j in 0..nodes.len() {
        if j == i || nodes[j].side != nodes[i].side {
            continue;
        }
        if nodes[j].term > nodes[i].term {
            nodes[i].lead = false;
            break;
        }
        let (leader, follower) = pair(nodes, i, j);
        follower.term = leader.term;
        follower.lead = false;
        let mut p = leader.log.len().min(follower.log.len());
        while p > 0 && leader.log[p - 1].term != follower.log[p - 1].term {
            p -= 1;
        }
        truncated += (follower.log.len() - p) as u64;
        follower.log.truncate(p);
        follower.log.extend_from_slice(&leader.log[p..]);
    }
    truncated
}

fn main() {
    let path = env::args().nth(1).expect("usage: dist-raft <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, ticks, rate) = (nums[0], nums[1] as usize, nums[2], nums[3]);
    let mut rng = Rng(seed);
    let mut nodes: Vec<Node> = (0..n)
        .map(|i| Node {
            lead: i == 0,
            ..Node::default()
        })
        .collect();
    let mut truncated = 0;
    for _ in 0..ticks {
        if rng.below(rate) == 0 {
            for nd in &mut nodes {
                nd.side = rng.below(2) as u8;
            }
        }
        let ones = nodes.iter().filter(|nd| nd.side == 1).count();
        let majority = u8::from(ones > n / 2);
        elect(&mut nodes, majority);
        for nd in nodes.iter_mut().filter(|nd| nd.lead) {
            let value = rng.below(1_000_000) as u32;
            nd.log.push(Entry {
                term: nd.term,
                value,
            });
        }
        for i in 0..n {
            if nodes[i].lead {
                truncated += replicate(&mut nodes, i);
            }
        }
        let committer = nodes
            .iter()
            .find(|nd| {
                nd.lead && nd.side == majority && !nd.log.is_empty() && nd.last_term() == nd.term
            })
            .map(|nd| nd.log.len());
        if let Some(len) = committer {
            for nd in nodes.iter_mut().filter(|nd| nd.side == majority) {
                nd.commit = len;
            }
        }
    }
    let c = nodes.iter().map(|nd| nd.commit).max().unwrap_or(0);
    let d = nodes.iter().find(|nd| nd.commit == c).map_or(0, |nd| {
        nd.log[..c]
            .iter()
            .enumerate()
            .fold(0, |d, (k, e)| (d + (k as u64 + 1) * u64::from(e.value)) % P)
    });
    println!("{c} {d} {truncated}");
}
