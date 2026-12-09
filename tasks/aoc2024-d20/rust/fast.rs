//! aoc2024-d20, fast: distances in a flat array with a margin of `MARGIN`
//! wall cells around the grid, scanned with precomputed diamond offsets.

use std::{env, fs};

const MIN_SAVING: i32 = 100;
/// The largest shortcut radius: no diamond leaves the margin.
const MARGIN: usize = 20;
const WALL: i32 = -1;
const UNSEEN: i32 = i32::MAX;

/// The index offsets `dy * width + dx` of the diamond of `radius`, with
/// their distances.
fn diamond(radius: i32, width: usize) -> Vec<(isize, i32)> {
    let mut cells = Vec::with_capacity((2 * radius * radius + 2 * radius + 1) as usize);
    for dy in -radius..=radius {
        let rest = radius - dy.abs();
        for dx in -rest..=rest {
            cells.push((
                dy as isize * width as isize + dx as isize,
                dx.abs() + dy.abs(),
            ));
        }
    }
    cells
}

/// The number of shortcuts of at most `radius` steps that save at least
/// `MIN_SAVING` steps; walls hold `-1`, so they never save enough.
fn shortcuts(dist: &[i32], track: &[usize], radius: i32, width: usize) -> u32 {
    let offsets = diamond(radius, width);
    let mut count = 0;
    for &a in track {
        let from = dist[a] + MIN_SAVING;
        for &(o, d) in &offsets {
            if dist[a.wrapping_add_signed(o)] - d >= from {
                count += 1;
            }
        }
    }
    count
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d20 <input>");
    let text = fs::read(path).expect("read input");
    let n = text.iter().position(|&b| b == b'\n').expect("a line");
    let rows = text.len() / (n + 1);
    let width = n + 2 * MARGIN;
    let mut dist = vec![WALL; width * (rows + 2 * MARGIN)];
    let (mut start, mut end) = (0, 0);
    for y in 0..rows {
        for x in 0..n {
            let i = (y + MARGIN) * width + x + MARGIN;
            match text[y * (n + 1) + x] {
                b'#' => continue,
                b'S' => start = i,
                b'E' => end = i,
                _ => {}
            }
            dist[i] = UNSEEN;
        }
    }
    let steps = [1, width as isize, -1, -(width as isize)];
    let mut track = Vec::with_capacity(rows * n / 2);
    let mut cur = start;
    dist[cur] = 0;
    track.push(cur);
    while cur != end {
        let next = steps
            .iter()
            .map(|&s| cur.wrapping_add_signed(s))
            .find(|&c| dist[c] == UNSEEN)
            .expect("the track goes on");
        dist[next] = dist[cur] + 1;
        track.push(next);
        cur = next;
    }
    println!(
        "{} {}",
        shortcuts(&dist, &track, 2, width),
        shortcuts(&dist, &track, 20, width)
    );
}
