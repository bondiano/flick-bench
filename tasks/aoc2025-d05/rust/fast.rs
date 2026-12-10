//! aoc2025-d05, fast: starts and ends in two flat arrays, each sorted in
//! place; a sweep writes the merged ranges over their fronts; ids are parsed
//! from the bytes and binary-searched without allocation.

use std::{env, fs};

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d05 <input>");
    let text = fs::read(path).expect("read input");
    let split = text
        .windows(2)
        .position(|w| w == b"\n\n")
        .expect("a blank line");
    let count = text[..=split].iter().filter(|&&b| b == b'\n').count();
    let (mut starts, mut ends) = (Vec::with_capacity(count), Vec::with_capacity(count));
    let mut n = 0u64;
    for &b in &text[..=split] {
        match b {
            b'-' => starts.push(n),
            b'\n' => ends.push(n),
            _ => {
                n = n * 10 + u64::from(b - b'0');
                continue;
            }
        }
        n = 0;
    }
    starts.sort_unstable();
    ends.sort_unstable();
    // The k-th smallest start never exceeds the k-th smallest end, so a
    // merged range ends at end k - 1 exactly when start k lies past it.
    let mut m = 0;
    for k in 1..count {
        if starts[k] > ends[k - 1] {
            ends[m] = ends[k - 1];
            m += 1;
            starts[m] = starts[k];
        }
    }
    ends[m] = ends[count - 1];
    m += 1;
    let (starts, ends) = (&starts[..m], &ends[..m]);
    let mut fresh = 0;
    let mut id = 0u64;
    for &b in &text[split + 2..] {
        if b == b'\n' {
            let i = starts.partition_point(|&a| a <= id);
            if i > 0 && id <= ends[i - 1] {
                fresh += 1;
            }
            id = 0;
        } else {
            id = id * 10 + u64::from(b - b'0');
        }
    }
    let total: u64 = starts.iter().zip(ends).map(|(a, b)| b - a + 1).sum();
    println!("{fresh} {total}");
}
