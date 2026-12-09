//! aoc2025-d07, fast: two flat arrays of path counts, swapped between rows.

use std::{env, fs, mem};

const P: u32 = 1_000_003;

/// `a + b` reduced into `1..=P`, for `a` in `0..=P` and `b` in `1..=P`.
fn add(a: u32, b: u32) -> u32 {
    let s = a + b;
    if s > P { s - P } else { s }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d07 <input>");
    let text = fs::read(path).expect("read input");
    let width = text.iter().position(|&b| b == b'\n').expect("a line");
    let height = text.len() / (width + 1);
    let start = text[..width]
        .iter()
        .position(|&b| b == b'S')
        .expect("a start");
    // A count is kept in 1..=P (P standing for 0), so 0 marks a column without a beam.
    let mut cur = vec![0u32; width];
    let mut next = vec![0u32; width];
    cur[start] = 1;
    let mut hit = 0;
    for y in 1..height {
        let row = &text[y * (width + 1)..][..width];
        for x in 0..width {
            let n = cur[x];
            if n == 0 {
                continue;
            }
            cur[x] = 0;
            if row[x] == b'^' {
                hit += 1;
                next[x - 1] = add(next[x - 1], n);
                next[x + 1] = add(next[x + 1], n);
            } else {
                next[x] = add(next[x], n);
            }
        }
        mem::swap(&mut cur, &mut next);
    }
    let total = cur.iter().fold(0, |sum, &n| (sum + n) % P);
    println!("{hit} {total}");
}
