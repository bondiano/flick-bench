//! aoc2024-d09, fast: two pointers over a flat block array for part 1; for
//! part 2, nine binary min-heaps of gap starts, heap `k` holding the gaps of
//! length exactly `k`.

use std::cmp::Reverse;
use std::collections::BinaryHeap;
use std::{env, fs};

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d09 <input>");
    let text = fs::read(path).expect("read input");
    let digits: Vec<usize> = text
        .iter()
        .take_while(|b| b.is_ascii_digit())
        .map(|&b| usize::from(b - b'0'))
        .collect();

    // Part 1: blocks[p] is the file at p or -1; positions >= right are consumed.
    let total: usize = digits.iter().sum();
    let mut blocks = vec![-1i32; total];
    let mut starts = Vec::with_capacity(digits.len());
    let mut pos = 0;
    for (i, &d) in digits.iter().enumerate() {
        if i % 2 == 0 {
            blocks[pos..pos + d].fill((i / 2) as i32);
        }
        starts.push(pos);
        pos += d;
    }
    let mut part1 = 0u64;
    let (mut left, mut right) = (0, total);
    while left < right {
        let id = blocks[left];
        if id >= 0 {
            part1 += (left as u64) * id as u64;
        } else {
            right -= 1;
            while right > left && blocks[right] < 0 {
                right -= 1;
            }
            if right == left {
                break;
            }
            part1 += (left as u64) * blocks[right] as u64;
        }
        left += 1;
    }

    // Part 2: gaps are pushed in increasing start order.
    let mut heaps: [BinaryHeap<Reverse<usize>>; 10] = Default::default();
    for i in (1..digits.len()).step_by(2) {
        if digits[i] > 0 {
            heaps[digits[i]].push(Reverse(starts[i]));
        }
    }
    let mut part2 = 0u64;
    for i in (0..digits.len()).step_by(2).rev() {
        let (len, mut start) = (digits[i], starts[i]);
        let mut best = (start, 0);
        for (k, heap) in heaps.iter().enumerate().skip(len) {
            if let Some(&Reverse(s)) = heap.peek()
                && s < best.0
            {
                best = (s, k);
            }
        }
        if best.1 > 0 {
            heaps[best.1].pop();
            start = best.0;
            if best.1 > len {
                heaps[best.1 - len].push(Reverse(start + len));
            }
        }
        let sum = (len * start + len * (len - 1) / 2) as u64;
        part2 += (i / 2) as u64 * sum;
    }
    println!("{part1} {part2}");
}
