//! aoc2024-d11, idiomatic: a hash map from stone value to count, rebuilt every blink.

use std::collections::HashMap;
use std::{env, fs};

const P: u64 = 1_000_003;

/// The stones that `n` becomes after one blink.
fn blink_one(n: u64) -> Vec<u64> {
    if n == 0 {
        return vec![1];
    }
    let digits = n.to_string();
    if digits.len().is_multiple_of(2) {
        let (left, right) = digits.split_at(digits.len() / 2);
        vec![left.parse().unwrap(), right.parse().unwrap()]
    } else {
        vec![n * 2024]
    }
}

fn blink(stones: &HashMap<u64, u64>) -> HashMap<u64, u64> {
    let mut next = HashMap::new();
    for (&n, &count) in stones {
        for m in blink_one(n) {
            let c = next.entry(m).or_insert(0);
            *c = (*c + count) % P;
        }
    }
    next
}

fn total(stones: &HashMap<u64, u64>) -> u64 {
    stones.values().fold(0, |acc, c| (acc + c) % P)
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d11 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let mut nums = text
        .split_whitespace()
        .map(|w| w.parse::<u64>().expect("a number"));
    let blinks = nums.next().expect("a blink count");
    let mut stones: HashMap<u64, u64> = HashMap::new();
    for n in nums {
        *stones.entry(n).or_insert(0) += 1;
    }
    let mut part1 = 0;
    for i in 1..=blinks {
        stones = blink(&stones);
        if i == 25 {
            part1 = total(&stones);
        }
    }
    println!("{part1} {}", total(&stones));
}
