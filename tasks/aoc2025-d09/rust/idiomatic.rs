//! aoc2025-d09, idiomatic: compressed coordinates with a hash map from
//! coordinate to index, a grid of flags and a grid of prefix sums as vectors
//! of rows, and every pair of red tiles.

use std::collections::HashMap;
use std::{env, fs};

/// The sorted distinct values `c` and `c + 1` of the coordinates `c`, with
/// the index of each: compressed cell `i` is the tile range
/// `values[i] ..< values[i + 1]`.
fn compress(coords: impl Iterator<Item = i64>) -> (Vec<i64>, HashMap<i64, usize>) {
    let mut values: Vec<i64> = coords.flat_map(|c| [c, c + 1]).collect();
    values.sort_unstable();
    values.dedup();
    let index = values.iter().enumerate().map(|(i, &c)| (c, i)).collect();
    (values, index)
}

/// A vertical edge of the polygon: its column and its lowest and highest rows.
struct Edge {
    x: i64,
    lo: i64,
    hi: i64,
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d09 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let red: Vec<(i64, i64)> = text
        .lines()
        .filter(|l| !l.is_empty())
        .map(|l| {
            let (x, y) = l.split_once(',').expect("x,y");
            (x.parse().expect("x"), y.parse().expect("y"))
        })
        .collect();
    let n = red.len();
    let (_, x_index) = compress(red.iter().map(|p| p.0));
    let (ys, y_index) = compress(red.iter().map(|p| p.1));
    let edges: Vec<Edge> = (0..n)
        .map(|i| (red[i], red[(i + 1) % n]))
        .filter(|(a, b)| a.0 == b.0)
        .map(|(a, b)| Edge {
            x: a.0,
            lo: a.1.min(b.1),
            hi: a.1.max(b.1),
        })
        .collect();

    // A tile of row `y` is in the polygon when it is in the closure of an
    // inside run of the line just above the row or of the line just below it.
    let mut inside = vec![vec![false; x_index.len()]; ys.len()];
    for (j, &y) in ys.iter().enumerate() {
        for above in [true, false] {
            let mut cuts: Vec<i64> = edges
                .iter()
                .filter(|e| {
                    if above {
                        e.lo <= y && y < e.hi
                    } else {
                        e.lo < y && y <= e.hi
                    }
                })
                .map(|e| e.x)
                .collect();
            cuts.sort_unstable();
            for run in cuts.chunks(2) {
                for cell in &mut inside[j][x_index[&run[0]]..=x_index[&run[1]]] {
                    *cell = true;
                }
            }
        }
    }

    // sums[j][i]: the inside cells in rows `..j` and columns `..i`.
    let mut sums = vec![vec![0i32; x_index.len() + 1]; ys.len() + 1];
    for (j, row) in inside.iter().enumerate() {
        for (i, &cell) in row.iter().enumerate() {
            sums[j + 1][i + 1] = sums[j][i + 1] + sums[j + 1][i] - sums[j][i] + i32::from(cell);
        }
    }
    let cells: Vec<(usize, usize)> = red.iter().map(|p| (x_index[&p.0], y_index[&p.1])).collect();
    let filled = |a: (usize, usize), b: (usize, usize)| {
        let (x0, x1) = (a.0.min(b.0), a.0.max(b.0) + 1);
        let (y0, y1) = (a.1.min(b.1), a.1.max(b.1) + 1);
        let count = sums[y1][x1] - sums[y0][x1] - sums[y1][x0] + sums[y0][x0];
        count as usize == (x1 - x0) * (y1 - y0)
    };

    let (mut part1, mut part2) = (0i64, 0i64);
    for a in 0..n {
        for b in a + 1..n {
            let (p, q) = (red[a], red[b]);
            let area = ((p.0 - q.0).abs() + 1) * ((p.1 - q.1).abs() + 1);
            part1 = part1.max(area);
            if filled(cells[a], cells[b]) {
                part2 = part2.max(area);
            }
        }
    }
    println!("{part1} {part2}");
}
