//! aoc2024-d22, idiomatic: a hash map of totals keyed by the four changes and
//! a hash set of the sequences each buyer has already offered.

use std::collections::{HashMap, HashSet};
use std::{env, fs};

const P: u32 = 1_000_003;
const MASK: u32 = (1 << 24) - 1;

fn next(s: u32) -> u32 {
    let s = (s ^ (s << 6)) & MASK;
    let s = (s ^ (s >> 5)) & MASK;
    (s ^ (s << 11)) & MASK
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d22 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let mut sum = 0;
    let mut totals: HashMap<(i8, i8, i8, i8), u32> = HashMap::new();
    for line in text.lines() {
        let mut s: u32 = line.trim().parse().expect("a secret");
        let mut prices = vec![(s % 10) as i8];
        for _ in 0..2000 {
            s = next(s);
            prices.push((s % 10) as i8);
        }
        sum = (sum + s) % P;
        let changes: Vec<i8> = prices.windows(2).map(|w| w[1] - w[0]).collect();
        let mut seen = HashSet::new();
        for (i, c) in changes.windows(4).enumerate() {
            let key = (c[0], c[1], c[2], c[3]);
            if seen.insert(key) {
                *totals.entry(key).or_default() += prices[i + 4] as u32;
            }
        }
    }
    let best = totals.values().max().copied().unwrap_or(0);
    println!("{sum} {best}");
}
