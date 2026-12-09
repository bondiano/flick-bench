//! aoc2024-d12, fast: a flat byte grid with a border of zero bytes (stride
//! `W + 2`), so neighbours need no bounds checks; a visited array and one
//! preallocated stack.

use std::{env, fs};

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d12 <input>");
    let text = fs::read(path).expect("read input");
    let w = text.iter().position(|&b| b == b'\n').expect("a line");
    let h = text.len() / (w + 1);
    let stride = w + 2;
    let mut grid = vec![0u8; stride * (h + 2)];
    for y in 0..h {
        let row = (y + 1) * stride + 1;
        grid[row..row + w].copy_from_slice(&text[y * (w + 1)..y * (w + 1) + w]);
    }
    let mut seen = vec![false; grid.len()];
    let mut stack: Vec<usize> = Vec::with_capacity(w * h);
    let (mut price, mut discounted) = (0u32, 0u32);
    for y in 1..=h {
        for x in 1..=w {
            let start = y * stride + x;
            if seen[start] {
                continue;
            }
            let c = grid[start];
            seen[start] = true;
            stack.push(start);
            let (mut area, mut perimeter, mut corners) = (0u32, 0u32, 0u32);
            while let Some(i) = stack.pop() {
                area += 1;
                let (n, e, s, wst) = (i - stride, i + 1, i + stride, i - 1);
                let (bn, be, bs, bw) = (grid[n] == c, grid[e] == c, grid[s] == c, grid[wst] == c);
                perimeter += 4 - (bn as u32 + be as u32 + bs as u32 + bw as u32);
                // A corner on each diagonal: outer when both sides towards it
                // leave the region, inner when both stay and the diagonal leaves.
                corners += ((!bn && !be) || (bn && be && grid[n + 1] != c)) as u32
                    + ((!be && !bs) || (be && bs && grid[s + 1] != c)) as u32
                    + ((!bs && !bw) || (bs && bw && grid[s - 1] != c)) as u32
                    + ((!bw && !bn) || (bw && bn && grid[n - 1] != c)) as u32;
                for (j, same) in [(n, bn), (e, be), (s, bs), (wst, bw)] {
                    if same && !seen[j] {
                        seen[j] = true;
                        stack.push(j);
                    }
                }
            }
            price += area * perimeter;
            discounted += area * corners;
        }
    }
    println!("{price} {discounted}");
}
