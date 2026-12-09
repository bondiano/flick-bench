//! aoc2025-d09, fast: sorted coordinate arrays searched by bisection, the
//! vertical edges sorted by column once, one flat array of prefix sums.

use std::{env, fs};

/// The sorted distinct values `c` and `c + 1` of the coordinates `c`:
/// compressed cell `i` is the tile range `values[i] ..< values[i + 1]`.
fn compress(coords: impl Iterator<Item = i32>) -> Vec<i32> {
    let mut values: Vec<i32> = coords.flat_map(|c| [c, c + 1]).collect();
    values.sort_unstable();
    values.dedup();
    values
}

/// Sets `row` over the closures of the inside runs that `edges` (sorted by
/// column) cut from a line: an edge cuts it when `cuts(lo, hi)`.
fn mark(row: &mut [u8], edges: &[(usize, i32, i32)], cuts: impl Fn(i32, i32) -> bool) {
    let mut start = None;
    for &(c, lo, hi) in edges {
        if cuts(lo, hi) {
            match start.take() {
                None => start = Some(c),
                Some(s) => row[s..=c].fill(1),
            }
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d09 <input>");
    let text = fs::read(path).expect("read input");
    let mut red: Vec<(i32, i32)> = Vec::with_capacity(text.len() / 10);
    let (mut x, mut v) = (0, 0);
    for &b in &text {
        match b {
            b'0'..=b'9' => v = v * 10 + i32::from(b - b'0'),
            b',' => (x, v) = (v, 0),
            b'\n' => {
                red.push((x, v));
                v = 0;
            }
            _ => {}
        }
    }
    let n = red.len();
    let xs = compress(red.iter().map(|p| p.0));
    let ys = compress(red.iter().map(|p| p.1));
    let col = |x: i32| xs.binary_search(&x).expect("a corner column");
    let mut edges: Vec<(usize, i32, i32)> = (0..n)
        .filter(|&i| red[i].0 == red[(i + 1) % n].0)
        .map(|i| {
            let (a, b) = (red[i].1, red[(i + 1) % n].1);
            (col(red[i].0), a.min(b), a.max(b))
        })
        .collect();
    edges.sort_unstable();

    // sums[j * stride + i]: the inside cells in rows `..j` and columns `..i`.
    // A tile of row `y` is inside when it is in the closure of an inside run
    // of the line just above the row or of the line just below it.
    let (w, stride) = (xs.len(), xs.len() + 1);
    let mut sums = vec![0i32; (ys.len() + 1) * stride];
    let mut row = vec![0u8; w];
    for (j, &y) in ys.iter().enumerate() {
        row.fill(0);
        mark(&mut row, &edges, |lo, hi| lo <= y && y < hi);
        mark(&mut row, &edges, |lo, hi| lo < y && y <= hi);
        let (prev, base) = (j * stride, (j + 1) * stride);
        let mut acc = 0;
        for i in 0..w {
            acc += i32::from(row[i]);
            sums[base + i + 1] = sums[prev + i + 1] + acc;
        }
    }

    let cells: Vec<(i64, i64, usize, usize)> = red
        .iter()
        .map(|&(x, y)| {
            (
                i64::from(x),
                i64::from(y),
                col(x),
                ys.binary_search(&y).expect("a corner row"),
            )
        })
        .collect();
    let (mut part1, mut part2) = (0i64, 0i64);
    for (a, &(ax, ay, ac, ar)) in cells.iter().enumerate() {
        for &(bx, by, bc, br) in &cells[a + 1..] {
            let area = ((ax - bx).abs() + 1) * ((ay - by).abs() + 1);
            part1 = part1.max(area);
            let (c0, c1) = (ac.min(bc), ac.max(bc) + 1);
            let (r0, r1) = (ar.min(br), ar.max(br) + 1);
            let (lo, hi) = (r0 * stride, r1 * stride);
            let count = sums[hi + c1] - sums[lo + c1] - sums[hi + c0] + sums[lo + c0];
            if count as usize == (c1 - c0) * (r1 - r0) {
                part2 = part2.max(area);
            }
        }
    }
    println!("{part1} {part2}");
}
