//! aoc2024-d20, idiomatic: a hash map from track positions to their distance
//! from the start, and a scan of the diamond around every track cell.

use std::collections::HashMap;
use std::{env, fs};

const MIN_SAVING: i32 = 100;

type Pos = (i32, i32);

/// The distance from the start of every track cell, by one walk along the
/// track from `S` to `E`.
fn distances(rows: &[&[u8]]) -> HashMap<Pos, i32> {
    let find = |c: u8| {
        rows.iter()
            .enumerate()
            .find_map(|(y, row)| {
                row.iter()
                    .position(|&b| b == c)
                    .map(|x| (x as i32, y as i32))
            })
            .expect("the cell is in the grid")
    };
    let is_track = |(x, y): Pos| rows[y as usize][x as usize] != b'#';
    let (start, end) = (find(b'S'), find(b'E'));
    let mut dist = HashMap::from([(start, 0)]);
    let (mut prev, mut cur) = (start, start);
    while cur != end {
        let (x, y) = cur;
        let next = [(x + 1, y), (x, y + 1), (x - 1, y), (x, y - 1)]
            .into_iter()
            .find(|&p| p != prev && is_track(p))
            .expect("the track goes on");
        dist.insert(next, dist[&cur] + 1);
        (prev, cur) = (cur, next);
    }
    dist
}

/// The number of shortcuts of at most `radius` steps that save at least
/// `MIN_SAVING` steps.
fn shortcuts(dist: &HashMap<Pos, i32>, radius: i32) -> usize {
    let mut count = 0;
    for (&(x, y), &from) in dist {
        for dy in -radius..=radius {
            let rest = radius - dy.abs();
            for dx in -rest..=rest {
                if let Some(&to) = dist.get(&(x + dx, y + dy))
                    && to - from - (dx.abs() + dy.abs()) >= MIN_SAVING
                {
                    count += 1;
                }
            }
        }
    }
    count
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d20 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let rows: Vec<&[u8]> = text.lines().map(str::as_bytes).collect();
    let dist = distances(&rows);
    println!("{} {}", shortcuts(&dist, 2), shortcuts(&dist, 20));
}
