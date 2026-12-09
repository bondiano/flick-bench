//! aoc2024-d16, idiomatic: `BinaryHeap` of (cost, state) and hash maps of
//! states to costs.

use std::cmp::Reverse;
use std::collections::{BinaryHeap, HashMap, HashSet};
use std::{env, fs};

/// East, south, west, north: turning right adds 1.
const DIRS: [(i32, i32); 4] = [(1, 0), (0, 1), (-1, 0), (0, -1)];

#[derive(Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
struct State {
    x: i32,
    y: i32,
    dir: usize,
}

struct Grid {
    rows: Vec<Vec<u8>>,
}

impl Grid {
    fn find(&self, c: u8) -> (i32, i32) {
        self.rows
            .iter()
            .enumerate()
            .find_map(|(y, row)| {
                row.iter()
                    .position(|&b| b == c)
                    .map(|x| (x as i32, y as i32))
            })
            .expect("the cell is in the grid")
    }

    fn is_wall(&self, x: i32, y: i32) -> bool {
        self.rows[y as usize][x as usize] == b'#'
    }

    /// The states reachable in one move from `s`, with their costs; `sign`
    /// is 1 for steps forward and -1 for steps backward.
    fn moves(&self, s: State, sign: i32) -> Vec<(State, u32)> {
        let (dx, dy) = DIRS[s.dir];
        let (x, y) = (s.x + sign * dx, s.y + sign * dy);
        let mut out = vec![
            (
                State {
                    dir: (s.dir + 1) % 4,
                    ..s
                },
                1000,
            ),
            (
                State {
                    dir: (s.dir + 3) % 4,
                    ..s
                },
                1000,
            ),
        ];
        if !self.is_wall(x, y) {
            out.push((State { x, y, ..s }, 1));
        }
        out
    }

    /// The cheapest cost of every reachable state from the `seeds`.
    fn search(&self, seeds: &[State], sign: i32) -> HashMap<State, u32> {
        let mut dist = HashMap::new();
        let mut queue = BinaryHeap::new();
        for &s in seeds {
            dist.insert(s, 0);
            queue.push(Reverse((0, s)));
        }
        while let Some(Reverse((cost, s))) = queue.pop() {
            if cost > dist[&s] {
                continue;
            }
            for (next, step) in self.moves(s, sign) {
                let c = cost + step;
                if dist.get(&next).is_none_or(|&old| c < old) {
                    dist.insert(next, c);
                    queue.push(Reverse((c, next)));
                }
            }
        }
        dist
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d16 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let grid = Grid {
        rows: text.lines().map(|l| l.as_bytes().to_vec()).collect(),
    };
    let (sx, sy) = grid.find(b'S');
    let (ex, ey) = grid.find(b'E');
    let forward = grid.search(
        &[State {
            x: sx,
            y: sy,
            dir: 0,
        }],
        1,
    );
    let ends: Vec<State> = (0..4).map(|dir| State { x: ex, y: ey, dir }).collect();
    let backward = grid.search(&ends, -1);
    let best = ends
        .iter()
        .filter_map(|s| forward.get(s))
        .min()
        .copied()
        .expect("the end is reachable");
    let tiles: HashSet<(i32, i32)> = forward
        .iter()
        .filter(|&(s, f)| backward.get(s).is_some_and(|b| f + b == best))
        .map(|(s, _)| (s.x, s.y))
        .collect();
    println!("{best} {}", tiles.len());
}
