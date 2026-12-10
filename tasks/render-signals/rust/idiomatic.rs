//! render-signals, idiomatic: dependency and dependent lists per signal, a
//! map of each batch's writes, a set of queued ids and a min-heap by id.

use std::cmp::Reverse;
use std::collections::{BinaryHeap, HashMap, HashSet};
use std::{env, fs};

const P: u64 = 1_000_003;

struct Rng(u64);

impl Rng {
    fn below(&mut self, k: usize) -> usize {
        self.0 = self.0 * 48_271 % 2_147_483_647;
        (self.0 % k as u64) as usize
    }
}

struct Derived {
    deps: Vec<usize>,
    op: usize,
}

impl Derived {
    fn eval(&self, values: &[u64]) -> u64 {
        let vals = self.deps.iter().map(|&d| values[d]);
        match self.op {
            0 => vals.sum::<u64>() % 1000,
            1 => vals.max().unwrap_or(0),
            _ => (3 * values[self.deps[0]] + values[self.deps[self.deps.len() - 1]]) % 1000,
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: render-signals <input>");
    let text = fs::read_to_string(path).expect("read input");
    let nums: Vec<usize> = text
        .split_whitespace()
        .map(|w| w.parse().expect("a number"))
        .collect();
    let (seed, n, batches, batch) = (nums[0], nums[1], nums[2], nums[3]);
    let sources = n / 8;
    let mut rng = Rng(seed as u64);
    let mut values: Vec<u64> = (0..sources).map(|_| rng.below(1000) as u64).collect();
    let mut derived = Vec::with_capacity(n - sources);
    for i in sources..n {
        let k = 1 + rng.below(3);
        let deps = (0..k).map(|_| rng.below(i)).collect();
        derived.push(Derived {
            deps,
            op: rng.below(3),
        });
    }
    let mut dependents: Vec<Vec<usize>> = vec![Vec::new(); n];
    for (i, d) in derived.iter().enumerate() {
        values.push(d.eval(&values));
        for &dep in &d.deps {
            dependents[dep].push(sources + i);
        }
    }

    let (mut r, mut h) = (0u64, 0u64);
    for _ in 0..batches {
        let mut writes = HashMap::new();
        for _ in 0..batch {
            let s = rng.below(sources);
            writes.insert(s, rng.below(1000) as u64);
        }
        let mut queue = BinaryHeap::new();
        let mut queued = HashSet::new();
        for (s, v) in writes {
            if values[s] != v {
                values[s] = v;
                h = (h + (s as u64 + 1) * (v + 1)) % P;
                let fresh = dependents[s].iter().filter(|&&d| queued.insert(d));
                queue.extend(fresh.map(|&d| Reverse(d)));
            }
        }
        while let Some(Reverse(i)) = queue.pop() {
            r += 1;
            let v = derived[i - sources].eval(&values);
            if v != values[i] {
                values[i] = v;
                h = (h + (i as u64 + 1) * (v + 1)) % P;
                let fresh = dependents[i].iter().filter(|&&d| queued.insert(d));
                queue.extend(fresh.map(|&d| Reverse(d)));
            }
        }
    }
    let f = values
        .iter()
        .enumerate()
        .fold(0, |f, (i, &v)| (f + (i as u64 + 1) * v) % P);
    println!("{r} {h} {f}");
}
