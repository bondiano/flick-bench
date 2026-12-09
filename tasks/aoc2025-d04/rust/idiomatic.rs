//! aoc2025-d04, idiomatic: a hash set of roll positions, a hash map of
//! neighbour counts and a `VecDeque` worklist.

use std::collections::{HashMap, HashSet, VecDeque};
use std::{env, fs};

const NEIGHBOURS: [(i32, i32); 8] = [
    (-1, -1),
    (0, -1),
    (1, -1),
    (-1, 0),
    (1, 0),
    (-1, 1),
    (0, 1),
    (1, 1),
];

/// The rolls around `(x, y)`.
fn near(rolls: &HashSet<(i32, i32)>, (x, y): (i32, i32)) -> impl Iterator<Item = (i32, i32)> {
    NEIGHBOURS
        .iter()
        .map(move |&(dx, dy)| (x + dx, y + dy))
        .filter(|n| rolls.contains(n))
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2025-d04 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let mut rolls: HashSet<(i32, i32)> = text
        .lines()
        .enumerate()
        .flat_map(|(y, line)| {
            line.bytes()
                .enumerate()
                .filter(|&(_, b)| b == b'@')
                .map(move |(x, _)| (x as i32, y as i32))
        })
        .collect();
    let mut counts: HashMap<(i32, i32), u32> = rolls
        .iter()
        .map(|&p| (p, near(&rolls, p).count() as u32))
        .collect();
    let mut queue: VecDeque<(i32, i32)> = counts
        .iter()
        .filter(|&(_, &c)| c < 4)
        .map(|(&p, _)| p)
        .collect();
    let accessible = queue.len();
    let mut removed = 0;
    while let Some(p) = queue.pop_front() {
        rolls.remove(&p);
        removed += 1;
        for n in near(&rolls, p) {
            let c = counts.get_mut(&n).expect("a count per roll");
            *c -= 1;
            if *c == 3 {
                queue.push_back(n);
            }
        }
    }
    println!("{accessible} {removed}");
}
