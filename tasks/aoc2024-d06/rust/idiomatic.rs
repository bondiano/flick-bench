//! aoc2024-d06, idiomatic: hash sets of positions and (position, direction) states.

use std::collections::HashSet;
use std::{env, fs};

const DIRS: [(i32, i32); 4] = [(0, -1), (1, 0), (0, 1), (-1, 0)];

struct Grid {
    cells: Vec<Vec<u8>>,
    width: i32,
    height: i32,
}

impl Grid {
    fn blocked(&self, x: i32, y: i32, extra: Option<(i32, i32)>) -> bool {
        extra == Some((x, y)) || self.cells[y as usize][x as usize] == b'#'
    }

    fn inside(&self, x: i32, y: i32) -> bool {
        x >= 0 && y >= 0 && x < self.width && y < self.height
    }
}

/// Cells visited by the walk, or `None` when the walk loops.
fn walk(grid: &Grid, start: (i32, i32), extra: Option<(i32, i32)>) -> Option<HashSet<(i32, i32)>> {
    let (mut x, mut y) = start;
    let mut dir = 0;
    let mut visited = HashSet::new();
    let mut states = HashSet::new();
    loop {
        visited.insert((x, y));
        if !states.insert((x, y, dir)) {
            return None;
        }
        let (nx, ny) = (x + DIRS[dir].0, y + DIRS[dir].1);
        if !grid.inside(nx, ny) {
            return Some(visited);
        }
        if grid.blocked(nx, ny, extra) {
            dir = (dir + 1) % 4;
        } else {
            (x, y) = (nx, ny);
        }
    }
}

fn main() {
    let path = env::args().nth(1).expect("usage: aoc2024-d06 <input>");
    let text = fs::read_to_string(path).expect("read input");
    let cells: Vec<Vec<u8>> = text.lines().map(|l| l.as_bytes().to_vec()).collect();
    let grid = Grid {
        width: cells[0].len() as i32,
        height: cells.len() as i32,
        cells,
    };
    let start = (0..grid.height)
        .flat_map(|y| (0..grid.width).map(move |x| (x, y)))
        .find(|&(x, y)| grid.cells[y as usize][x as usize] == b'^')
        .expect("a start");
    let path = walk(&grid, start, None).expect("the walk leaves the grid");
    let loops = path
        .iter()
        .filter(|&&c| c != start && walk(&grid, start, Some(c)).is_none())
        .count();
    println!("{} {}", path.len(), loops);
}
