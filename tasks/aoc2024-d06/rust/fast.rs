//! aoc2024-d06, fast: flat byte grid, direction bit sets with generation stamps.

use std::{env, fs};

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d06 <input>");
    let text = fs::read(path).expect("read input");
    let width = text.iter().position(|&b| b == b'\n').expect("a line");
    let mut grid: Vec<u8> = text
        .iter()
        .copied()
        .filter(|&b| b != b'\n' && b != b'\r')
        .collect();
    let height = grid.len() / width;
    let start = grid.iter().position(|&b| b == b'^').expect("a start");
    let (w, h) = (width as isize, height as isize);
    let steps: [(isize, isize); 4] = [(0, -1), (1, 0), (0, 1), (-1, 0)];
    // stamp[i] == generation marks cell i as seen in this walk; dirs[i] holds its direction bits.
    let mut stamp = vec![0u32; width * height];
    let mut dirs = vec![0u8; width * height];
    let mut generation = 0u32;
    let mut run = |grid: &[u8], record: Option<&mut Vec<usize>>| -> bool {
        generation += 1;
        let (mut x, mut y, mut d) = ((start % width) as isize, (start / width) as isize, 0usize);
        let mut record = record;
        loop {
            let i = (y * w + x) as usize;
            if stamp[i] != generation {
                stamp[i] = generation;
                dirs[i] = 0;
                if let Some(cells) = record.as_deref_mut() {
                    cells.push(i);
                }
            }
            if dirs[i] & (1 << d) != 0 {
                return false;
            }
            dirs[i] |= 1 << d;
            let (nx, ny) = (x + steps[d].0, y + steps[d].1);
            if nx < 0 || ny < 0 || nx >= w || ny >= h {
                return true;
            }
            if grid[(ny * w + nx) as usize] == b'#' {
                d = (d + 1) & 3;
            } else {
                (x, y) = (nx, ny);
            }
        }
    };
    let mut path = Vec::new();
    run(&grid, Some(&mut path));
    let mut loops = 0;
    for &c in &path {
        if c == start {
            continue;
        }
        grid[c] = b'#';
        if !run(&grid, None) {
            loops += 1;
        }
        grid[c] = b'.';
    }
    println!("{} {}", path.len(), loops);
}
