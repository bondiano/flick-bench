//! aoc2025-d08, fast: every pair packed into one u64 key (distance, i, j) in a
//! flat array sorted in place; flat parent and size arrays.

use std::{env, fs};

const BITS: u32 = 11;

fn find(parent: &mut [u32], mut i: u32) -> u32 {
    let mut root = i;
    while parent[root as usize] != root {
        root = parent[root as usize];
    }
    while parent[i as usize] != root {
        let next = parent[i as usize];
        parent[i as usize] = root;
        i = next;
    }
    root
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d08 <input>");
    let text = fs::read(path).expect("read input");
    let mut coords: Vec<i64> = Vec::with_capacity(text.len() / 6);
    let mut v = 0i64;
    for &b in &text {
        if b.is_ascii_digit() {
            v = v * 10 + i64::from(b - b'0');
        } else {
            coords.push(v);
            v = 0;
        }
    }
    let n = coords.len() / 3;
    assert!(n <= 1 << BITS, "at most 2048 boxes");
    let mut keys: Vec<u64> = Vec::with_capacity(n * (n - 1) / 2);
    for i in 0..n {
        let (x, y, z) = (coords[3 * i], coords[3 * i + 1], coords[3 * i + 2]);
        for j in i + 1..n {
            let q = &coords[3 * j..3 * j + 3];
            let (dx, dy, dz) = (x - q[0], y - q[1], z - q[2]);
            let d = (dx * dx + dy * dy + dz * dz) as u64;
            keys.push(d << (2 * BITS) | (i as u64) << BITS | j as u64);
        }
    }
    keys.sort_unstable();
    let mask = (1u64 << BITS) - 1;
    let mut parent: Vec<u32> = (0..n as u32).collect();
    let mut size = vec![1u32; n];
    let mut circuits = n;
    let (mut part1, mut part2) = (0u64, 0i64);
    for (k, &key) in keys.iter().enumerate() {
        if k == n {
            let mut top = [0u64; 3];
            for r in 0..n {
                if parent[r] == r as u32 {
                    let s = u64::from(size[r]);
                    if s > top[2] {
                        top[2] = s;
                        top.sort_unstable_by(|a, b| b.cmp(a));
                    }
                }
            }
            part1 = top[0] * top[1] * top[2];
        }
        let (i, j) = ((key >> BITS & mask) as u32, (key & mask) as u32);
        let (mut a, mut b) = (find(&mut parent, i) as usize, find(&mut parent, j) as usize);
        if a != b {
            if size[a] < size[b] {
                std::mem::swap(&mut a, &mut b);
            }
            parent[b] = a as u32;
            size[a] += size[b];
            circuits -= 1;
            if circuits == 1 {
                part2 = coords[3 * i as usize] * coords[3 * j as usize];
                break;
            }
        }
    }
    println!("{part1} {part2}");
}
