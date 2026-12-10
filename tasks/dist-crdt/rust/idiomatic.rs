//! dist-crdt, idiomatic: a replica is a counter vector and two hash maps
//! from element to a hash set of tags; a merge unions them.

use std::collections::{HashMap, HashSet};
use std::{env, fs};

const P: u64 = 1_000_003;

struct Rng(u64);

impl Rng {
    fn below(&mut self, k: usize) -> usize {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        (self.0 % k as u64) as usize
    }
}

type Tags = HashMap<usize, HashSet<u32>>;

struct Replica {
    counter: Vec<u64>,
    adds: Tags,
    removed: Tags,
    seq: u32,
}

fn union_into(into: &mut Tags, from: &Tags) {
    for (e, tags) in from {
        into.entry(*e).or_default().extend(tags);
    }
}

impl Replica {
    fn merge(&mut self, other: &Replica) {
        for (c, o) in self.counter.iter_mut().zip(&other.counter) {
            *c = (*c).max(*o);
        }
        union_into(&mut self.adds, &other.adds);
        union_into(&mut self.removed, &other.removed);
    }

    fn live(&self, e: usize) -> usize {
        let Some(tags) = self.adds.get(&e) else {
            return 0;
        };
        match self.removed.get(&e) {
            Some(gone) => tags.difference(gone).count(),
            None => tags.len(),
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: dist-crdt <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<u64> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (n, ops, elements) = (nums[1] as usize, nums[2], nums[3] as usize);
    let mut rng = Rng(nums[0]);
    let mut replicas: Vec<Replica> = (0..n)
        .map(|_| Replica {
            counter: vec![0; n],
            adds: HashMap::new(),
            removed: HashMap::new(),
            seq: 0,
        })
        .collect();
    for _ in 0..ops {
        let r = rng.below(n);
        match rng.below(10) {
            0..=3 => replicas[r].counter[r] += 1 + rng.below(5) as u64,
            4..=6 => {
                let e = rng.below(elements);
                let rep = &mut replicas[r];
                rep.seq += 1;
                let tag = (r as u32) << 20 | rep.seq;
                rep.adds.entry(e).or_default().insert(tag);
            }
            7 | 8 => {
                let e = rng.below(elements);
                let rep = &mut replicas[r];
                if let Some(tags) = rep.adds.get(&e) {
                    rep.removed.entry(e).or_default().extend(tags);
                }
            }
            _ => {
                let q = rng.below(n);
                if q != r {
                    let [a, b] = replicas.get_disjoint_mut([r, q]).expect("distinct");
                    a.merge(b);
                }
            }
        }
    }
    let (first, rest) = replicas.split_first_mut().expect("a replica");
    for q in rest.iter() {
        first.merge(q);
    }
    let v = first.counter.iter().sum::<u64>() % P;
    let (mut c, mut d) = (0, 0);
    for e in 0..elements {
        let live = first.live(e) as u64;
        if live > 0 {
            c += 1;
            d = (d + (e as u64 + 1) * live) % P;
        }
    }
    println!("{v} {c} {d}");
}
