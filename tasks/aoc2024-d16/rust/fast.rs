//! aoc2024-d16, fast: flat cost arrays over states `cell * 4 + facing` and a
//! hand-written binary heap of packed keys `cost << shift | state`.

use std::{env, fs};

const UNSEEN: u32 = u32::MAX;

/// A binary min-heap of packed keys in a flat vector.
struct Heap(Vec<u64>);

impl Heap {
    fn push(&mut self, key: u64) {
        let h = &mut self.0;
        let mut i = h.len();
        h.push(key);
        while i > 0 {
            let parent = (i - 1) / 2;
            if h[parent] <= key {
                break;
            }
            h[i] = h[parent];
            i = parent;
        }
        h[i] = key;
    }

    fn pop(&mut self) -> Option<u64> {
        let h = &mut self.0;
        let last = h.pop()?;
        if h.is_empty() {
            return Some(last);
        }
        let top = h[0];
        let n = h.len();
        let mut i = 0;
        loop {
            let mut child = 2 * i + 1;
            if child >= n {
                break;
            }
            if child + 1 < n && h[child + 1] < h[child] {
                child += 1;
            }
            if h[child] >= last {
                break;
            }
            h[i] = h[child];
            i = child;
        }
        h[i] = last;
        Some(top)
    }
}

/// The cheapest cost of every state from the `seeds` (at cost 0), where a
/// step moves from cell `c` facing `d` to `c + steps[d]`.
fn search(grid: &[u8], seeds: &[usize], steps: [isize; 4], heap: &mut Heap) -> Vec<u32> {
    let states = grid.len() * 4;
    let shift = usize::BITS - (states - 1).leading_zeros();
    let mask = (1u64 << shift) - 1;
    let mut dist = vec![UNSEEN; states];
    for &s in seeds {
        dist[s] = 0;
        heap.push(s as u64);
    }
    while let Some(key) = heap.pop() {
        let (cost, s) = ((key >> shift) as u32, (key & mask) as usize);
        if cost > dist[s] {
            continue;
        }
        let (c, d) = (s >> 2, s & 3);
        let ahead = c.wrapping_add_signed(steps[d]);
        let mut relax = |t: usize, next: u32| {
            if next < dist[t] {
                dist[t] = next;
                heap.push((next as u64) << shift | t as u64);
            }
        };
        if grid[ahead] != b'#' {
            relax(ahead * 4 + d, cost + 1);
        }
        relax(c * 4 + ((d + 1) & 3), cost + 1000);
        relax(c * 4 + ((d + 3) & 3), cost + 1000);
    }
    dist
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d16 <input>");
    let text = fs::read(path).expect("read input");
    let width = text.iter().position(|&b| b == b'\n').expect("a line");
    let grid: Vec<u8> = text
        .iter()
        .copied()
        .filter(|&b| b != b'\n' && b != b'\r')
        .collect();
    let start = grid.iter().position(|&b| b == b'S').expect("a start");
    let end = grid.iter().position(|&b| b == b'E').expect("an end");
    let w = width as isize;
    let steps = [1, w, -1, -w];
    let mut heap = Heap(Vec::new());
    let forward = search(&grid, &[start * 4], steps, &mut heap);
    let ends = [end * 4, end * 4 + 1, end * 4 + 2, end * 4 + 3];
    let backward = search(&grid, &ends, steps.map(|s| -s), &mut heap);
    let best = ends
        .iter()
        .map(|&s| forward[s])
        .min()
        .expect("four facings");
    let on_path = |s: usize| {
        forward[s] != UNSEEN && backward[s] != UNSEEN && forward[s] + backward[s] == best
    };
    let tiles = (0..grid.len())
        .filter(|&c| (0..4).any(|d| on_path(c * 4 + d)))
        .count();
    println!("{best} {tiles}");
}
