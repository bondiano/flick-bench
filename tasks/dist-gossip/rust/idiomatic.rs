//! dist-gossip, idiomatic: each node's knowledge is a `HashSet` of rumor ids;
//! the deliveries of a round collect in a `HashMap` from node to set and are
//! merged once the round's sends are done.

use std::collections::{HashMap, HashSet};
use std::{env, fs};

struct Minstd(u64);

impl Minstd {
    fn below(&mut self, k: u64) -> u64 {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        self.0 % k
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: dist-gossip <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (nodes, fanout, rumors) = (nums[1] as usize, nums[2], nums[3] as u32);
    let mut rng = Minstd(nums[0]);
    let mut known: Vec<HashSet<u32>> = vec![HashSet::new(); nodes];
    let mut messages: u64 = 0;
    let mut t: u32 = 0;
    loop {
        if t < rumors {
            known[(t as usize * 7919) % nodes].insert(t);
        }
        let mut incoming: HashMap<usize, HashSet<u32>> = HashMap::new();
        for m in known.iter().filter(|m| !m.is_empty()) {
            for _ in 0..fanout {
                let j = rng.below(nodes as u64) as usize;
                let lost = rng.below(16) == 0;
                messages += 1;
                if !lost {
                    incoming.entry(j).or_default().extend(m);
                }
            }
        }
        for (j, got) in incoming {
            known[j].extend(got);
        }
        t += 1;
        if t >= rumors && known.iter().all(|m| m.len() == rumors as usize) {
            break;
        }
    }
    println!("{t} {messages}");
}
