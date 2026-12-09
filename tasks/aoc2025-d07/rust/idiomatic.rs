//! aoc2025-d07, idiomatic: a hash map from beam column to its number of paths, one per row.

use std::collections::HashMap;
use std::{env, fs};

const P: u32 = 1_000_003;

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d07 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let rows: Vec<&[u8]> = text.lines().map(str::as_bytes).collect();
    let start = rows[0].iter().position(|&b| b == b'S').expect("a start");
    let mut beams = HashMap::from([(start, 1)]);
    let mut hit = 0;
    for row in &rows[1..] {
        let mut next = HashMap::new();
        for (&x, &paths) in &beams {
            let mut add = |x| {
                let n = next.entry(x).or_insert(0);
                *n = (*n + paths) % P;
            };
            if row[x] == b'^' {
                hit += 1;
                add(x - 1);
                add(x + 1);
            } else {
                add(x);
            }
        }
        beams = next;
    }
    let total = beams.values().fold(0, |sum, &n| (sum + n) % P);
    println!("{hit} {total}");
}
