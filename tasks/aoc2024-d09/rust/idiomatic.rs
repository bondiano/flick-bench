//! aoc2024-d09, idiomatic: a block list with two pointers for part 1; file
//! and gap span lists with a linear search for part 2, empty gaps removed.

use std::{env, fs, iter};

#[derive(Clone, Copy)]
struct Span {
    start: u64,
    len: u64,
}

/// The checksum after moving single blocks.
fn compact_blocks(digits: &[u64]) -> u64 {
    let mut blocks: Vec<Option<u64>> = Vec::new();
    for (i, &d) in digits.iter().enumerate() {
        let id = (i % 2 == 0).then_some(i as u64 / 2);
        blocks.extend(iter::repeat_n(id, d as usize));
    }
    let (mut left, mut right) = (0, blocks.len() - 1);
    loop {
        while left < right && blocks[left].is_some() {
            left += 1;
        }
        while left < right && blocks[right].is_none() {
            right -= 1;
        }
        if left >= right {
            break;
        }
        blocks.swap(left, right);
    }
    blocks
        .iter()
        .enumerate()
        .filter_map(|(p, id)| id.map(|id| p as u64 * id))
        .sum()
}

/// The checksum after moving whole files.
fn compact_files(digits: &[u64]) -> u64 {
    let (mut files, mut gaps) = (Vec::new(), Vec::new());
    let mut pos = 0;
    for (i, &d) in digits.iter().enumerate() {
        let span = Span { start: pos, len: d };
        if i % 2 == 0 {
            files.push(span);
        } else if d > 0 {
            gaps.push(span);
        }
        pos += d;
    }
    for file in files.iter_mut().rev() {
        let fit = gaps
            .iter()
            .take_while(|g| g.start < file.start)
            .position(|g| g.len >= file.len);
        if let Some(j) = fit {
            let gap = &mut gaps[j];
            file.start = gap.start;
            gap.start += file.len;
            gap.len -= file.len;
            if gap.len == 0 {
                gaps.remove(j);
            }
        }
    }
    files
        .iter()
        .enumerate()
        .map(|(id, f)| id as u64 * (f.start..f.start + f.len).sum::<u64>())
        .sum()
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d09 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let digits: Vec<u64> = text.trim().bytes().map(|b| u64::from(b - b'0')).collect();
    println!("{} {}", compact_blocks(&digits), compact_files(&digits));
}
