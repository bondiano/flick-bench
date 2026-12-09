//! aoc2025-d04, fast: flat arrays with a border of empty cells (stride
//! `W + 2`), so neighbours need no bounds checks; a count array and one
//! preallocated queue.

use std::{env, fs};

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d04 <input>");
    let text = fs::read(path).expect("read input");
    let w = text.iter().position(|&b| b == b'\n').expect("a line");
    let h = text.len() / (w + 1);
    let stride = w + 2;
    let mut roll = vec![false; stride * (h + 2)];
    for y in 0..h {
        for x in 0..w {
            roll[(y + 1) * stride + x + 1] = text[y * (w + 1) + x] == b'@';
        }
    }
    let offsets = [
        -(stride as isize) - 1,
        -(stride as isize),
        -(stride as isize) + 1,
        -1,
        1,
        stride as isize - 1,
        stride as isize,
        stride as isize + 1,
    ];
    let mut count = vec![0u8; roll.len()];
    let mut queue: Vec<u32> = Vec::with_capacity(w * h);
    for y in 1..=h {
        for i in y * stride + 1..=y * stride + w {
            if roll[i] {
                let c = offsets
                    .iter()
                    .filter(|&&d| roll[i.wrapping_add_signed(d)])
                    .count() as u8;
                count[i] = c;
                if c < 4 {
                    queue.push(i as u32);
                }
            }
        }
    }
    let accessible = queue.len();
    let mut head = 0;
    while head < queue.len() {
        let i = queue[head] as usize;
        head += 1;
        roll[i] = false;
        for d in offsets {
            let j = i.wrapping_add_signed(d);
            if roll[j] {
                count[j] -= 1;
                if count[j] == 3 {
                    queue.push(j as u32);
                }
            }
        }
    }
    println!("{accessible} {head}");
}
