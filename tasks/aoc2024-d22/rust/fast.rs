//! aoc2024-d22, fast: flat arrays of 19^4 totals and buyer stamps, indexed by
//! a rolling base-19 number of the last four changes.

use std::{env, fs};

const P: u32 = 1_000_003;
const MASK: u32 = (1 << 24) - 1;
const SEQS: usize = 19 * 19 * 19 * 19;

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d22 <input>");
    let text = fs::read(path).expect("read input");
    let mut totals = vec![0u32; SEQS];
    // stamp[k] == buyer + 1 marks sequence k as already offered to this buyer.
    let mut stamp = vec![0u32; SEQS];
    let mut sum = 0;
    let mut buyer = 0;
    for line in text.split(|&b| b == b'\n') {
        if line.is_empty() {
            continue;
        }
        let mut s = line
            .iter()
            .filter(|b| b.is_ascii_digit())
            .fold(0u32, |n, &b| n * 10 + (b - b'0') as u32);
        buyer += 1;
        let mut price = s % 10;
        let mut key = 0usize;
        for i in 0..2000 {
            s = (s ^ (s << 6)) & MASK;
            s ^= s >> 5;
            s = (s ^ (s << 11)) & MASK;
            let p = s % 10;
            key = (key * 19 + (p + 9 - price) as usize) % SEQS;
            price = p;
            if i >= 3 && stamp[key] != buyer {
                stamp[key] = buyer;
                totals[key] += p;
            }
        }
        sum = (sum + s) % P;
    }
    println!("{sum} {}", totals.iter().max().unwrap_or(&0));
}
