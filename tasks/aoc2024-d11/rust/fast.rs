//! aoc2024-d11, fast: two preallocated open-addressing tables swapped every
//! blink, cleared through their list of used slots; digit counts by a table
//! of powers of ten.

use std::{env, fs};

const P: u32 = 1_000_003;
const BITS: u32 = 14;
const EMPTY: u64 = u64::MAX;

/// `POW10[i] == 10^i`.
const POW10: [u64; 20] = {
    let mut t = [1u64; 20];
    let mut i = 1;
    while i < 20 {
        t[i] = t[i - 1] * 10;
        i += 1;
    }
    t
};

/// Stone value to count modulo `P`, with linear probing.
struct Table {
    keys: Vec<u64>,
    counts: Vec<u32>,
    used: Vec<usize>,
}

impl Table {
    fn new() -> Self {
        Table {
            keys: vec![EMPTY; 1 << BITS],
            counts: vec![0; 1 << BITS],
            used: Vec::with_capacity(1 << (BITS - 1)),
        }
    }

    fn add(&mut self, key: u64, count: u32) {
        let mask = (1 << BITS) - 1;
        let mut i = (key.wrapping_mul(0x9E37_79B9_7F4A_7C15) >> (64 - BITS)) as usize;
        loop {
            if self.keys[i] == key {
                let c = self.counts[i] + count;
                self.counts[i] = if c >= P { c - P } else { c };
                return;
            }
            if self.keys[i] == EMPTY {
                assert!(
                    self.used.len() < 1 << (BITS - 1),
                    "table more than half full"
                );
                self.keys[i] = key;
                self.counts[i] = count;
                self.used.push(i);
                return;
            }
            i = (i + 1) & mask;
        }
    }

    fn clear(&mut self) {
        for &i in &self.used {
            self.keys[i] = EMPTY;
        }
        self.used.clear();
    }

    fn total(&self) -> u32 {
        self.used
            .iter()
            .fold(0, |acc, &i| (acc + self.counts[i]) % P)
    }
}

fn blink(from: &Table, to: &mut Table) {
    to.clear();
    for &i in &from.used {
        let (n, count) = (from.keys[i], from.counts[i]);
        if n == 0 {
            to.add(1, count);
            continue;
        }
        let mut digits = 1;
        while digits < 20 && n >= POW10[digits] {
            digits += 1;
        }
        if digits.is_multiple_of(2) {
            let div = POW10[digits / 2];
            to.add(n / div, count);
            to.add(n % div, count);
        } else {
            to.add(n * 2024, count);
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d11 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let mut nums = text
        .split_whitespace()
        .map(|w| w.parse::<u64>().expect("a number"));
    let blinks = nums.next().expect("a blink count");
    let mut cur = Table::new();
    let mut next = Table::new();
    for n in nums {
        cur.add(n, 1);
    }
    let mut part1 = 0;
    for i in 1..=blinks {
        blink(&cur, &mut next);
        std::mem::swap(&mut cur, &mut next);
        if i == 25 {
            part1 = cur.total();
        }
    }
    println!("{part1} {}", cur.total());
}
