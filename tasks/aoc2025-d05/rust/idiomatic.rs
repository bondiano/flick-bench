//! aoc2025-d05, idiomatic: (start, end) pairs sorted with the library sort,
//! merged into disjoint ranges, and a binary search per id.

use std::{env, fs};

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d05 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let (ranges, ids) = text.split_once("\n\n").expect("a blank line");
    let mut ranges: Vec<(u64, u64)> = ranges
        .lines()
        .map(|line| {
            let (a, b) = line.split_once('-').expect("a-b");
            (a.parse().expect("a number"), b.parse().expect("a number"))
        })
        .collect();
    ranges.sort_unstable();
    let mut merged: Vec<(u64, u64)> = Vec::new();
    for (a, b) in ranges {
        match merged.last_mut() {
            Some(last) if a <= last.1 => last.1 = last.1.max(b),
            _ => merged.push((a, b)),
        }
    }
    let fresh = ids
        .lines()
        .map(|line| line.parse::<u64>().expect("a number"))
        .filter(|&id| {
            let i = merged.partition_point(|&(a, _)| a <= id);
            i > 0 && id <= merged[i - 1].1
        })
        .count();
    let total: u64 = merged.iter().map(|&(a, b)| b - a + 1).sum();
    println!("{fresh} {total}");
}
